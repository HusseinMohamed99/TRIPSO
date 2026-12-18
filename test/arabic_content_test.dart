import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/egypt_expansion_catalog.dart';

void main() {
  group('coverage', () {
    test('all public and bundled destinations have Arabic labels', () {
      // Snapshot of the public cities collection, 2026-12-18.
      final names = <String>{
        "Abu Dhabi",
        "Agra",
        "Aguas Calientes",
        "Ajman",
        "Alexandria",
        "Amman",
        "Aswan",
        "Athens",
        "Bangkok",
        "Barcelona",
        "Bath",
        "Battambang",
        "Beijing",
        "Berlin",
        "Biarritz",
        "Bordeaux",
        "Cairo",
        "Cancún",
        "Chefchaouen",
        "Chiang Mai",
        "Cusco",
        "Delhi",
        "Delphi",
        "Dubai",
        "Edinburgh",
        "Fes",
        "Flagstaff",
        "Florence",
        "Foz do Iguaçu",
        "Fujairah",
        "Genoa",
        "Giza",
        "Granada",
        "Göreme",
        "Heidelberg",
        "Hurghada",
        "Istanbul",
        "Jaipur",
        "Kyoto",
        "Lima",
        "London",
        "Luxor",
        "Lyon",
        "Madrid",
        "Marrakech",
        "Mexico City",
        "Milan",
        "Monaco",
        "Munich",
        "New York",
        "Nice",
        "Osaka",
        "Paris",
        "Phnom Penh",
        "Phuket",
        "Prato",
        "Rio de Janeiro",
        "Rome",
        "Rouen",
        "San Francisco",
        "Santorini",
        "Selçuk",
        "Shanghai",
        "Sharjah",
        "Siem Reap",
        "Siwa",
        "São Paulo",
        "Tokyo",
        "Valladolid",
        "Venice",
        "Wadi Musa",
        "Wadi Rum",
        "Xi'an",
        ...EgyptExpansionCatalog.cities().map((c) => c.name),
      };
      for (final name in names) {
        final label = ArabicContent.displayName(name: name, languageCode: 'ar');
        expect(label, matches(RegExp(r'[\u0600-\u06ff]')), reason: name);
        expect(ArabicContent.displayName(name: name, languageCode: 'en'), name);
      }
      expect(
        ArabicContent.displayName(name: 'Marrakech', languageCode: 'ar'),
        'مراكش',
      );
    });
    test('every Egypt expansion city has Arabic name + sourced summary', () {
      for (final city in EgyptExpansionCatalog.cities()) {
        final entry = ArabicContent.entryFor(city.name);
        expect(entry, isNotNull, reason: city.name);
        expect(entry!.nameAr, isNotEmpty);
        expect(entry.summaryAr, isNotEmpty, reason: city.name);
        expect(entry.sourceUrl, startsWith('https://ar.wikipedia.org/'));
      }
    });

    test('expansion places covered except unsourced Arabic summaries', () {
      final places = EgyptExpansionCatalog.placesByCity().values.expand(
        (e) => e,
      );
      for (final place in places) {
        if (place.name == 'Wadi el Gamal National Park') {
          // No Arabic Wikipedia summary verified — honest fallback.
          expect(ArabicContent.entryFor(place.name), isNull);
          continue;
        }
        if (place.name == 'Abu Tig Marina' || place.name == 'Zeytouna Beach') {
          // Arabic name only; no sourced Arabic summary — honest fallback.
          final entry = ArabicContent.entryFor(place.name);
          expect(entry?.nameAr, isNotEmpty, reason: place.name);
          expect(entry?.summaryAr, isNull, reason: place.name);
          continue;
        }
        final entry = ArabicContent.entryFor(place.name);
        expect(entry?.summaryAr, isNotEmpty, reason: place.name);
      }
    });

    test('top Egypt places have Arabic content', () {
      for (final name in [
        'Pyramids of Giza',
        'Egyptian Museum',
        'Karnak Temple',
        'Valley of the Kings',
        'Qaitbay Citadel',
        'Citadel of Salah al-Din',
      ]) {
        expect(
          ArabicContent.entryFor(name)?.summaryAr,
          isNotEmpty,
          reason: name,
        );
      }
    });

    test('every entry carries attribution', () {
      for (final name in ArabicContent.coveredNames) {
        final entry = ArabicContent.entryFor(name)!;
        expect(entry.attribution, contains('ويكيبيديا العربية'));
        expect(entry.attribution, contains('CC BY-SA'));
      }
    });
  });

  group('language-aware display with fallback', () {
    test('Arabic shows Arabic name/summary with attribution', () {
      expect(
        ArabicContent.displayName(name: 'Dahab', languageCode: 'ar'),
        'دهب',
      );
      final shown = ArabicContent.displayHistory(
        name: 'Dahab',
        history: 'English history',
        languageCode: 'ar',
      );
      expect(shown.text, contains('خليج العقبة'));
      expect(shown.attribution, isNotNull);
    });

    test('English is unchanged, no attribution', () {
      expect(
        ArabicContent.displayName(name: 'Dahab', languageCode: 'en'),
        'Dahab',
      );
      final shown = ArabicContent.displayHistory(
        name: 'Dahab',
        history: 'English history',
        languageCode: 'en',
      );
      expect(shown.text, 'English history');
      expect(shown.attribution, isNull);
    });

    test('unknown place falls back to stored content in Arabic', () {
      expect(
        ArabicContent.displayName(name: 'Nowhere', languageCode: 'ar'),
        'Nowhere',
      );
      final shown = ArabicContent.displayHistory(
        name: 'Nowhere',
        history: 'Stored history',
        languageCode: 'ar',
      );
      expect(shown.text, 'Stored history');
      expect(shown.attribution, isNull);
    });

    test('stored Arabic fields win over the catalog', () {
      expect(
        ArabicContent.displayName(
          name: 'Dahab',
          nameAr: 'دهب المخزنة',
          languageCode: 'ar',
        ),
        'دهب المخزنة',
      );
      final shown = ArabicContent.displayHistory(
        name: 'Dahab',
        history: 'English',
        historyAr: 'نبذة مخزنة',
        languageCode: 'ar',
      );
      expect(shown.text, 'نبذة مخزنة');
      expect(shown.attribution, isNull);
    });
  });

  group('model round-trip', () {
    test('city/place Arabic fields parse and store', () {
      final city = CityModel.fromFireStore({
        'name': 'Dahab',
        'nameAr': 'دهب',
        'historyAr': 'نبذة',
      });
      expect(city.nameAr, 'دهب');
      expect(city.toFireStore()['historyAr'], 'نبذة');

      final place = PlaceModel.fromFireStore({
        'name': 'Karnak Temple',
        'nameAr': 'معابد الكرنك',
      });
      expect(place.nameAr, 'معابد الكرنك');
      expect(place.toFireStore()['nameAr'], 'معابد الكرنك');
    });
  });
}
