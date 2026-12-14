import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/services/living_passport.dart';

CityModel city(String name, String country) => CityModel(
  name: name,
  cId: name,
  image: '',
  history: '',
  country: country,
  isPopular: false,
);

void main() {
  final catalog = [
    city('Cairo', 'Egypt'),
    city('Luxor', 'Egypt'),
    city('Fayoum', 'Egypt'),
    city('Rome', 'Italy'),
    city('Venice', 'Italy'),
  ];

  test('no stamps is level 1 with honest empty recap', () {
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const [],
      visitedPlaces: const [],
    );
    expect(s.stamps, 0);
    expect(s.level.index, 1);
    expect(s.nextLevel!.index, 2);
    expect(s.stampsToNextLevel, 1);
    expect(s.visitedCountries, 0);
    expect(
      LivingPassport.recapText(s, languageCode: 'en'),
      contains('no stamps yet'),
    );
    expect(
      LivingPassport.recapText(s, languageCode: 'ar'),
      contains('من غير أختام'),
    );
  });

  test('levels rise only from real city + place stamps', () {
    expect(levelForStamps(1).index, 2);
    expect(levelForStamps(2).index, 2);
    expect(levelForStamps(3).index, 3);
    expect(levelForStamps(6).index, 4);
    expect(levelForStamps(11).index, 5);
    expect(levelForStamps(21).index, 6);
    expect(nextLevelForStamps(21), isNull);
    // Duplicate stamps never double-count.
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const ['Cairo', 'Cairo'],
      visitedPlaces: const ['karnak', 'karnak'],
    );
    expect(s.stamps, 2);
  });

  test('country completion uses catalog denominator, capped honestly', () {
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const ['Cairo', 'Luxor', 'Atlantis'],
      visitedPlaces: const [],
    );
    final egypt = s.countries.firstWhere((c) => c.country == 'Egypt');
    expect(egypt.visitedCities, 2);
    expect(egypt.totalCities, 3);
    expect(egypt.percent, 67);
    expect(egypt.isComplete, isFalse);
    // A stamp outside the catalog still counts as a stamp but cannot
    // inflate any country past its denominator.
    expect(s.stamps, 3);
    expect(s.visitedCountries, 1);
    expect(s.totalCountries, 2);
    expect(s.countries.first.country, 'Egypt');
  });

  test('city completion only for cities with known place catalog', () {
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const ['Fayoum'],
      visitedPlaces: const ['Wadi Al-Hitan', 'Karanis'],
      placeIdsByCity: const {
        'Fayoum': ['Wadi Elrayan', 'Wadi Al-Hitan', 'Karanis', 'Qasr Qarun'],
      },
    );
    expect(s.cities.length, 1);
    expect(s.cities.single.city, 'Fayoum');
    expect(s.cities.single.visitedPlaces, 2);
    expect(s.cities.single.percent, 50);
    // Cairo has no known on-device place catalog: absent, not 0%.
    expect(s.cities.where((c) => c.city == 'Cairo'), isEmpty);
  });

  test('recap text carries level, counts and next level in ar/en', () {
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const ['Cairo', 'Luxor'],
      visitedPlaces: const ['karnak'],
    );
    final en = LivingPassport.recapText(s, languageCode: 'en');
    expect(en, contains('Level 3: Explorer'));
    expect(en, contains('3 stamps'));
    expect(en, contains('Visited 2 of 5 cities, 1 of 2 countries'));
    expect(en, contains('Egypt 2/3 (67%)'));
    expect(en, contains('3 stamps to'));
    final ar = LivingPassport.recapText(s, languageCode: 'ar');
    expect(ar, contains('المستوى 3'));
    expect(ar, contains('مستكشف'));
  });

  test('level progress is between thresholds', () {
    final s = LivingPassport.summarize(
      catalogCities: catalog,
      visitedCities: const ['Cairo', 'Luxor', 'Fayoum', 'Rome'],
      visitedPlaces: const [],
    );
    // 4 stamps: level 3 (3) towards level 4 (6) => 1/3.
    expect(s.levelProgress, closeTo(1 / 3, 0.001));
    expect(s.stampsToNextLevel, 2);
  });
}
