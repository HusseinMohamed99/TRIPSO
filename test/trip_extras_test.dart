import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/trip_extras.dart';

PlanModel plan(String tickets) => PlanModel(
  planName: 'Karnak',
  planHistory: 'h',
  planTimeOfDay: const ['9 AM - 5 PM'],
  planImage: 'i',
  planLocation: 'Luxor',
  planTickets: tickets,
  planId: 'karnak',
  planIsPopular: true,
  planAddress: 'a',
  planRate: '4.8',
  planCityID: 'Luxor',
  uId: 'u',
  indexOfDays: 1,
  dateTime: DateTime(2027),
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
  });
  test('plan text and change detection', () async {
    expect(
      TripExtras.planText('Luxor', {
        1: [plan('600 EGP')],
      }),
      contains('Karnak'),
    );
    expect(
      await TripExtras.detectChanges({
        1: [plan('600 EGP')],
      }),
      isEmpty,
    );
    final changes = await TripExtras.detectChanges({
      1: [plan('700 EGP')],
    });
    expect(changes.length, 1);
  });
  test('data saver persists', () async {
    await TripExtras.setDataSaver(true);
    expect(TripExtras.dataSaver, isTrue);
  });
}
