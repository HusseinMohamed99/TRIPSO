import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/trip_mode.dart';

PlanModel _stop(String id, {int day = 1}) => PlanModel(
  uId: 'u1',
  planCityID: 'cairo',
  planName: 'Stop $id',
  planHistory: '',
  planTimeOfDay: const [],
  planImage: '',
  planLocation: '',
  planTickets: '',
  planId: id,
  planIsPopular: false,
  planAddress: '',
  planRate: '',
  indexOfDays: day,
  dateTime: DateTime(2026, 12, 14),
);

void main() {
  group('TripMode.resolve', () {
    final plans = <int, List<PlanModel>>{
      1: [_stop('a'), _stop('b')],
      2: const [],
      3: [_stop('c', day: 3)],
    };

    test('no stops anywhere is an honest noPlan', () {
      final day = TripMode.resolve(
        allDaysPlans: const {1: [], 2: []},
        startDate: DateTime(2026, 12, 14),
        today: DateTime(2026, 12, 14),
      );
      expect(day.phase, TripPhase.noPlan);
      expect(day.stops, isEmpty);
    });

    test('missing start date shows first planned day as undated', () {
      final day = TripMode.resolve(
        allDaysPlans: plans,
        startDate: null,
        today: DateTime(2026, 12, 14),
      );
      expect(day.phase, TripPhase.undated);
      expect(day.dayIndex, 1);
      expect(day.date, isNull);
    });

    test('before start counts whole days and previews day one', () {
      final day = TripMode.resolve(
        allDaysPlans: plans,
        startDate: DateTime(2026, 12, 20, 18),
        today: DateTime(2026, 12, 14, 9),
      );
      expect(day.phase, TripPhase.beforeStart);
      expect(day.daysUntilStart, 6);
      expect(day.dayIndex, 1);
    });

    test('today inside the trip resolves its own day, rest day empty', () {
      final day2 = TripMode.resolve(
        allDaysPlans: plans,
        startDate: DateTime(2026, 12, 14),
        today: DateTime(2026, 12, 15),
      );
      expect(day2.phase, TripPhase.today);
      expect(day2.dayIndex, 2);
      expect(day2.stops, isEmpty);

      final day3 = TripMode.resolve(
        allDaysPlans: plans,
        startDate: DateTime(2026, 12, 14),
        today: DateTime(2026, 12, 16),
      );
      expect(day3.dayIndex, 3);
      expect(day3.stops.single.planId, 'c');
    });

    test('after the last planned day shows that last day', () {
      final day = TripMode.resolve(
        allDaysPlans: plans,
        startDate: DateTime(2026, 12, 14),
        today: DateTime(2026, 12, 25),
      );
      expect(day.phase, TripPhase.afterEnd);
      expect(day.dayIndex, 3);
    });
  });

  group('next stop and stamps', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await CacheHelper.init();
    });

    test('check-in stamps persist, undo removes, next stop advances', () async {
      final stops = [_stop('a'), _stop('b')];
      String key(PlanModel s) => TripMode.stopKey(
        startDate: DateTime(2026, 12, 14),
        dayIndex: 1,
        stop: s,
      );
      expect(
        TripMode.nextStop(
          stops,
          (s) => TripCheckInStore.isCheckedIn(key(s)),
        )?.planId,
        'a',
      );

      final stamp = await TripCheckInStore.checkIn(
        key(stops.first),
        now: DateTime(2026, 12, 14, 10, 30),
      );
      expect(TripCheckInStore.stampFor(key(stops.first)), stamp);
      expect(TripCheckInStore.checkedCount(stops.map(key)), 1);
      expect(
        TripMode.nextStop(
          stops,
          (s) => TripCheckInStore.isCheckedIn(key(s)),
        )?.planId,
        'b',
      );

      await TripCheckInStore.undo(key(stops.first));
      expect(TripCheckInStore.isCheckedIn(key(stops.first)), isFalse);
    });

    test('a new trip start date gets a clean stamp page', () async {
      final stop = _stop('a');
      final oldKey = TripMode.stopKey(
        startDate: DateTime(2026, 12, 14),
        dayIndex: 1,
        stop: stop,
      );
      final newKey = TripMode.stopKey(
        startDate: DateTime(2027, 1, 5),
        dayIndex: 1,
        stop: stop,
      );
      await TripCheckInStore.checkIn(oldKey);
      expect(TripCheckInStore.isCheckedIn(newKey), isFalse);
    });
  });
}
