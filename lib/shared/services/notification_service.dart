import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// Local trip reminders + foreground push presentation + background
/// transfer progress. A reminder is scheduled
/// for 09:00 local time the day before the trip start date, when the
/// user enabled notifications in Profile.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  static const _enabledKey = 'tripso_notifications_enabled';

  bool get enabled => CacheHelper.getData(key: _enabledKey) as bool? ?? false;

  /// Per-category preferences (preview step 62), persisted locally via
  /// the same CacheHelper mechanism. They only take effect while the
  /// master [enabled] switch is on; senders check [categoryEnabled].
  static const List<String> categories = [
    'trip',
    'backup',
    'invites',
    'weekend',
  ];

  bool categoryEnabled(String category) =>
      CacheHelper.getData(key: 'tripso_notif_$category') as bool? ?? true;

  Future<bool> setCategoryEnabled(String category, bool value) =>
      CacheHelper.saveData(key: 'tripso_notif_$category', value: value);

  /// Pure scheduling rule, unit-tested: day before start at 09:00,
  /// null when that moment already passed.
  static DateTime? reminderTime(DateTime start, DateTime now) {
    final t = DateTime(start.year, start.month, start.day - 1, 9);
    return t.isAfter(now) ? t : null;
  }

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    try {
      tz_data.initializeTimeZones();
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<bool> setEnabled(bool value) async {
    await init();
    if (value) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      final iosGranted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      if (granted == false && iosGranted == false) return false;
    } else {
      await _plugin.cancelAll();
    }
    await CacheHelper.saveData(key: _enabledKey, value: value);
    return true;
  }

  Future<void> scheduleTripReminder({
    required String cityName,
    required DateTime startDate,
  }) async {
    if (!enabled) return;
    await init();
    if (!_ready) return;
    final when = reminderTime(startDate, DateTime.now());
    if (when == null) return;
    try {
      await _plugin.zonedSchedule(
        cityName.hashCode & 0x7fffffff,
        trStatic('reminder_title', {'city': cityName}),
        trStatic('reminder_body'),
        tz.TZDateTime.from(when, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'trip_reminders',
            trStatic('reminder_channel'),
            channelDescription: trStatic('reminder_channel_desc'),
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Reminder is best-effort; plan saving must never fail on it.
    }
  }

  /// Foreground FCM presentation (FCM shows nothing while app is open).
  Future<void> showPush({
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    if (!_ready) return;
    try {
      await _plugin.show(
        770001,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'tripso_push',
            trStatic('push_channel'),
            channelDescription: trStatic('push_channel_desc'),
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: payload,
      );
    } catch (_) {}
  }

  /// Determinate progress for background upload/download (link 5).
  /// [percent] 0..100; pass null to clear the progress notification.
  Future<void> showTransferProgress({
    required String title,
    required int? percent,
    String? body,
  }) async {
    await init();
    if (!_ready) return;
    try {
      if (percent == null) {
        await _plugin.cancel(770002);
        return;
      }
      await _plugin.show(
        770002,
        title,
        body ?? '$percent%',
        NotificationDetails(
          android: AndroidNotificationDetails(
            'tripso_transfers',
            trStatic('transfer_channel'),
            channelDescription: trStatic('transfer_channel_desc'),
            importance: Importance.low,
            priority: Priority.low,
            showProgress: true,
            maxProgress: 100,
            progress: percent.clamp(0, 100),
            ongoing: percent < 100,
            onlyAlertOnce: true,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }
}
