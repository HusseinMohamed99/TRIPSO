import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';

void main() {
  test('provenance fields parse when present, null when absent', () {
    final withP = PlaceModel.fromFireStore({
      'name': 'Karnak',
      'source': 'Wikidata',
      'license': 'CC BY-SA',
      'imageAuthor': 'Example',
      'verifiedAt': '2026-12-14T00:00:00.000',
    });
    expect(withP.source, 'Wikidata');
    expect(withP.verifiedAt?.year, 2026);
    expect(withP.toFireStore()['license'], 'CC BY-SA');

    final without = PlaceModel.fromFireStore({'name': 'Old'});
    expect(without.source, isNull);
    expect(without.verifiedAt, isNull);
    expect(without.toFireStore().containsKey('source'), isFalse);

    final city = CityModel.fromFireStore({'name': 'Luxor'});
    expect(city.verifiedAt, isNull);
  });
}
