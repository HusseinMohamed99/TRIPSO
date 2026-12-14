import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/catalog_cleanup.dart';

PlaceModel place(String name, {bool popular = false, String rate = ''}) =>
    PlaceModel(
      name: name,
      history: 'h',
      timeOfDay: const [],
      image: 'https://example.com/i.jpg',
      location: 'Cairo',
      tickets: '',
      pId: name,
      isPopular: popular,
      address: '',
      rate: rate,
    );

void main() {
  test('cleanName trims, collapses spaces, canonicalizes duplicates', () {
    expect(CatalogCleanup.cleanName('  EIFFEL TOWER '), 'Eiffel Tower');
    expect(CatalogCleanup.cleanName('Khan El Khalili'), 'Khan el-Khalili');
    expect(CatalogCleanup.cleanName('Khan el-Khalili'), 'Khan el-Khalili');
    expect(CatalogCleanup.cleanName(' Luxor temple'), 'Luxor Temple');
    expect(
      CatalogCleanup.cleanName('valley of the kings'),
      'Valley of the Kings',
    );
  });

  test('cleanName fixes MUSUEM typo', () {
    expect(CatalogCleanup.cleanName('NUBIAN MUSUEM'), 'NUBIAN MUSEUM');
    expect(
      CatalogCleanup.cleanName('Sharjah Science MUSUEM'),
      'Sharjah Science MUSEUM',
    );
  });

  test('dedupePlaces hides deterministic duplicates keeping best', () {
    final result = CatalogCleanup.dedupePlaces(
      [
        place('Pantheon'),
        place(' Pantheon', popular: true),
        place('Colosseum'),
      ],
      nameOf: (p) => p.name,
      scoreOf: (p) => (p.isPopular ? 2 : 0) + (p.rate.isNotEmpty ? 1 : 0),
    );
    expect(result.length, 2);
    expect(result.first.isPopular, isTrue);
  });

  test('geography labels: Monaco and Vatican City', () {
    expect(CatalogCleanup.displayCountry('Monaco', 'France'), 'Monaco');
    expect(CatalogCleanup.displayCountry('Paris', 'France'), 'France');
    expect(
      CatalogCleanup.placeCountry('Vatican Museums', 'Italy'),
      'Vatican City',
    );
    expect(CatalogCleanup.placeCountry('Colosseum', 'Italy'), 'Italy');
  });

  test('models apply cleanup on load', () {
    final city = CityModel.fromFireStore({
      'name': ' Monaco ',
      'country': 'France',
      'image': 'https://example.com/i.jpg',
      'history': '',
      'isPopular': false,
    }, documentId: 'Monaco');
    expect(city.name, 'Monaco');
    expect(city.country, 'Monaco');
    final p = PlaceModel.fromFireStore({
      'name': ' BURJ KHALIFA',
      'history': 'h',
      'location': 'Dubai',
      'image': 'https://example.com/i.jpg',
    }, documentId: 'x');
    expect(p.name, 'Burj Khalifa');
  });
}
