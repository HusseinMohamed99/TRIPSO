import 'package:sentry_flutter/sentry_flutter.dart';

/// Sentry crash reporting for TRIPSO.
///
/// Project `tripso` in the hsolutions org (created 2026-12-03).
/// The DSN is a public client identifier by design — it ships inside the app
/// bundle, exactly like a Firebase apiKey. Override it at build time with:
///   `flutter run --dart-define=SENTRY_DSN=<dsn>`
class SentryService {
  /// Use Sentry's binding so frame tracking works without warnings.
  static void ensureBinding() {
    SentryWidgetsFlutterBinding.ensureInitialized();
  }

  static const String defaultDsn =
      'https://269924ae901eb3bcd99d5846482ce6de@o4508788140736512.ingest.de.sentry.io/4512537038159952';

  static String get dsn =>
      const String.fromEnvironment('SENTRY_DSN', defaultValue: defaultDsn);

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
