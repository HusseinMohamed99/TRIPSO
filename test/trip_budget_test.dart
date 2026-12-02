import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/day_timeline.dart';
import 'package:tripso/model/trip_budget.dart';

void main() {
  group('TripBudget.parseTicketPrice', () {
    test('parses a plain number and a dollar amount', () {
      expect(TripBudget.parseTicketPrice('20'), 20);
      expect(TripBudget.parseTicketPrice('\$20'), 20);
    });

    test('parses decimals', () {
      expect(TripBudget.parseTicketPrice('15.5'), 15.5);
    });

    test('parses a number with a currency word after it', () {
      expect(TripBudget.parseTicketPrice('20 EGP'), 20);
    });

    test('returns 0 for Free, empty, null and unparseable strings', () {
      expect(TripBudget.parseTicketPrice('Free'), 0);
      expect(TripBudget.parseTicketPrice('free'), 0);
      expect(TripBudget.parseTicketPrice('free entry'), 0);
      expect(TripBudget.parseTicketPrice(''), 0);
      expect(TripBudget.parseTicketPrice(null), 0);
      expect(TripBudget.parseTicketPrice('no price'), 0);
    });
  });

  group('TripBudget.total', () {
    test('sums prices', () {
      expect(TripBudget.total(<double>[20, 15.5, 0]), 35.5);
    });

    test('empty list totals 0', () {
      expect(TripBudget.total(<double>[]), 0);
    });
  });

  group('TripBudget.byDay', () {
    test('returns per-day totals keyed by day label', () {
      expect(
        TripBudget.byDay(<int, List<double>>{
          1: <double>[20, 10],
          2: <double>[5],
        }),
        <String, double>{'Day 1': 30, 'Day 2': 5},
      );
    });
  });

  group('TripBudgetSummary.summarize', () {
    test('totals raw ticket strings per day', () {
      final TripBudgetSummary summary = TripBudgetSummary.summarize(
        <int, List<String>>{
          1: <String>['\$20', 'Free'],
          2: <String>['15.5'],
        },
      );

      expect(summary.total, 35.5);
      expect(summary.perDay, <int, double>{1: 20, 2: 15.5});
      expect(summary.itemCount, 3);
      expect(summary.mostExpensiveDay, 1);
    });

    test('empty input gives an empty summary', () {
      final TripBudgetSummary summary = TripBudgetSummary.summarize(
        <int, List<String>>{},
      );

      expect(summary.total, 0);
      expect(summary.perDay, isEmpty);
      expect(summary.itemCount, 0);
      expect(summary.mostExpensiveDay, isNull);
    });
  });

  group('DayTimeline', () {
    test('sortedByTime orders stops earliest first, bad times last', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'Lunch', timeOfDay: '14:00'),
          DayStop(name: 'Pyramids', timeOfDay: '09:00'),
          DayStop(name: 'Mystery stop', timeOfDay: 'Closed'),
        ],
      );

      final List<String> names = timeline
          .sortedByTime()
          .stops
          .map((DayStop stop) => stop.name)
          .toList();
      expect(names, <String>['Pyramids', 'Lunch', 'Mystery stop']);
    });

    test('totalMinutes adds up durations', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'A', timeOfDay: '09:00', durationMinutes: 60),
          DayStop(name: 'B', timeOfDay: '11:00', durationMinutes: 90),
          DayStop(name: 'C', timeOfDay: '13:00'),
        ],
      );

      // 60 + 90 + 60 (default duration).
      expect(timeline.totalMinutes(), 210);
    });

    test('totalTickets adds up ticket prices', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'A', timeOfDay: '09:00', ticketPrice: '\$20'),
          DayStop(name: 'B', timeOfDay: '11:00', ticketPrice: 'Free'),
          DayStop(name: 'C', timeOfDay: '13:00', ticketPrice: '15.5'),
        ],
      );

      expect(timeline.totalTickets(), 35.5);
    });
  });
}
