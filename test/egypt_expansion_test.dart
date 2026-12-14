import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/egypt_image_overrides.dart';

void main() {
  test('expansion publishes only fully sourced places', () {
    final cities = EgyptExpansionCatalog.cities();
    final places = EgyptExpansionCatalog.placesByCity();
    expect(cities.length, 4);
    expect(places.values.expand((p) => p).length, 11);
    for (final place in places.values.expand((p) => p)) {
      expect(place.image, contains('wikimedia.org'));
      expect(place.license, isNotEmpty);
      expect(place.source, isNotEmpty);
      expect(place.history, isNotEmpty);
      expect(place.tickets, isEmpty); // unavailable, never invented
      expect(place.rate, isEmpty);
    }
  });

  test('licensed image overrides cover replaced Egypt places', () {
    expect(EgyptImageOverrides.byCityAndPlace.length, 66);
    expect(
      EgyptImageOverrides.lookup('Cairo', 'The Egyptian Museum'),
      contains('wikimedia.org'),
    );
  });
}
