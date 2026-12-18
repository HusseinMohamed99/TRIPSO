import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/notification_service.dart';

/// FCM push (Stage 2, Hussein-approved `firebase_messaging`).
///
/// Payload contract (server sending is done by the owner from the
/// Firebase console; see docs/FCM.md):
///   data: { "link": "tripso://city/ID" | "tripso://place/CITY/PLACE"
///           | "tripso://plans" | "tripso://passport",
///           "kind": "update" | "maintenance" | "occasion" | "plan" }
///   notification: { title, body } localized by the sender per topic
///   locale (topics below are per-locale so ar/en copy stays correct).
///
/// Topics: tripso_update_ar/en, tripso_maintenance_ar/en,
/// tripso_occasion_ar/en. The app subscribes only after the user grants
/// notification permission in context; denial is respected silently.
class PushPayload {
  const PushPayload({required this.target, required this.kind});
  final DeepLinkTarget target;
  final String kind;

  static const Set<String> kinds = {
    'update',
    'maintenance',
    'occasion',
    'plan',
    'info',
  };

  static PushPayload? parse(Map<String, dynamic> data) {
    final link = data['link']?.toString().trim();
    if (link == null || link.isEmpty) return null;
    final uri = Uri.tryParse(link);
    if (uri == null) return null;
    final target = TripsoDeepLink.parse(uri);
    if (target == null) return null;
    final kind = data['kind']?.toString().trim().toLowerCase() ?? 'info';
    return PushPayload(
      target: target,
      kind: kinds.contains(kind) ? kind : 'info',
    );
  }
}

List<String> pushTopicsForLocale(String locale) {
  final lang = locale == 'ar' ? 'ar' : 'en';
  return [
    'tripso_update_$lang',
    'tripso_maintenance_$lang',
    'tripso_occasion_$lang',
  ];
}

abstract interface class PushGateway {
  Future<bool> requestPermission();
  Future<String?> token();
  Stream<String> get tokenRefreshes;
  Future<void> subscribe(String topic);
  Future<void> unsubscribe(String topic);
  Future<void> deleteToken();
}

class FirebasePushGateway implements PushGateway {
  FirebasePushGateway([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;
  final FirebaseMessaging _messaging;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() async {
    final registered = _messaging.onRegistered.first;
    await _messaging.register();
    return registered
        .timeout(const Duration(seconds: 10), onTimeout: () => '')
        .then((value) => value.isEmpty ? null : value);
  }

  @override
  Stream<String> get tokenRefreshes => _messaging.onRegistered;
  @override
  Future<void> subscribe(String topic) => _messaging.subscribeToTopic(topic);
  @override
  Future<void> unsubscribe(String topic) =>
      _messaging.unsubscribeFromTopic(topic);
  @override
  Future<void> deleteToken() => _messaging.unregister();
}

enum PushPermissionState { unknown, granted, denied }

class PushService {
  PushService({PushGateway? gateway})
    : _gateway = gateway ?? FirebasePushGateway();
  static final PushService instance = PushService();
  final PushGateway _gateway;
  PushPermissionState _state = PushPermissionState.unknown;
  PushPermissionState get state => _state;
  String? _locale;
  StreamSubscription<String>? _refreshSub;

  /// Called in context (notifications setting / first relevant moment),
  /// never as a cold-start ambush. Denial leaves everything off quietly.
  Future<PushPermissionState> requestInContext(String locale) async {
    if (kIsWeb) return _state = PushPermissionState.denied;
    try {
      final granted = await _gateway.requestPermission();
      _state = granted
          ? PushPermissionState.granted
          : PushPermissionState.denied;
      if (granted) await _activate(locale);
    } catch (error) {
      debugPrint('push permission unavailable: $error');
      _state = PushPermissionState.denied;
    }
    return _state;
  }

  Future<void> _activate(String locale) async {
    _locale = locale;
    for (final topic in pushTopicsForLocale(locale)) {
      try {
        await _gateway.subscribe(topic);
      } catch (_) {}
    }
    _refreshSub ??= _gateway.tokenRefreshes.listen((_) {
      // Token rotation needs no server bookkeeping for topic sends;
      // the new token inherits topic subscriptions automatically.
    });
  }

  /// Locale switch: move topic subscriptions to the new language.
  Future<void> onLocaleChanged(String locale) async {
    if (_state != PushPermissionState.granted || _locale == locale) return;
    final old = _locale;
    if (old != null) {
      for (final topic in pushTopicsForLocale(old)) {
        try {
          await _gateway.unsubscribe(topic);
        } catch (_) {}
      }
    }
    await _activate(locale);
  }

  /// Sign-out cleanup: drop topics + token so the next account/device
  /// user does not receive the previous user's pushes.
  Future<void> onSignOut() async {
    final locale = _locale;
    if (locale != null) {
      for (final topic in pushTopicsForLocale(locale)) {
        try {
          await _gateway.unsubscribe(topic);
        } catch (_) {}
      }
    }
    try {
      await _gateway.deleteToken();
    } catch (_) {}
    _state = PushPermissionState.unknown;
    _locale = null;
  }
}

/// Background/terminated handler. Must be a top-level function; the OS
/// shows the notification payload itself, data-only messages need no
/// work here beyond existing. Tap routing happens via
/// getInitialMessage/onMessageOpenedApp in main.
@pragma('vm:entry-point')
Future<void> tripsoPushBackgroundHandler(RemoteMessage message) async {
  // Intentionally minimal: no UI, no personal data handling.
  debugPrint('push background: ${message.data['kind'] ?? 'info'}');
}

/// Foreground presentation: FCM does not display notifications while
/// the app is open, so present through the local-notifications plugin.
Future<void> presentForegroundPush(RemoteMessage message) async {
  final notification = message.notification;
  if (notification == null) return;
  await NotificationService.instance.showPush(
    title: notification.title ?? '',
    body: notification.body ?? '',
    payload: message.data['link']?.toString(),
  );
}
