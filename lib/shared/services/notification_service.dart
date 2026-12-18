import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// Local trip reminders only — no server push. A reminder is scheduled
/// for 09:00 local time the day before the trip start date, when the
/// user enabled notifications in Profile.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  static const _enabledKey = 'tripso_notifications_enabled';

  bool get enabled => CacheHelper.getData(key: _enabledKey) as bool? ?? false;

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
}
