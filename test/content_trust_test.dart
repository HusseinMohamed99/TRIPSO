import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/content_trust.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';
import 'package:tripso/shared/services/egypt_image_overrides.dart';
import 'package:tripso/shared/services/image_overrides_generated.dart';
import 'package:tripso/shared/services/image_rights.dart';

PlaceModel _place({
  String image = 'https://upload.wikimedia.org/x.jpg',
  String? author,
  String? license,
  DateTime? verifiedAt,
}) {
  return PlaceModel(
    name: 'Test Place',
    history: 'History',
    timeOfDay: const [],
    image: image,
    location: 'Cairo',
    tickets: '',
    pId: 'p1',
    isPopular: false,
    address: '',
    rate: '',
    imageAuthor: author,
    license: license,
    verifiedAt: verifiedAt,
  );
}

void main() {
  group('image rights gate', () {
    test('unknown-rights hosts never display', () {
      expect(
        ImageRights.catalogImage('https://lh3.googleusercontent.com/photo.jpg'),
        '',
      );
      expect(
        ImageRights.catalogImage(
          'https://dynamic-media-cdn.tripadvisor.com/photo.jpg',
        ),
        '',
      );
      expect(ImageRights.catalogImage('http://upload.wikimedia.org/x.jpg'), '');
    });

    test('licensed Wikimedia images display', () {
      const url = 'https://upload.wikimedia.org/wikipedia/commons/x.jpg';
      expect(ImageRights.catalogImage(url), url);
    });

    test('every override replacement is a licensed host', () {
      for (final url in [
        ...EgyptImageOverrides.byCityAndPlace.values,
        ...ImageOverridesGenerated.byCityAndPlace.values,
      ]) {
        expect(ImageRights.isLicensedHost(url), isTrue, reason: url);
      }
    });
  });

  group('attribution + verified date honesty', () {
    test('author + license shown ar/en', () {
      expect(
        ContentTrust.photoAttribution(
          imageUrl: 'https://upload.wikimedia.org/x.jpg',
          author: 'A. Photographer',
          license: 'CC BY 4.0',
          languageCode: 'en',
        ),
        'Photo: A. Photographer · CC BY 4.0',
      );
      expect(
        ContentTrust.photoAttribution(
          imageUrl: 'https://upload.wikimedia.org/x.jpg',
          author: 'A. Photographer',
          license: 'CC BY 4.0',
          languageCode: 'ar',
        ),
        contains('الصورة'),
      );
    });

    test('gated-off image owes no attribution; missing data not invented', () {
      expect(
        ContentTrust.photoAttribution(
          imageUrl: '',
          author: 'Someone',
          license: 'CC BY 4.0',
          languageCode: 'en',
        ),
        isNull,
      );
      expect(
        ContentTrust.photoAttribution(
          imageUrl: 'https://upload.wikimedia.org/x.jpg',
          languageCode: 'en',
        ),
        'Photo from Wikimedia Commons',
      );
    });

    test('verified date only when data exists', () {
      expect(ContentTrust.verifiedDateLabel(null), isNull);
      expect(
        ContentTrust.verifiedDateLabel(DateTime(2026, 12, 14)),
        '2026-12-14',
      );
    });

    test('report text carries place context ar/en', () {
      final ar = ContentTrust.reportText(
        placeName: 'Pyramids',
        cityName: 'Giza',
        placeId: 'p9',
        languageCode: 'ar',
      );
      expect(ar, contains('Pyramids'));
      expect(ar, contains('p9'));
      expect(
        ContentTrust.reportText(
          placeName: 'Pyramids',
          cityName: 'Giza',
          placeId: 'p9',
          languageCode: 'en',
        ),
        contains('wrong-info'),
      );
    });
  });

  group('catalogue completeness (on-device seed catalogue)', () {
    test('report over expansion cities/places; core fields complete', () {
      final gaps = <CatalogGaps>[
        for (final city in EgyptExpansionCatalog.cities())
          CatalogCompleteness.forCity(city),
        for (final entry in EgyptExpansionCatalog.placesByCity().entries)
          for (final place in entry.value)
            CatalogCompleteness.forPlace(place, city: entry.key),
      ];
      // The report is the deliverable: printed for the record and
      // asserted on the fields that must never regress.
      // ignore: avoid_print
      print(CatalogCompleteness.report(gaps));
      expect(gaps.length, 5 + 13);
      for (final gap in gaps) {
        expect(gap.missing, isNot(contains('name_en')), reason: '$gap');
        expect(gap.missing, isNot(contains('description')), reason: '$gap');
        expect(
          gap.missing,
          isNot(contains('image_rights_cleared')),
          reason: '$gap',
        );
      }
      // Places carry a verified date in the seed catalogue.
      final placeGaps = gaps.where((g) => g.record.startsWith('place:'));
      for (final gap in placeGaps) {
        expect(gap.missing, isNot(contains('verified_date')), reason: '$gap');
      }
    });

    test('checker flags every missing field on a bare record', () {
      final gap = CatalogCompleteness.forPlace(
        _place(image: ''),
        city: 'Nowhere',
      );
      expect(
        gap.missing,
        containsAll(<String>[
          'name_ar',
          'image_rights_cleared',
          'coordinates',
          'verified_date',
        ]),
      );
    });
  });
}
