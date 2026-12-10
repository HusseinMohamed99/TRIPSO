import 'dart:math' as math;

/// Curated guided-tour points. Coordinates verified 2026-12-10 from
/// published references (Wikipedia infoboxes / List of Egyptian
/// pyramids, UNESCO-listed Giza complex). Only points with verified
/// coordinates are included — never invented.
class TourPoint {
  const TourPoint({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.lat,
    required this.lng,
    required this.historyEn,
    required this.historyAr,
  });
  final String id, nameEn, nameAr, historyEn, historyAr;
  final double lat, lng;
}

const List<TourPoint> gizaTourPoints = [
  TourPoint(
    id: 'khufu',
    nameEn: 'Great Pyramid of Khufu',
    nameAr: 'هرم خوفو الأكبر',
    lat: 29.97917,
    lng: 31.13417,
    historyEn:
        'Built c. 2580–2560 BC for Pharaoh Khufu, the largest Egyptian pyramid and the oldest of the Seven Wonders of the Ancient World.',
    historyAr:
        'بُني حوالي 2580–2560 ق.م للملك خوفو، وهو أكبر أهرامات مصر وأقدم عجائب الدنيا السبع.',
  ),
  TourPoint(
    id: 'khafre',
    nameEn: 'Pyramid of Khafre',
    nameAr: 'هرم خفرع',
    lat: 29.97611,
    lng: 31.13083,
    historyEn:
        'Built c. 2570 BC for Pharaoh Khafre, son of Khufu. It appears tallest because it stands on higher ground.',
    historyAr:
        'بُني حوالي 2570 ق.م للملك خفرع ابن خوفو، ويبدو الأطول لأنه على أرض أعلى.',
  ),
  TourPoint(
    id: 'menkaure',
    nameEn: 'Pyramid of Menkaure',
    nameAr: 'هرم منكاورع',
    lat: 29.97250,
    lng: 31.12833,
    historyEn:
        'Built c. 2532–2504 BC for Pharaoh Menkaure, the smallest of the three Giza pyramids.',
    historyAr:
        'بُني حوالي 2532–2504 ق.م للملك منكاورع، وهو أصغر أهرامات الجيزة الثلاثة.',
  ),
];

double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  final dLat = (lat2 - lat1) * math.pi / 180;
  final dLng = (lng2 - lng1) * math.pi / 180;
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

/// Compass bearing 0-360 from point 1 to point 2.
double bearingDegrees(double lat1, double lng1, double lat2, double lng2) {
  final dLng = (lng2 - lng1) * math.pi / 180;
  final y = math.sin(dLng) * math.cos(lat2 * math.pi / 180);
  final x =
      math.cos(lat1 * math.pi / 180) * math.sin(lat2 * math.pi / 180) -
      math.sin(lat1 * math.pi / 180) *
          math.cos(lat2 * math.pi / 180) *
          math.cos(dLng);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

TourPoint nearestPoint(double lat, double lng, List<TourPoint> points) {
  return points.reduce(
    (a, b) =>
        distanceMeters(lat, lng, a.lat, a.lng) <=
            distanceMeters(lat, lng, b.lat, b.lng)
        ? a
        : b,
  );
}
