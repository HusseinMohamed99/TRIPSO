import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';

/// Real-data plan ideas: only stored places, ticket prices and hours.
/// Nothing is invented; unknown prices/hours simply do not qualify.
class PlanIdeas {
  /// Places fitting [budget] total, best rated first, up to [hours]
  /// stops at roughly 2 hours per stop.
  static List<PlaceModel> oneDay(
    List<PlaceModel> places, {
    required double hours,
    required double budget,
  }) {
    final maxStops = (hours / 2).floor().clamp(1, 8);
    final sorted = [...places]
      ..sort(
        (a, b) => (double.tryParse(b.rate) ?? 0).compareTo(
          double.tryParse(a.rate) ?? 0,
        ),
      );
    final result = <PlaceModel>[];
    var spent = 0.0;
    for (final p in sorted) {
      if (result.length >= maxStops) break;
      final price = TripBudget.parseTicketPrice(p.tickets);
      if (spent + price > budget) continue;
      spent += price;
      result.add(p);
    }
    return result;
  }

  static List<PlaceModel> freePlaces(List<PlaceModel> places) => places
      .where(
        (p) =>
            p.tickets.trim().toLowerCase() == 'free' ||
            TripBudget.parseTicketPrice(p.tickets) == 0 &&
                p.tickets.trim().isNotEmpty,
      )
      .toList();

  static List<PlaceModel> topThree(List<PlaceModel> places) {
    final sorted = [...places]
      ..sort(
        (a, b) => (double.tryParse(b.rate) ?? 0).compareTo(
          double.tryParse(a.rate) ?? 0,
        ),
      );
    return sorted.take(3).toList();
  }

  static const Map<String, List<String>> moodKeywords = {
    'History': [
      'pyramid',
      'temple',
      'museum',
      'castle',
      'ancient',
      'pharaoh',
      'historic',
      'mosque',
      'church',
      'citadel',
      'palace',
    ],
    'Nature': [
      'park',
      'garden',
      'lake',
      'river',
      'waterfall',
      'oasis',
      'beach',
      'island',
    ],
    'Food': ['restaurant', 'market', 'food', 'cafe', 'cuisine', 'bazaar'],
    'Adventure': [
      'desert',
      'safari',
      'hike',
      'mountain',
      'diving',
      'snorkel',
      'dune',
    ],
    'Photo': ['view', 'tower', 'bridge', 'sunset', 'panorama', 'lookout'],
  };

  static List<PlaceModel> moodRoute(List<PlaceModel> places, String mood) {
    final keywords = moodKeywords[mood] ?? const [];
    return places.where((p) {
      final hay = '${p.name} ${p.history} ${p.location} ${p.category}'
          .toLowerCase();
      return keywords.any(hay.contains);
    }).toList();
  }

  /// Open now from stored timeOfDay entries like "9 AM - 5 PM".
  /// Unparseable entries return false — never guessed.
  static bool isOpenNow(PlaceModel place, DateTime now) {
    for (final entry in place.timeOfDay) {
      final match = RegExp(
        r'(\d{1,2})(?::(\d{2}))?\s*(AM|PM)?\s*[-–]\s*(\d{1,2})(?::(\d{2}))?\s*(AM|PM)?',
        caseSensitive: false,
      ).firstMatch(entry);
      if (match == null) continue;
      int hour(String? h, String? m, String? ap) {
        var v = int.parse(h ?? '0');
        if (ap?.toUpperCase() == 'PM' && v < 12) v += 12;
        if (ap?.toUpperCase() == 'AM' && v == 12) v = 0;
        return v * 60 + int.parse(m ?? '0');
      }

      final open = hour(match.group(1), match.group(2), match.group(3));
      var close = hour(match.group(4), match.group(5), match.group(6));
      if (close <= open) close += 24 * 60;
      final current = now.hour * 60 + now.minute;
      if (current >= open && current < close) return true;
    }
    return false;
  }

  static List<CityModel> similarCities(CityModel city, List<CityModel> all) {
    return all
        .where((c) => c.cId != city.cId && c.country == city.country)
        .take(5)
        .toList();
  }
}
