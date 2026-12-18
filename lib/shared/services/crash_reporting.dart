import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:tripso/shared/services/sentry_service.dart';

/// Crash reporting routing policy (Stage 2): Crashlytics and Sentry run
/// together without noisy duplication.
///
/// - Fatal errors (uncaught framework/platform errors): Crashlytics is
///   the primary record; Sentry also receives them ONLY when a DSN was
///   provided at build time, because Sentry is the triage surface the
///   owner already watches. This is deliberate, documented duplication
///   for fatals only.
/// - Non-fatal handled errors: Sentry only (when configured), never
///   Crashlytics, so Crashlytics crash-free metrics stay meaningful.
/// - Context attached: screen name, locale, app version. Never uid,
///   email, name, precise location, or user content.
abstract interface class CrashSink {
  Future<void> recordFatal(Object error, StackTrace? stack);
  Future<void> recordNonFatal(Object error, StackTrace? stack);
  Future<void> setContext({String? screen, String? locale, String? version});
}

class FirebaseCrashSink implements CrashSink {
  FirebaseCrashSink({FirebaseCrashlytics? crashlytics, bool? sentryEnabled})
    : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance,
      _sentryEnabled = sentryEnabled ?? SentryService.enabled;
  final FirebaseCrashlytics _crashlytics;
  final bool _sentryEnabled;

  @override
  Future<void> recordFatal(Object error, StackTrace? stack) async {
    await _crashlytics.recordError(error, stack, fatal: true);
    if (_sentryEnabled) {
      await Sentry.captureException(error, stackTrace: stack);
    }
  }

  @override
  Future<void> recordNonFatal(Object error, StackTrace? stack) async {
    if (_sentryEnabled) {
      await Sentry.captureException(error, stackTrace: stack);
    }
  }

  @override
  Future<void> setContext({
    String? screen,
    String? locale,
    String? version,
  }) async {
    if (screen != null) {
      await _crashlytics.setCustomKey('screen', screen);
    }
    if (locale != null) {
      await _crashlytics.setCustomKey('locale', locale);
    }
    if (version != null) {
      await _crashlytics.setCustomKey('app_version', version);
    }
  }
}

class CrashReporting {
  CrashReporting({CrashSink? sink}) : _sink = sink ?? FirebaseCrashSink();
  static final CrashReporting instance = CrashReporting();
  final CrashSink _sink;
  bool _installed = false;

  /// Installs global handlers. Safe to call once after Firebase init;
  /// failures are swallowed so startup never depends on reporting.
  void install() {
    if (_installed || kIsWeb) return;
    _installed = true;
    final previousFlutterHandler = FlutterError.onError;
    FlutterError.onError = (details) {
      previousFlutterHandler?.call(details);
      recordFatal(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      recordFatal(error, stack);
      return true;
    };
  }

  Future<void> recordFatal(Object error, StackTrace? stack) async {
    try {
      await _sink.recordFatal(error, stack);
    } catch (_) {}
  }

  Future<void> recordNonFatal(Object error, [StackTrace? stack]) async {
    try {
      await _sink.recordNonFatal(error, stack);
    } catch (_) {}
  }

  Future<void> setContext({
    String? screen,
    String? locale,
    String? version,
  }) async {
    try {
      await _sink.setContext(screen: screen, locale: locale, version: version);
    } catch (_) {}
  }
}
