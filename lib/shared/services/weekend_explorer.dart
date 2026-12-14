import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';

/// Weekend Explorer: 1–2 day ideas built only from real catalog data.
///
/// An idea exists only when a city actually has enough catalog places
/// to fill it (≥2 stops for one day, ≥4 for two). Stops are the city's
/// own stored places — popular first, then name — split evenly across
/// days. No prices, ratings, hours or distances are invented; the
/// weekend dates are plain calendar math (Egypt's Fri–Sat weekend).
class WeekendIdea {
  const WeekendIdea({required this.city, required this.days});

  final CityModel city;

  /// Stops per day; length is 1 or 2.
  final List<List<PlaceModel>> days;

  int get dayCount => days.length;
  int get stopCount => days.fold(0, (sum, day) => sum + day.length);
}

class WeekendExplorer {
  WeekendExplorer._();

  /// Stops per day in an idea — a relaxed weekend pace.
  static const int stopsPerDay = 3;

  /// The coming Fri–Sat weekend. On Friday or Saturday itself, that
  /// same weekend (today included) is returned.
  static ({DateTime friday, DateTime saturday}) nextWeekend(DateTime today) {
    final date = DateTime(today.year, today.month, today.day);
    // DateTime.weekday: Mon=1 .. Fri=5, Sat=6, Sun=7.
    final int untilFriday = switch (date.weekday) {
      DateTime.friday => 0,
      DateTime.saturday => -1,
      _ => (DateTime.friday - date.weekday) % 7,
    };
    final friday = date.add(Duration(days: untilFriday));
    return (friday: friday, saturday: friday.add(const Duration(days: 1)));
  }

  static List<PlaceModel> _ordered(List<PlaceModel> places) {
    final seen = <String>{};
    final unique = [
      for (final place in places)
        if (place.name.trim().isNotEmpty &&
            seen.add(place.pId.isNotEmpty ? place.pId : place.name))
          place,
    ];
    unique.sort((a, b) {
      if (a.isPopular != b.isPopular) return a.isPopular ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return unique;
  }

  /// One idea per city that can honestly fill [dayCount] days.
  /// Cities with too few catalog places are left out, not padded.
  static List<WeekendIdea> ideas({
    required List<CityModel> cities,
    required Map<String, List<PlaceModel>> placesByCity,
    required int dayCount,
  }) {
    assert(dayCount == 1 || dayCount == 2);
    final result = <WeekendIdea>[];
    for (final city in cities) {
      final places = _ordered(placesByCity[city.cId] ?? const []);
      final needed = dayCount == 1 ? 2 : 4;
      if (places.length < needed) continue;
      final take = places.take(stopsPerDay * dayCount).toList();
      final perDay = (take.length / dayCount).ceil();
      result.add(
        WeekendIdea(
          city: city,
          days: [
            for (var day = 0; day < dayCount; day++)
              take.sublist(
                day * perDay,
                (day + 1) * perDay > take.length
                    ? take.length
                    : (day + 1) * perDay,
              ),
          ],
        ),
      );
    }
    result.sort((a, b) {
      if (a.city.isPopular != b.city.isPopular) {
        return a.city.isPopular ? -1 : 1;
      }
      return a.city.name.toLowerCase().compareTo(b.city.name.toLowerCase());
    });
    return result;
  }

  /// Plain-text itinerary for sharing — only stored names and the
  /// real weekend dates.
  static String shareText(
    WeekendIdea idea, {
    required DateTime friday,
    required bool ar,
  }) {
    final buffer = StringBuffer()
      ..writeln(
        ar
            ? 'ويك إند في ${idea.city.name} (${idea.dayCount} ${idea.dayCount == 1 ? 'يوم' : 'يومين'})'
            : 'Weekend in ${idea.city.name} (${idea.dayCount} '
                  '${idea.dayCount == 1 ? 'day' : 'days'})',
      );
    for (var i = 0; i < idea.days.length; i++) {
      final date = friday.add(Duration(days: i));
      buffer.writeln(
        '${ar ? 'يوم' : 'Day'} ${i + 1} '
        '(${date.day}/${date.month}): '
        '${idea.days[i].map((p) => p.name).join(' → ')}',
      );
    }
    buffer.write(ar ? '— من تطبيق TRIPSO' : '— via TRIPSO');
    return buffer.toString();
  }
}
