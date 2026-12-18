import 'package:firebase_performance/firebase_performance.dart';
import 'package:flutter/foundation.dart';

/// Firebase Performance traces (Stage 2, Hussein-approved
/// `firebase_performance`). Trace names are a fixed whitelist; no user
/// data is attached as attributes.
abstract interface class PerfTrace {
  Future<void> start();
  Future<void> stop();
}

abstract interface class PerformanceSink {
  PerfTrace trace(String name);
}

class _FirebaseTrace implements PerfTrace {
  _FirebaseTrace(this._trace);
  final Trace _trace;
  @override
  Future<void> start() => _trace.start();
  @override
  Future<void> stop() => _trace.stop();
}

class FirebasePerformanceSink implements PerformanceSink {
  FirebasePerformanceSink([FirebasePerformance? performance])
    : _performance = performance ?? FirebasePerformance.instance;
  final FirebasePerformance _performance;
  @override
  PerfTrace trace(String name) => _FirebaseTrace(_performance.newTrace(name));
}

class PerformanceService {
  PerformanceService({PerformanceSink? sink})
    : _sink = sink ?? FirebasePerformanceSink();
  static final PerformanceService instance = PerformanceService();
  final PerformanceSink _sink;

  static const Set<String> allowedTraces = {
    'app_startup',
    'home_load',
    'city_open',
    'search',
    'catalogue_load',
    'backup_upload',
    'backup_restore',
  };

  /// Runs [body] inside a named trace; unknown names run untraced.
  /// Trace failures never break the work itself.
  Future<T> measure<T>(String name, Future<T> Function() body) async {
    if (!allowedTraces.contains(name)) return body();
    PerfTrace? trace;
    try {
      trace = _sink.trace(name);
      await trace.start();
    } catch (error) {
      debugPrint('perf trace start dropped: $error');
      trace = null;
    }
    try {
      return await body();
    } finally {
      try {
        await trace?.stop();
      } catch (_) {}
    }
  }
}
