import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/egypt_image_overrides.dart';

void main() {
  test('expansion publishes only fully sourced places', () {
    final cities = EgyptExpansionCatalog.cities();
    final places = EgyptExpansionCatalog.placesByCity();
    expect(cities.length, 5); // +El Gouna 2026-12-15
    expect(places.values.expand((p) => p).length, 13);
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
    expect(
      EgyptImageOverrides.byCityAndPlace.length,
      79,
    ); // 66 + 12 stage-13 + pyramids alias
    expect(
      EgyptImageOverrides.lookup('Cairo', 'The Egyptian Museum'),
      contains('wikimedia.org'),
    );
    // Stage 13 licensed replacements.
    expect(
      EgyptImageOverrides.lookup('Alexandria', 'BIBLIOTHECA ALEXANDRIA'),
      contains('wikimedia.org'),
    );
    expect(
      EgyptImageOverrides.lookup('Luxor', 'Luxor Temple'),
      contains('wikimedia.org'),
    );
    // Still flagged: no exact licensed Commons match (see inventory).
    expect(
      EgyptImageOverrides.lookup('Hurghada', 'Sand City Hurghada'),
      isNull,
    );
    // El Gouna places carry verified coordinates.
    final gouna = EgyptExpansionCatalog.placesByCity()['El Gouna']!;
    expect(gouna.length, 2);
    for (final place in gouna) {
      expect(place.latitude, isNotNull);
      expect(place.longitude, isNotNull);
      expect(place.source, contains('openstreetmap.org'));
    }
  });
}
