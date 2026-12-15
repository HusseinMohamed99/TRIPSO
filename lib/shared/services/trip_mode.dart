import 'dart:convert';

import 'package:tripso/model/plan_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';

/// Trip Mode ("Start My Trip") logic.
///
/// Pure resolution of *which day of the saved plan is today* plus a
/// local check-in stamp store. Everything shown comes from the user's
/// own saved plan (`customizePlan/{uid}/DayN`) and stamps the user
/// made on this device — nothing is invented, and a missing start
/// date is reported as missing instead of guessed.
enum TripPhase {
  /// No saved stops on any day.
  noPlan,

  /// Start date is in the future; showing the first planned day.
  beforeStart,

  /// Today falls inside the planned days.
  today,

  /// Today is past the last planned day; showing that last day.
  afterEnd,

  /// Stops exist but no start date was ever set.
  undated,
}

class TripModeDay {
  const TripModeDay({
    required this.phase,
    required this.dayIndex,
    required this.stops,
    required this.plannedDays,
    this.date,
    this.daysUntilStart = 0,
  });

  final TripPhase phase;

  /// 1-based day index being shown (0 when there is no plan).
  final int dayIndex;

  /// Stops saved for [dayIndex], in their stored order.
  final List<PlanModel> stops;

  /// Day indexes that actually hold stops, ascending.
  final List<int> plannedDays;

  /// Calendar date of [dayIndex] when a start date is known.
  final DateTime? date;

  /// Whole days until the trip starts (beforeStart only).
  final int daysUntilStart;
}

class TripMode {
  TripMode._();

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  /// Resolves the day to show for [today].
  ///
  /// [allDaysPlans] is the notifier's day-index → stops map (keys 1..7).
  /// [startDate] is the trip start the user picked, or null when they
  /// never picked one — then the first planned day shows as [TripPhase.undated]
  /// and the UI offers "start today" instead of pretending a date exists.
  static TripModeDay resolve({
    required Map<int, List<PlanModel>> allDaysPlans,
    required DateTime? startDate,
    required DateTime today,
  }) {
    final plannedDays = <int>[
      for (final entry in allDaysPlans.entries)
        if (entry.value.isNotEmpty) entry.key,
    ]..sort();
    if (plannedDays.isEmpty) {
      return const TripModeDay(
        phase: TripPhase.noPlan,
        dayIndex: 0,
        stops: [],
        plannedDays: [],
      );
    }
    if (startDate == null) {
      final first = plannedDays.first;
      return TripModeDay(
        phase: TripPhase.undated,
        dayIndex: first,
        stops: allDaysPlans[first] ?? const [],
        plannedDays: plannedDays,
      );
    }
    final start = _dateOnly(startDate);
    final diff = _dateOnly(today).difference(start).inDays;
    if (diff < 0) {
      final first = plannedDays.first;
      return TripModeDay(
        phase: TripPhase.beforeStart,
        dayIndex: first,
        stops: allDaysPlans[first] ?? const [],
        plannedDays: plannedDays,
        date: start.add(Duration(days: first - 1)),
        daysUntilStart: -diff,
      );
    }
    final dayIndex = diff + 1;
    if (dayIndex > plannedDays.last) {
      final last = plannedDays.last;
      return TripModeDay(
        phase: TripPhase.afterEnd,
        dayIndex: last,
        stops: allDaysPlans[last] ?? const [],
        plannedDays: plannedDays,
        date: start.add(Duration(days: last - 1)),
      );
    }
    return TripModeDay(
      phase: TripPhase.today,
      dayIndex: dayIndex,
      // A planned day with no stops is a real rest day: empty, honestly.
      stops: allDaysPlans[dayIndex] ?? const [],
      plannedDays: plannedDays,
      date: _dateOnly(today),
    );
  }

  /// Stable local key for one stop's check-in stamp. The start date is
  /// part of the key so a later trip reusing the same places starts
  /// with a clean stamp page.
  static String stopKey({
    required DateTime? startDate,
    required int dayIndex,
    required PlanModel stop,
  }) {
    final trip = startDate == null
        ? 'undated'
        : _dateOnly(startDate).toIso8601String().split('T').first;
    return '$trip|day$dayIndex|${stop.planId}|${stop.planName}';
  }

  /// First stop of the day without a stamp — the "next stop".
  /// Null when every stop is stamped (or the day is empty).
  static PlanModel? nextStop(
    List<PlanModel> stops,
    bool Function(PlanModel stop) isCheckedIn,
  ) {
    for (final stop in stops) {
      if (!isCheckedIn(stop)) return stop;
    }
    return null;
  }
}

/// Check-in stamps kept on this device only (SharedPreferences via
/// [CacheHelper], same pattern as PassportStore). A stamp is the real
/// moment the user tapped check-in; undo removes it.
class TripCheckInStore {
  TripCheckInStore._();

  static const _key = 'tripso_trip_checkins_v1';

  static Map<String, String> _load() {
    final raw = CacheHelper.getData(key: _key) as String?;
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> _save(Map<String, String> stamps) =>
      CacheHelper.saveData(key: _key, value: jsonEncode(stamps));

  /// When [stopKey] was stamped, or null if it never was.
  static DateTime? stampFor(String stopKey) {
    final raw = _load()[stopKey];
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static bool isCheckedIn(String stopKey) => stampFor(stopKey) != null;

  static Future<DateTime> checkIn(String stopKey, {DateTime? now}) async {
    final stamp = now ?? DateTime.now();
    final stamps = _load()..[stopKey] = stamp.toIso8601String();
    await _save(stamps);
    return stamp;
  }

  static Future<void> undo(String stopKey) async {
    final stamps = _load()..remove(stopKey);
    await _save(stamps);
  }

  /// How many of [stopKeys] carry a stamp.
  static int checkedCount(Iterable<String> stopKeys) =>
      stopKeys.where(isCheckedIn).length;
}
