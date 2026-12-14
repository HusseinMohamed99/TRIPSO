import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/services/guided_tour.dart';

/// Explore Near Me data rules.
///
/// A point only appears here when its coordinates are *verified*:
/// either one of the curated [gizaTourPoints] (coordinates checked
/// against published references, see guided_tour.dart) or a catalog
/// place that carries both coordinates and a `verifiedAt` date.
/// Places without verified coordinates are excluded and the UI says
/// so — distances are never estimated from a city name or address.
class VerifiedPoint {
  const VerifiedPoint({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.lat,
    required this.lng,
    this.areaEn = '',
    this.areaAr = '',
    this.historyEn = '',
    this.historyAr = '',
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final double lat;
  final double lng;
  final String areaEn;
  final String areaAr;
  final String historyEn;
  final String historyAr;

  String name(bool ar) => ar && nameAr.isNotEmpty ? nameAr : nameEn;
  String area(bool ar) => ar && areaAr.isNotEmpty ? areaAr : areaEn;
  String history(bool ar) => ar && historyAr.isNotEmpty ? historyAr : historyEn;
}

class NearbyPoint {
  const NearbyPoint({
    required this.point,
    required this.distanceMetersValue,
    required this.bearingDegreesValue,
  });

  final VerifiedPoint point;
  final double distanceMetersValue;
  final double bearingDegreesValue;
}

class NearMe {
  NearMe._();

  /// Radius choices offered in the UI, in kilometres.
  static const List<int> radiusOptionsKm = [1, 5, 10, 25, 50];

  static bool _validCoords(double? lat, double? lng) =>
      lat != null &&
      lng != null &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180 &&
      !(lat == 0 && lng == 0);

  /// Every verified point the app can honestly place on a map:
  /// curated Giza points plus catalog [places] that carry verified
  /// coordinates. Duplicates (same id, or same name at the same
  /// coordinates) collapse to one.
  static List<VerifiedPoint> verifiedPoints({
    Iterable<PlaceModel> places = const [],
    String areaName = '',
  }) {
    final points = <VerifiedPoint>[
      for (final p in gizaTourPoints)
        VerifiedPoint(
          id: 'giza:${p.id}',
          nameEn: p.nameEn,
          nameAr: p.nameAr,
          lat: p.lat,
          lng: p.lng,
          areaEn: 'Giza Plateau',
          areaAr: 'هضبة الجيزة',
          historyEn: p.historyEn,
          historyAr: p.historyAr,
        ),
    ];
    for (final place in places) {
      if (place.verifiedAt == null) continue;
      if (!_validCoords(place.latitude, place.longitude)) continue;
      points.add(
        VerifiedPoint(
          id: 'place:${place.pId}',
          nameEn: place.name,
          nameAr: '',
          lat: place.latitude!,
          lng: place.longitude!,
          areaEn: areaName,
          historyEn: place.history,
        ),
      );
    }
    final seen = <String>{};
    return [
      for (final point in points)
        if (seen.add(
          '${point.id}|${point.nameEn.toLowerCase()}|'
          '${point.lat.toStringAsFixed(5)},${point.lng.toStringAsFixed(5)}',
        ))
          point,
    ];
  }

  /// Points within [radiusKm] of the user, nearest first.
  static List<NearbyPoint> withinRadius(
    List<VerifiedPoint> points, {
    required double lat,
    required double lng,
    required int radiusKm,
  }) {
    final ranked = rankAll(points, lat: lat, lng: lng);
    return ranked
        .where((n) => n.distanceMetersValue <= radiusKm * 1000)
        .toList();
  }

  /// All points ranked nearest-first, whatever the distance — used
  /// for the honest "nearest verified point is X away" empty state.
  static List<NearbyPoint> rankAll(
    List<VerifiedPoint> points, {
    required double lat,
    required double lng,
  }) {
    final ranked = [
      for (final point in points)
        NearbyPoint(
          point: point,
          distanceMetersValue: distanceMeters(lat, lng, point.lat, point.lng),
          bearingDegreesValue: bearingDegrees(lat, lng, point.lat, point.lng),
        ),
    ]..sort((a, b) => a.distanceMetersValue.compareTo(b.distanceMetersValue));
    return ranked;
  }

  /// "850 m" under a kilometre, "12.4 km" above it.
  static String formatDistance(double meters, {required bool ar}) {
    if (meters < 1000) {
      return ar ? '${meters.round()} متر' : '${meters.round()} m';
    }
    final km = meters / 1000;
    final text = km >= 100 ? km.round().toString() : km.toStringAsFixed(1);
    return ar ? '$text كم' : '$text km';
  }

  /// Eight-point compass label for a bearing, ar/en.
  static String compassLabel(double bearing, {required bool ar}) {
    const en = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
    const arLabels = [
      'شمال',
      'شمال شرق',
      'شرق',
      'جنوب شرق',
      'جنوب',
      'جنوب غرب',
      'غرب',
      'شمال غرب',
    ];
    final index = (((bearing % 360) + 22.5) ~/ 45) % 8;
    return ar ? arLabels[index] : en[index];
  }
}
