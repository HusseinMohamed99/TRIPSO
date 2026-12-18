import 'package:sentry_flutter/sentry_flutter.dart';

/// Sentry crash reporting for TRIPSO.
///
/// Project `tripso` in the hsolutions org (created 2026-12-03).
/// The DSN is supplied at build time only and never committed:
///   `flutter run --dart-define=SENTRY_DSN=<dsn>`
class SentryService {
  /// Use Sentry's binding so frame tracking works without warnings.
  static void ensureBinding() {
    SentryWidgetsFlutterBinding.ensureInitialized();
  }

  /// DSN comes ONLY from --dart-define=SENTRY_DSN. Without it Sentry
  /// is a safe no-op (Crashlytics still reports fatals).
  static String get dsn => const String.fromEnvironment('SENTRY_DSN');

  static bool get enabled => dsn.isNotEmpty;

  /// Call from main() before runApp; does nothing when the DSN is empty.
  static Future<void> init({required Future<void> Function() appRunner}) async {
    if (!enabled) {
      await appRunner();
      return;
    }
    await SentryFlutter.init((options) {
      options.dsn = dsn;
      options.environment = 'production';
      options.tracesSampleRate = 0.2;
      options.release = const String.fromEnvironment(
        'APP_VERSION',
        defaultValue: 'tripso@2.0.0+2',
      );
    }, appRunner: appRunner);
  }
}
