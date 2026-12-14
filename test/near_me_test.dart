import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/near_me.dart';

PlaceModel _place({
  String id = 'p1',
  double? lat,
  double? lng,
  DateTime? verifiedAt,
}) => PlaceModel(
  name: 'Place $id',
  history: '',
  timeOfDay: const [],
  image: '',
  location: '',
  tickets: '',
  pId: id,
  isPopular: false,
  address: '',
  rate: '',
  latitude: lat,
  longitude: lng,
  verifiedAt: verifiedAt,
);

void main() {
  group('verified points only', () {
    test('curated Giza points are always present', () {
      final points = NearMe.verifiedPoints();
      expect(points.length, 3);
      expect(points.first.nameEn, 'Great Pyramid of Khufu');
    });

    test('catalog place needs coordinates AND a verified date', () {
      final points = NearMe.verifiedPoints(
        places: [
          _place(id: 'no-coords', verifiedAt: DateTime(2026, 12, 14)),
          _place(id: 'unverified', lat: 30.0, lng: 31.0),
          _place(
            id: 'verified',
            lat: 30.0,
            lng: 31.0,
            verifiedAt: DateTime(2026, 12, 14),
          ),
          _place(
            id: 'bad-coords',
            lat: 300.0,
            lng: 31.0,
            verifiedAt: DateTime(2026, 12, 14),
          ),
        ],
      );
      final ids = points.map((p) => p.id).toList();
      expect(ids, contains('place:verified'));
      expect(ids, isNot(contains('place:no-coords')));
      expect(ids, isNot(contains('place:unverified')));
      expect(ids, isNot(contains('place:bad-coords')));
    });
  });

  group('ranking', () {
    test('at Khufu, Khufu is first and inside 1 km', () {
      final nearby = NearMe.withinRadius(
        NearMe.verifiedPoints(),
        lat: 29.97917,
        lng: 31.13417,
        radiusKm: 1,
      );
      expect(nearby.first.point.id, 'giza:khufu');
      expect(nearby.first.distanceMetersValue, lessThan(1));
      expect(nearby.length, 3);
    });

    test('far away, a small radius is honestly empty', () {
      // Central Cairo is roughly 15 km from the Giza plateau.
      final nearby = NearMe.withinRadius(
        NearMe.verifiedPoints(),
        lat: 30.0444,
        lng: 31.2357,
        radiusKm: 5,
      );
      expect(nearby, isEmpty);
      final nearest = NearMe.rankAll(
        NearMe.verifiedPoints(),
        lat: 30.0444,
        lng: 31.2357,
      ).first;
      expect(nearest.distanceMetersValue, greaterThan(10000));
    });
  });

  group('labels', () {
    test('distance formatting', () {
      expect(NearMe.formatDistance(850, ar: false), '850 m');
      expect(NearMe.formatDistance(12400, ar: false), '12.4 km');
      expect(NearMe.formatDistance(150000, ar: false), '150 km');
      expect(NearMe.formatDistance(500, ar: true), '500 متر');
    });

    test('compass labels', () {
      expect(NearMe.compassLabel(0, ar: false), 'N');
      expect(NearMe.compassLabel(90, ar: false), 'E');
      expect(NearMe.compassLabel(225, ar: false), 'SW');
      expect(NearMe.compassLabel(359, ar: true), 'شمال');
    });
  });

  group('PlaceModel coordinates', () {
    test('parses numeric and string coordinates, rejects junk', () {
      final ok = PlaceModel.fromFireStore({
        'name': 'X',
        'latitude': 29.97917,
        'longitude': '31.13417',
      });
      expect(ok.latitude, 29.97917);
      expect(ok.longitude, 31.13417);
      expect(ok.toFireStore()['latitude'], 29.97917);

      final junk = PlaceModel.fromFireStore({
        'name': 'X',
        'latitude': 'north',
        'longitude': 999,
      });
      expect(junk.latitude, isNull);
      expect(junk.longitude, isNull);
      expect(junk.toFireStore().containsKey('latitude'), isFalse);
    });
  });
}
