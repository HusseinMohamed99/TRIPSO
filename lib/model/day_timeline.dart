/// Day timeline for TRIPSO (Sunset Explorer revamp, Group C).
///
/// Pure Dart — no Flutter imports, so this file is unit-testable without
/// Firebase or a running app.
///
/// A [DayTimeline] is one day of a custom plan: an ordered list of stops
/// ([DayStop]) the user visits that day. Times are plain "HH:MM" strings
/// (e.g. "09:00") because that is what the UI collects; they are only
/// used for ordering, never for date arithmetic.
library;

import 'trip_budget.dart';

/// One stop on a day's timeline: a place to visit at a given time.
class DayStop {
  /// Place name, e.g. "Pyramids of Giza".
  final String name;

  /// Presentation only; retained saved stops still contribute their stored totals.
  final String? unavailableReason;

  /// Planned visit time as "HH:MM", e.g. "09:00". Anything that does not
  /// look like a 24-hour time is kept as-is but sorts last.
  final String timeOfDay;

  /// Planned stay in minutes. Defaults to 60.
  final int durationMinutes;

  /// Ticket price as stored in Firestore, e.g. "\$20" or "Free".
  final String ticketPrice;

  const DayStop({
    this.unavailableReason,
    required this.name,
    required this.timeOfDay,
    this.durationMinutes = 60,
    this.ticketPrice = 'Free',
  });
}

/// All stops of a single day of a custom plan.
class DayTimeline {
  /// 1-based day index, matching `PlanModel.indexOfDays`.
  final int dayIndex;

  /// Calendar date of this day, if the user picked one.
  final DateTime? date;

  /// Stops in the order they were added (not necessarily time order —
  /// use [sortedByTime] for display).
  final List<DayStop> stops;

  const DayTimeline({
    required this.dayIndex,
    this.date,
    this.stops = const <DayStop>[],
  });

  /// "HH:MM" -> minutes since midnight, or null when [time] is not a
  /// valid 24-hour time (e.g. "Closed", "", "9am").
  static int? _minutesOf(String time) {
    final RegExpMatch? match = RegExp(
      r'^(\d{1,2}):(\d{2})$',
    ).firstMatch(time.trim());
    if (match == null) return null;
    final int? hours = int.tryParse(match.group(1)!);
    final int? minutes = int.tryParse(match.group(2)!);
    if (hours == null || minutes == null) return null;
    if (hours > 23 || minutes > 59) return null;
    return hours * 60 + minutes;
  }

  /// A copy of this timeline with stops sorted by time, earliest first.
  /// Stops with an unparseable time keep their relative order and go last.
  DayTimeline sortedByTime() {
    final List<DayStop> sorted = List<DayStop>.of(stops);
    sorted.sort((DayStop a, DayStop b) {
      final int? timeA = _minutesOf(a.timeOfDay);
      final int? timeB = _minutesOf(b.timeOfDay);
      if (timeA == null && timeB == null) return 0;
      if (timeA == null) return 1;
      if (timeB == null) return -1;
      return timeA.compareTo(timeB);
    });
    return DayTimeline(dayIndex: dayIndex, date: date, stops: sorted);
  }

  /// Total planned time for the day in minutes (durations added up).
  /// Negative durations are treated as 0.
  int totalMinutes() {
    int sum = 0;
    for (final DayStop stop in stops) {
      if (stop.durationMinutes > 0) sum += stop.durationMinutes;
    }
    return sum;
  }

  /// Total ticket cost for the day, using [TripBudget.parseTicketPrice]
  /// on each stop's ticket string.
  double totalTickets() {
    double sum = 0;
    for (final DayStop stop in stops) {
      sum += TripBudget.parseTicketPrice(stop.ticketPrice);
    }
    return sum;
  }
}
