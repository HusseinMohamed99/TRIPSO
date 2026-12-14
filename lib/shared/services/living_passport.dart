import 'package:tripso/model/city_model.dart';

/// Living Passport progression, computed only from real user stamps
/// (visited cities + visited places the user marked themselves).
///
/// Nothing is awarded for opening the app, browsing, or wishlist
/// entries: a stamp exists only when the user marked a city or place
/// as visited. Completion denominators come from the catalog the app
/// actually loaded — a country/city with no known catalog entries is
/// reported as unavailable, never as 0% or 100%.
class PassportLevel {
  const PassportLevel({
    required this.index,
    required this.minStamps,
    required this.nameEn,
    required this.nameAr,
  });

  /// 1-based level number.
  final int index;

  /// Stamps needed to reach this level.
  final int minStamps;
  final String nameEn;
  final String nameAr;

  String name(bool ar) => ar ? nameAr : nameEn;
}

/// Level ladder. Thresholds count stamps (city + place), so both a
/// new city and a new place inside a known city move the passport.
const List<PassportLevel> passportLevels = [
  PassportLevel(
    index: 1,
    minStamps: 0,
    nameEn: 'New traveller',
    nameAr: 'مسافر جديد',
  ),
  PassportLevel(
    index: 2,
    minStamps: 1,
    nameEn: 'First stamp',
    nameAr: 'أول ختم',
  ),
  PassportLevel(index: 3, minStamps: 3, nameEn: 'Explorer', nameAr: 'مستكشف'),
  PassportLevel(index: 4, minStamps: 6, nameEn: 'Voyager', nameAr: 'رحّالة'),
  PassportLevel(
    index: 5,
    minStamps: 11,
    nameEn: 'Atlas keeper',
    nameAr: 'حارس الأطلس',
  ),
  PassportLevel(
    index: 6,
    minStamps: 21,
    nameEn: 'Master of routes',
    nameAr: 'سيّد الطرق',
  ),
];

PassportLevel levelForStamps(int stamps) {
  var current = passportLevels.first;
  for (final level in passportLevels) {
    if (stamps >= level.minStamps) current = level;
  }
  return current;
}

/// Next level, or null at the top of the ladder.
PassportLevel? nextLevelForStamps(int stamps) {
  for (final level in passportLevels) {
    if (stamps < level.minStamps) return level;
  }
  return null;
}

/// Completion of one country: visited catalog cities / catalog cities.
class CountryCompletion {
  const CountryCompletion({
    required this.country,
    required this.visitedCities,
    required this.totalCities,
  });

  final String country;
  final int visitedCities;
  final int totalCities;

  double get fraction =>
      totalCities <= 0 ? 0 : (visitedCities / totalCities).clamp(0, 1);
  int get percent => (fraction * 100).round();
  bool get isComplete => totalCities > 0 && visitedCities >= totalCities;
}

/// Completion of one city: visited catalog places / catalog places.
/// Only produced for cities whose place catalog is known on-device;
/// other cities are simply absent (unavailable), not zero.
class CityCompletion {
  const CityCompletion({
    required this.city,
    required this.visitedPlaces,
    required this.totalPlaces,
  });

  final String city;
  final int visitedPlaces;
  final int totalPlaces;

  double get fraction =>
      totalPlaces <= 0 ? 0 : (visitedPlaces / totalPlaces).clamp(0, 1);
  int get percent => (fraction * 100).round();
  bool get isComplete => totalPlaces > 0 && visitedPlaces >= totalPlaces;
}

class LivingPassportSummary {
  const LivingPassportSummary({
    required this.stamps,
    required this.level,
    required this.nextLevel,
    required this.stampsToNextLevel,
    required this.levelProgress,
    required this.visitedCityNames,
    required this.totalCities,
    required this.visitedCountries,
    required this.totalCountries,
    required this.countries,
    required this.cities,
  });

  /// Real stamps: visited cities + visited places.
  final int stamps;
  final PassportLevel level;
  final PassportLevel? nextLevel;

  /// Stamps still needed for [nextLevel]; 0 at the top level.
  final int stampsToNextLevel;

  /// 0..1 progress from the current level threshold to the next.
  final double levelProgress;

  final List<String> visitedCityNames;
  final int totalCities;
  final int visitedCountries;
  final int totalCountries;

  /// Countries with at least one stamp first, then by completion.
  final List<CountryCompletion> countries;

  /// Cities whose place catalog is known, most complete first.
  final List<CityCompletion> cities;

  bool get hasStamps => stamps > 0;
}

class LivingPassport {
  LivingPassport._();

  /// Builds the summary from the loaded catalog and the user's stamps.
  ///
  /// [placeIdsByCity] maps a city name to the place ids known
  /// on-device for it (the sourced Egypt expansion catalog). Stamps
  /// for cities/places no longer in the catalog still count as
  /// stamps — they are the user's real history — but they cannot
  /// inflate a completion fraction past its denominator.
  static LivingPassportSummary summarize({
    required List<CityModel> catalogCities,
    required List<String> visitedCities,
    required List<String> visitedPlaces,
    Map<String, List<String>> placeIdsByCity = const {},
  }) {
    final visitedCitySet = visitedCities.toSet();
    final visitedPlaceSet = visitedPlaces.toSet();
    final stamps = visitedCitySet.length + visitedPlaceSet.length;
    final level = levelForStamps(stamps);
    final next = nextLevelForStamps(stamps);
    final toNext = next == null ? 0 : next.minStamps - stamps;
    final span = next == null ? 0 : next.minStamps - level.minStamps;
    final progress = next == null || span <= 0
        ? 1.0
        : ((stamps - level.minStamps) / span).clamp(0, 1).toDouble();

    final citiesByCountry = <String, List<CityModel>>{};
    for (final city in catalogCities) {
      if (city.country.trim().isEmpty) continue;
      citiesByCountry.putIfAbsent(city.country, () => []).add(city);
    }
    final countries =
        <CountryCompletion>[
          for (final entry in citiesByCountry.entries)
            CountryCompletion(
              country: entry.key,
              visitedCities: entry.value
                  .where((c) => visitedCitySet.contains(c.name))
                  .length,
              totalCities: entry.value.length,
            ),
        ]..sort((a, b) {
          final byVisited = b.visitedCities.compareTo(a.visitedCities);
          if (byVisited != 0) return byVisited;
          final byFraction = b.fraction.compareTo(a.fraction);
          if (byFraction != 0) return byFraction;
          return a.country.compareTo(b.country);
        });

    final cities =
        <CityCompletion>[
          for (final entry in placeIdsByCity.entries)
            if (entry.value.isNotEmpty)
              CityCompletion(
                city: entry.key,
                visitedPlaces: entry.value
                    .where(visitedPlaceSet.contains)
                    .length,
                totalPlaces: entry.value.toSet().length,
              ),
        ]..sort((a, b) {
          final byVisited = b.visitedPlaces.compareTo(a.visitedPlaces);
          if (byVisited != 0) return byVisited;
          return a.city.compareTo(b.city);
        });

    return LivingPassportSummary(
      stamps: stamps,
      level: level,
      nextLevel: next,
      stampsToNextLevel: toNext,
      levelProgress: progress,
      visitedCityNames: visitedCitySet.toList()..sort(),
      totalCities: catalogCities.length,
      visitedCountries: countries.where((c) => c.visitedCities > 0).length,
      totalCountries: countries.length,
      countries: countries,
      cities: cities,
    );
  }

  /// Plain-text recap for sharing. Only real stamps and catalog
  /// denominators appear; with no stamps it says so instead of
  /// dressing up an empty passport.
  static String recapText(
    LivingPassportSummary summary, {
    required String languageCode,
  }) {
    final ar = languageCode == 'ar';
    if (!summary.hasStamps) {
      return ar
          ? 'جواز سفري في TRIPSO لسه من غير أختام — الرحلة جاية ✈️'
          : 'My TRIPSO Living Passport has no stamps yet — the journey is ahead ✈️';
    }
    final buffer = StringBuffer()
      ..writeln(
        ar ? 'جواز سفري الحي — TRIPSO ✈️' : 'My Living Passport — TRIPSO ✈️',
      )
      ..writeln(
        ar
            ? 'المستوى ${summary.level.index}: ${summary.level.nameAr} · ${summary.stamps} ختم'
            : 'Level ${summary.level.index}: ${summary.level.nameEn} · ${summary.stamps} stamps',
      )
      ..writeln(
        ar
            ? 'زرت ${summary.visitedCityNames.length} من ${summary.totalCities} مدينة، و${summary.visitedCountries} من ${summary.totalCountries} دولة'
            : 'Visited ${summary.visitedCityNames.length} of ${summary.totalCities} cities, ${summary.visitedCountries} of ${summary.totalCountries} countries',
      );
    if (summary.visitedCityNames.isNotEmpty) {
      buffer.writeln(summary.visitedCityNames.join(' · '));
    }
    final best = summary.countries
        .where((c) => c.visitedCities > 0)
        .firstOrNull;
    if (best != null) {
      buffer.writeln(
        ar
            ? 'أكمل دولة: ${best.country} ${best.visitedCities}/${best.totalCities} (${best.percent}٪)'
            : 'Most complete country: ${best.country} ${best.visitedCities}/${best.totalCities} (${best.percent}%)',
      );
    }
    if (summary.nextLevel != null) {
      buffer.writeln(
        ar
            ? 'فاضل ${summary.stampsToNextLevel} ختم على مستوى «${summary.nextLevel!.nameAr}»'
            : '${summary.stampsToNextLevel} stamps to “${summary.nextLevel!.nameEn}”',
      );
    }
    return buffer.toString().trim();
  }
}
