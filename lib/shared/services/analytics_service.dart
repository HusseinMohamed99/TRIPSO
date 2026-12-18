import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

/// Product analytics with a strict whitelist (Stage 2, Hussein-approved
/// `firebase_analytics`). No personal data, no precise location, no
/// free-text search queries, no emails/names/uids ever leave the device.
/// Unknown events/parameters are dropped, not forwarded.
abstract interface class AnalyticsSink {
  Future<void> log(String event, Map<String, Object> parameters);
}

class FirebaseAnalyticsSink implements AnalyticsSink {
  FirebaseAnalyticsSink([FirebaseAnalytics? analytics])
    : _analytics = analytics ?? FirebaseAnalytics.instance;
  final FirebaseAnalytics _analytics;
  @override
  Future<void> log(String event, Map<String, Object> parameters) =>
      _analytics.logEvent(name: event, parameters: parameters);
}

class AnalyticsService {
  AnalyticsService({AnalyticsSink? sink, this.enabled = true})
    : _sink = sink ?? FirebaseAnalyticsSink();

  static final AnalyticsService instance = AnalyticsService();
  final AnalyticsSink _sink;
  final bool enabled;

  /// Event -> allowed parameter keys. Anything else is stripped.
  static const Map<String, Set<String>> whitelist = {
    'app_open': {'locale', 'signed_in', 'app_version'},
    'search': {'locale', 'result_bucket', 'source'},
    'city_open': {'locale', 'city_id', 'source'},
    'place_open': {'locale', 'city_id', 'category'},
    'save_place': {'locale', 'city_id', 'category'},
    'plan_create': {'locale', 'days_bucket', 'signed_in'},
    'share': {'locale', 'kind', 'with_image'},
    'backup': {'locale', 'result', 'destination'},
    'funnel_step': {'locale', 'step', 'signed_in'},
    'push_open': {'locale', 'kind'},
    'update_prompt': {'locale', 'kind', 'action'},
  };

  static final RegExp _safeValue = RegExp(r'^[A-Za-z0-9_\-\.]{1,64}$');

  /// Sanitizes [parameters] for [event]; null when the event is unknown.
  /// Values that look like emails, coordinates, or free text are dropped.
  static Map<String, Object>? sanitize(
    String event,
    Map<String, Object?> parameters,
  ) {
    final allowed = whitelist[event];
    if (allowed == null) return null;
    final out = <String, Object>{};
    for (final entry in parameters.entries) {
      if (!allowed.contains(entry.key)) continue;
      final value = entry.value;
      if (value is bool) {
        out[entry.key] = value ? 1 : 0;
      } else if (value is num) {
        out[entry.key] = value;
      } else if (value is String && _safeValue.hasMatch(value)) {
        out[entry.key] = value;
      }
    }
    return out;
  }

  Future<void> log(
    String event, [
    Map<String, Object?> parameters = const {},
  ]) async {
    if (!enabled) return;
    final clean = sanitize(event, parameters);
    if (clean == null) return;
    try {
      await _sink.log(event, clean);
    } catch (error) {
      debugPrint('analytics dropped: $error');
    }
  }

  Future<void> appOpen({required String locale, required bool signedIn}) =>
      log('app_open', {'locale': locale, 'signed_in': signedIn});
  Future<void> search({
    required String locale,
    required int resultCount,
    String source = 'search_screen',
  }) => log('search', {
    'locale': locale,
    'result_bucket': resultCount == 0
        ? '0'
        : resultCount <= 5
        ? '1_5'
        : resultCount <= 20
        ? '6_20'
        : '21_plus',
    'source': source,
  });
  Future<void> cityOpen({
    required String locale,
    required String cityId,
    String source = 'explore',
  }) =>
      log('city_open', {'locale': locale, 'city_id': cityId, 'source': source});
  Future<void> funnelStep({
    required String locale,
    required String step,
    required bool signedIn,
  }) => log('funnel_step', {
    'locale': locale,
    'step': step,
    'signed_in': signedIn,
  });
}
