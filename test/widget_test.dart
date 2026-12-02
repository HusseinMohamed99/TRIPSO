// Foundation tests for the TRIPSO revamp (Group A).
//
// Pure model unit tests only: no Firebase, no widget pumping, no network.
// The old default counter test was deleted — the app has no counter and
// MyApp needs Firebase initialised, so it could never pass.

import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/plan_model.dart';

void main() {
  group('CityModel', () {
    test('fromFireStore/toFireStore round-trip', () {
      const data = <String, dynamic>{
        'name': 'Cairo',
        'image': 'https://example.com/cairo.jpg',
        'cId': 'cairo',
        'history': 'Ancient capital on the Nile.',
        'country': 'Egypt',
        'isPopular': true,
      };

      final model = CityModel.fromFireStore(data);

      expect(model.name, 'Cairo');
      expect(model.cId, 'cairo');
      expect(model.country, 'Egypt');
      expect(model.isPopular, isTrue);
      expect(model.toFireStore(), data);
    });
  });

  group('PlaceModel', () {
    test('fromFireStore/toFireStore round-trip', () {
      const data = {
        'name': 'Pyramids of Giza',
        'image': 'https://example.com/giza.jpg',
        'history': 'Built around 2580 BC.',
        'location': 'Giza',
        'timeOfDay': ['Morning', 'Afternoon'],
        'tickets': '200 EGP',
        'pId': 'giza-pyramids',
        'address': 'Al Haram, Giza',
        'rate': '4.8',
        'isPopular': true,
      };

      final model = PlaceModel.fromFireStore(data);

      expect(model.name, 'Pyramids of Giza');
      expect(model.pId, 'giza-pyramids');
      expect(model.timeOfDay, ['Morning', 'Afternoon']);
      expect(model.rate, '4.8');
      expect(model.toFireStore(), data);
    });
  });

  group('PlanModel', () {
    test('fromFireStore/toFireStore round-trip, DateTime survives', () {
      // Local (non-UTC) DateTime: fromFireStore rebuilds it with
      // DateTime.fromMillisecondsSinceEpoch, which is also local.
      final date = DateTime(2026, 6, 1, 10, 30);
      final data = <String, dynamic>{
        'uId': 'user-1',
        'planCityID': 'cairo',
        'planName': 'Giza day trip',
        'planImage': 'https://example.com/giza.jpg',
        'planHistory': 'Built around 2580 BC.',
        'planLocation': 'Giza',
        'planTimeOfDay': ['Morning'],
        'planTickets': '200 EGP',
        'planId': 'giza-pyramids',
        'planIsPopular': true,
        'planAddress': 'Al Haram, Giza',
        'planRate': '4.8',
        'planAdded': true,
        'indexOfDays': 1,
        'dateTime': date.millisecondsSinceEpoch,
      };

      final model = PlanModel.fromFireStore(data);

      expect(model.planName, 'Giza day trip');
      expect(model.indexOfDays, 1);
      expect(model.dateTime, date);
      expect(model.dateTime.millisecondsSinceEpoch,
          date.millisecondsSinceEpoch);
      expect(model.toFireStore(), data);
    });
  });

  group('prefix search bounds', () {
    test('upper bound sorts after every name with the prefix', () {
      // Same '\uf8ff' sentinel searchCityByPrefix uses in its Firestore
      // range query: name >= query and name <= query + '\uf8ff'.
      const query = 'Cai';
      final upperBound = '$query\uf8ff';

      expect('Cairo'.compareTo(query) >= 0, isTrue);
      expect('Cairo'.compareTo(upperBound) < 0, isTrue);
      expect('Paris'.compareTo(upperBound) < 0, isFalse);
    });
  });
}
