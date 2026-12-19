import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/near_me/near_me_screen.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/image_rights.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// Location-first map card (DESIGN.md §16, preview steps 5/12/14/20/21).
///
/// Drawn map, no maps package. The user's photo/avatar-or-initial pin
/// sits at his real location once he allows it; destination pins carry
/// real catalogue photos; a dashed route line runs from him to the
/// suggested (nearest verified) destination. Geography NEVER mirrors
/// with language: pins use physical left/top positions projected from
/// real coordinates, identical in Arabic and English.
///
/// Permission is asked in context with a «مش دلوقتي» skip; denied,
/// service-off and skip all land on a designed fallback (pick a city
/// manually). Location is used on-device only to order what is near —
/// never saved, never sent anywhere.

enum LocationAccessProblem { denied, deniedForever, serviceOff, failed }

class LocationAccessException implements Exception {
  const LocationAccessException(this.problem);
  final LocationAccessProblem problem;
}

class LocationFix {
  const LocationFix(this.lat, this.lng);
  final double lat;
  final double lng;
}

/// Shared in-context locate flow (home card + Near Me): service check,
/// permission request, one position read. Nothing is stored or sent.
Future<LocationFix> locateWithPermission() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationAccessException(LocationAccessProblem.serviceOff);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationAccessException(LocationAccessProblem.deniedForever);
    }
    if (permission == LocationPermission.denied) {
      throw const LocationAccessException(LocationAccessProblem.denied);
    }
    final pos = await Geolocator.getCurrentPosition();
    return LocationFix(pos.latitude, pos.longitude);
  } on LocationAccessException {
    rethrow;
  } catch (_) {
    throw const LocationAccessException(LocationAccessProblem.failed);
  }
}

/// The catalogue place behind a verified point, when there is one —
/// gives map pins their real (rights-gated) photo and a tap target.
/// Curated points with no catalogue place return null: identity pin,
/// never an invented photo.
PlaceModel? cataloguePlaceForPoint(
  VerifiedPoint point,
  List<PlaceModel> places,
) {
  for (final place in places) {
    if ('place:${place.pId}' == point.id || place.name == point.nameEn) {
      return place;
    }
  }
  return null;
}

/// The place a verified point opens — never null, so no pin or
/// cluster row is ever a dead tap target.
///
/// Catalogue points open their catalogue place. Curated points (the
/// Giza pyramids) have no individual catalogue entry — the catalogue
/// carries the complex as one place, and only once its city loads —
/// so they open a place built from the point's own verified data
/// (name, history, area, coordinates; see guided_tour.dart). Nothing
/// is invented: fields the point does not carry stay empty, and the
/// photo is the licensed Giza override already used for the complex.
PlaceModel placeForVerifiedPoint(VerifiedPoint point, List<PlaceModel> places) {
  final catalogue = cataloguePlaceForPoint(point, places);
  if (catalogue != null) return catalogue;
  final isGiza = point.id.startsWith('giza:');
  return PlaceModel(
    name: point.nameEn,
    nameAr: point.nameAr.isEmpty ? null : point.nameAr,
    history: point.historyEn,
    historyAr: point.historyAr.isEmpty ? null : point.historyAr,
    image: isGiza
        ? ImageRights.overrideFor('Giza', 'Pyramids of Giza') ?? ''
        : '',
    location: point.areaEn,
    address: point.areaEn,
    timeOfDay: const [],
    tickets: '',
    pId: point.id,
    isPopular: false,
    rate: '',
    latitude: point.lat,
    longitude: point.lng,
    // Giza coordinates verified 2026-12-10 (guided_tour.dart).
    verifiedAt: isGiza ? DateTime(2026, 12, 10) : null,
  );
}

/// Privacy in plain words, shown on the ask itself (DESIGN §16).
String locationPrivacyText(bool ar) => ar
    ? 'الموقع بيُستخدم على موبايلك بس عشان نرتب اللي حواليك، ومش بيتحفظ ولا بيتبعت لحد، وتقدر تقفله أي وقت من الإعدادات.'
    : 'Your location is used on your phone only to order what is near you. It is not saved, not sent anywhere, and you can turn it off anytime in settings.';

/// One pin on the drawn map. [x]/[y] are physical fractions (0..1)
/// from the left/top — geography, so they never flip with language.
class MapPinData {
  const MapPinData({
    required this.label,
    required this.x,
    required this.y,
    this.imageUrl = '',
    this.isUser = false,
    this.initial = '',
    this.onTap,
  });

  final String label;
  final double x;
  final double y;
  final String imageUrl;
  final bool isUser;
  final String initial;
  final VoidCallback? onTap;
}

/// Projects real coordinates to physical map fractions around the user:
/// east is right, north is up, in both languages. Distances keep their
/// real relative bearing; the farthest pin sets the scale.
List<({double x, double y})> projectPins({
  required double userLat,
  required double userLng,
  required List<({double lat, double lng})> points,
}) {
  final cosLat = math.cos(userLat * math.pi / 180).abs().clamp(0.2, 1.0);
  final deltas = [
    for (final p in points)
      (dx: (p.lng - userLng) * cosLat, dy: p.lat - userLat),
  ];
  var maxAbs = 0.0;
  for (final d in deltas) {
    maxAbs = math.max(maxAbs, math.max(d.dx.abs(), d.dy.abs()));
  }
  if (maxAbs == 0) maxAbs = 1;
  return [
    for (final d in deltas)
      (
        x: (0.5 + (d.dx / maxAbs) * 0.36).clamp(0.10, 0.90),
        y: (0.46 - (d.dy / maxAbs) * 0.30).clamp(0.14, 0.78),
      ),
  ];
}

/// Pin footprint on the drawn map (photo + label). Two pins whose
/// footprints intersect would obscure each other — the Giza pyramids
/// seen from Cairo project within a few pixels of each other.
const double mapPinWidth = 96;
const double mapPinHeight = 84;

/// A group of pins rendered as one marker. Destination pins whose
/// footprints overlap cluster into a single count pin at the centroid
/// of their true projected points (geography stays honest: east is
/// right, north is up, never mirrored); tapping it lists every place
/// by name. The user pin never clusters.
class MapPinCluster {
  const MapPinCluster({required this.pins, required this.center});

  final List<MapPinData> pins;

  /// Physical anchor point in map pixels.
  final Offset center;

  bool get isCluster => pins.length > 1;
  bool get isUser => pins.first.isUser;

  Rect get rect => Rect.fromLTWH(
    center.dx - mapPinWidth / 2,
    center.dy - 34,
    mapPinWidth,
    mapPinHeight,
  );
}

/// Groups overlapping destination pins and nudges groups apart so no
/// two rendered footprints intersect. Deterministic: same pins and
/// size always produce the same layout, in both languages.
List<MapPinCluster> clusterMapPins(List<MapPinData> pins, Size size) {
  Offset anchor(MapPinData p) => Offset(p.x * size.width, p.y * size.height);
  bool overlaps(Offset a, Offset b) =>
      (a.dx - b.dx).abs() < mapPinWidth + 2 &&
      (a.dy - b.dy).abs() < mapPinHeight + 2;

  // Union-find over destination pins with intersecting footprints.
  final parent = List.generate(pins.length, (i) => i);
  int find(int i) => parent[i] == i ? i : parent[i] = find(parent[i]);
  for (var i = 0; i < pins.length; i++) {
    for (var j = i + 1; j < pins.length; j++) {
      if (pins[i].isUser || pins[j].isUser) continue;
      if (overlaps(anchor(pins[i]), anchor(pins[j]))) {
        parent[find(i)] = find(j);
      }
    }
  }
  final groups = <int, List<int>>{};
  for (var i = 0; i < pins.length; i++) {
    groups.putIfAbsent(find(i), () => []).add(i);
  }
  final clusters = [
    for (final indexes in groups.values)
      MapPinCluster(
        pins: [for (final i in indexes) pins[i]],
        center:
            indexes.map((i) => anchor(pins[i])).reduce((a, b) => a + b) /
            indexes.length.toDouble(),
      ),
  ];

  // Resolve remaining footprint intersections between groups (e.g. a
  // cluster sitting on the user pin) by moving destination groups
  // the smallest distance that clears the overlap. The user pin and
  // the map bounds are never violated.
  Offset clampCenter(Offset c) => Offset(
    c.dx.clamp(
      mapPinWidth / 2,
      math.max(mapPinWidth / 2, size.width - mapPinWidth / 2),
    ),
    c.dy.clamp(34, math.max(34, size.height - (mapPinHeight - 34))),
  );
  final centers = [for (final c in clusters) clampCenter(c.center)];
  for (var pass = 0; pass < 60; pass++) {
    var moved = false;
    for (var i = 0; i < clusters.length; i++) {
      for (var j = 0; j < clusters.length; j++) {
        if (i == j || clusters[j].isUser) continue;
        if (!overlaps(centers[i], centers[j])) continue;
        final dx = centers[j].dx - centers[i].dx;
        final dy = centers[j].dy - centers[i].dy;
        final pushX = mapPinWidth + 2 - dx.abs();
        final pushY = mapPinHeight + 2 - dy.abs();
        // Prefer the axis needing the smaller move; ties go vertical
        // so a cluster beside the user slides up/down, not off-map.
        final next = pushX < pushY
            ? centers[j].translate(dx >= 0 ? pushX : -pushX, 0)
            : centers[j].translate(0, dy >= 0 ? pushY : -pushY);
        final clamped = clampCenter(next);
        if (clamped != centers[j]) {
          centers[j] = clamped;
          moved = true;
        }
      }
    }
    if (!moved) break;
  }
  return [
    for (var i = 0; i < clusters.length; i++)
      MapPinCluster(pins: clusters[i].pins, center: centers[i]),
  ];
}

/// The drawn map itself: street grid, river band, dashed route from
/// the user pin to [routeTo] (index into [pins], -1 for none), and
/// photo pins. Physical positions only — never mirrored. Overlapping
/// destination pins cluster into one count pin (see [clusterMapPins]).
class DrawnLocationMap extends StatelessWidget {
  const DrawnLocationMap({
    super.key,
    required this.pins,
    this.routeTo = -1,
    this.height = 190,
  });

  final List<MapPinData> pins;
  final int routeTo;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final userIndex = pins.indexWhere((p) => p.isUser);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, height);
            final clusters = clusterMapPins(pins, size);
            Offset? centerOf(MapPinData pin) {
              for (final cluster in clusters) {
                if (cluster.pins.contains(pin)) return cluster.center;
              }
              return null;
            }

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DrawnMapPainter(
                      dark: dark,
                      routeFrom: userIndex >= 0
                          ? centerOf(pins[userIndex])
                          : null,
                      routeTo: routeTo >= 0 && routeTo < pins.length
                          ? centerOf(pins[routeTo])
                          : null,
                    ),
                  ),
                ),
                for (final cluster in clusters)
                  Positioned(
                    // Physical left/top: geography never flips (DESIGN §8).
                    left: cluster.rect.left,
                    top: cluster.rect.top,
                    width: mapPinWidth,
                    child: cluster.isCluster
                        ? _ClusterPin(cluster: cluster)
                        : _MapPin(pin: cluster.pins.single),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.pin});
  final MapPinData pin;

  @override
  Widget build(BuildContext context) {
    final diameter = pin.isUser ? 52.0 : 46.0;
    final hasPhoto = pin.imageUrl.trim().startsWith('https://');
    Widget face;
    if (hasPhoto) {
      face = AtlasNetworkImage(imageUrl: pin.imageUrl, fit: BoxFit.cover);
    } else if (pin.isUser) {
      // Avatar-or-initial pin on the coral→sunny identity gradient.
      face = DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [TripColors.coral, TripColors.sunny],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Text(
            pin.initial.isEmpty
                ? (Localizations.maybeLocaleOf(context)?.languageCode == 'ar'
                      ? '؟'
                      : '?')
                : pin.initial,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      );
    } else {
      // Identity placeholder (never a red X): pin icon on chip tint.
      face = const ColoredBox(
        color: TripColors.chipBg,
        child: Center(child: TripsoIcon(TripsoIconName.pin, size: 26)),
      );
    }
    return Semantics(
      button: pin.onTap != null,
      label: pin.label,
      child: GestureDetector(
        onTap: pin.onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 84,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: diameter,
                height: diameter,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: pin.isUser ? TripColors.coral : Colors.white,
                    width: 3,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x590B1E3A),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(child: face),
              ),
              const SizedBox(height: 3),
              Container(
                constraints: const BoxConstraints(maxWidth: 96),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: pin.isUser ? TripColors.coral : TripColors.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pin.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Count pin for clustered destinations: first place's photo, a count
/// badge, and a readable label. Tapping lists every clustered place
/// by name in a bottom sheet; each row keeps its own tap target.
class _ClusterPin extends StatelessWidget {
  const _ClusterPin({required this.cluster});
  final MapPinCluster cluster;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final count = cluster.pins.length;
    final label = ar ? '$count أماكن قريبة' : '$count nearby places';
    final first = cluster.pins.first;
    final hasPhoto = first.imageUrl.trim().startsWith('https://');
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () => _showClusterSheet(context, ar, label),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: mapPinHeight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x590B1E3A),
                          blurRadius: 14,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: hasPhoto
                          ? AtlasNetworkImage(
                              imageUrl: first.imageUrl,
                              fit: BoxFit.cover,
                            )
                          : const ColoredBox(
                              color: TripColors.chipBg,
                              child: Center(
                                child: TripsoIcon(TripsoIconName.pin, size: 26),
                              ),
                            ),
                    ),
                  ),
                  PositionedDirectional(
                    end: -6,
                    top: -6,
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: 22,
                        minHeight: 22,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: const BoxDecoration(
                        color: TripColors.coral,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$count',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Container(
                constraints: const BoxConstraints(maxWidth: mapPinWidth),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: TripColors.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showClusterSheet(BuildContext context, bool ar, String title) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final pin in cluster.pins)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: 52,
                  leading: const TripsoIcon(TripsoIconName.pin, size: 24),
                  title: Text(
                    pin.label,
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: pin.onTap == null
                      ? null
                      : () {
                          Navigator.of(sheetContext).pop();
                          pin.onTap!();
                        },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawnMapPainter extends CustomPainter {
  const _DrawnMapPainter({
    required this.dark,
    required this.routeFrom,
    required this.routeTo,
  });

  final bool dark;
  final Offset? routeFrom;
  final Offset? routeTo;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = dark ? const Color(0xFF0A1E3D) : const Color(0xFFE3EBFF),
    );
    // River band (physical diagonal, same in both languages).
    final river = Path()
      ..moveTo(size.width * 0.62, 0)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.5,
        size.width * 0.70,
        size.height,
      )
      ..lineTo(size.width * 0.86, size.height)
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.5,
        size.width * 0.78,
        0,
      )
      ..close();
    canvas.drawPath(
      river,
      Paint()..color = TripColors.teal.withValues(alpha: dark ? 0.28 : 0.20),
    );
    // Street grid.
    final street = Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.10 : 0.9)
      ..strokeWidth = 5;
    for (final f in [0.18, 0.42, 0.66, 0.88]) {
      canvas.drawLine(
        Offset(size.width * f, 0),
        Offset(size.width * (f - 0.06), size.height),
        street,
      );
    }
    for (final f in [0.26, 0.56, 0.84]) {
      canvas.drawLine(
        Offset(0, size.height * f),
        Offset(size.width, size.height * (f - 0.05)),
        street,
      );
    }
    // Dashed route: user → suggested destination.
    final from = routeFrom;
    final to = routeTo;
    if (from != null && to != null) {
      final mid = Offset((from.dx + to.dx) / 2, math.min(from.dy, to.dy) - 26);
      final path = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, to.dx, to.dy);
      final route = Paint()
        ..color = dark ? const Color(0xFF8FB0FF) : TripColors.cobalt
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final metric in path.computeMetrics()) {
        var d = 0.0;
        while (d < metric.length) {
          canvas.drawPath(
            metric.extractPath(d, math.min(d + 7, metric.length)),
            route,
          );
          d += 14;
        }
      }
      canvas.drawCircle(to, 4, Paint()..color = TripColors.coral);
    }
  }

  @override
  bool shouldRepaint(_DrawnMapPainter old) =>
      dark != old.dark || routeFrom != old.routeFrom || routeTo != old.routeTo;
}

/// Manual-city fallback: one horizontally scrollable row of real
/// catalogue cities (never wraps), each a ≥48 target.
class ManualCityPicker extends StatelessWidget {
  const ManualCityPicker({
    super.key,
    required this.cities,
    required this.onPick,
  });

  final List<CityModel> cities;
  final ValueChanged<CityModel> onPick;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    if (cities.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final city in cities) ...[
            OutlinedButton.icon(
              onPressed: () => onPick(city),
              icon: const TripsoIcon(TripsoIconName.pin, size: 18),
              label: Text(ArabicContent.cityName(city, ar ? 'ar' : 'en')),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                foregroundColor: theme.colorScheme.primary,
                side: BorderSide(color: theme.dividerColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

enum _CardState { idle, locating, located, skipped, problem }

/// The home location map card. [locate] is injectable for tests; the
/// real flow reuses the existing geolocator Near Me code path.
class LocationMapCard extends ConsumerStatefulWidget {
  const LocationMapCard({super.key, this.locate});

  final Future<LocationFix> Function()? locate;

  @override
  ConsumerState<LocationMapCard> createState() => _LocationMapCardState();
}

class _LocationMapCardState extends ConsumerState<LocationMapCard> {
  _CardState _state = _CardState.idle;
  LocationFix? _fix;
  LocationAccessProblem? _problem;

  Future<void> _ask() async {
    setState(() => _state = _CardState.locating);
    try {
      final fix = await (widget.locate ?? locateWithPermission)();
      if (!mounted) return;
      setState(() {
        _fix = fix;
        _state = _CardState.located;
      });
    } on LocationAccessException catch (e) {
      if (!mounted) return;
      setState(() {
        _problem = e.problem;
        _state = _CardState.problem;
      });
    }
  }

  String _problemText(bool ar) => switch (_problem) {
    LocationAccessProblem.serviceOff =>
      ar
          ? 'خدمة الموقع مقفولة على الجهاز. شغّلها وحاول تاني، أو اختار مدينة بنفسك.'
          : 'Location services are off on this device. Turn them on and try again, or pick a city yourself.',
    LocationAccessProblem.deniedForever =>
      ar
          ? 'إذن الموقع مقفول من الإعدادات. تقدر تفتحه من إعدادات الجهاز، أو تختار مدينة بنفسك وتكمّل عادي.'
          : 'Location permission is off in settings. You can enable it in device settings, or pick a city yourself and carry on.',
    LocationAccessProblem.denied =>
      ar ? 'تمام، من غير موقع مش هنخمّن مكانك. اختار مدينة بنفسك وكمّل عادي.' : 'No problem — without location we will not guess where you are. Pick a city yourself and carry on.',
    _ =>
      ar
          ? 'معرفناش نحدد موقعك. جرّب تاني في مكان مفتوح، أو اختار مدينة بنفسك.'
          : 'Could not get your location. Try again outdoors, or pick a city yourself.',
  };

  @override
  Widget build(BuildContext context) {
    ref.watch(tripsoProvider);
    final tripso = ref.watch(tripsoProvider.notifier);
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    final user = tripso.userModel;
    final firstName = user?.firstName.trim() ?? '';
    final initial = firstName.isEmpty ? '' : firstName.characters.first;
    final cities = tripso.city;
    // Suggested destinations: popular cities with a real photo first.
    final suggested = [...cities]
      ..sort((a, b) {
        int rank(CityModel c) =>
            (c.isPopular ? 0 : 2) + (c.image.trim().isEmpty ? 1 : 0);
        return rank(a).compareTo(rank(b));
      });

    // Pins + route for the current state.
    final pins = <MapPinData>[];
    var routeTo = -1;
    NearbyPoint? nearest;
    final fix = _fix;
    if (_state == _CardState.located && fix != null) {
      final places = [...tripso.place, ...tripso.popularPlace];
      final points = NearMe.verifiedPoints(
        places: places,
        areaName: tripso.cityModel?.name ?? '',
      );
      final ranked = NearMe.rankAll(points, lat: fix.lat, lng: fix.lng);
      nearest = ranked.isEmpty ? null : ranked.first;
      final shown = ranked.take(3).toList();
      final projected = projectPins(
        userLat: fix.lat,
        userLng: fix.lng,
        points: [for (final n in shown) (lat: n.point.lat, lng: n.point.lng)],
      );
      pins.add(
        MapPinData(
          label: ar ? 'انت هنا' : 'You are here',
          x: 0.5,
          y: 0.46,
          isUser: true,
          initial: initial,
          imageUrl: user?.image ?? '',
        ),
      );
      for (var i = 0; i < shown.length; i++) {
        final point = shown[i].point;
        // Every shown pin opens its place details — catalogue place
        // when matched, otherwise the point's own verified data.
        final place = placeForVerifiedPoint(point, places);
        pins.add(
          MapPinData(
            label: point.name(ar),
            x: projected[i].x,
            y: projected[i].y,
            imageUrl: place.image,
            onTap: () => openPlaceDetails(
              context,
              place,
              cityName: tripso.cityModel?.name,
            ),
          ),
        );
      }
      if (shown.isNotEmpty) routeTo = 1;
    } else {
      // Schematic preview before permission: suggested destination
      // photo pins on a dashed route, honestly captioned below —
      // no claim about where the user actually is.
      pins.add(
        MapPinData(
          label: ar ? 'انت' : 'You',
          x: 0.78,
          y: 0.72,
          isUser: true,
          initial: initial,
          imageUrl: user?.image ?? '',
        ),
      );
      const spots = [(x: 0.20, y: 0.24), (x: 0.52, y: 0.40)];
      for (var i = 0; i < suggested.length && i < spots.length; i++) {
        final city = suggested[i];
        pins.add(
          MapPinData(
            label: ArabicContent.cityName(city, ar ? 'ar' : 'en'),
            x: spots[i].x,
            y: spots[i].y,
            imageUrl: city.image,
            onTap: () => openCityDetails(context, city),
          ),
        );
      }
      if (pins.length > 1) routeTo = 1;
    }

    final located = _state == _CardState.located;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: theme.dividerColor, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        located
                            ? (ar
                                  ? 'انت هنا — ودي أقرب محطاتك'
                                  : 'You are here — your nearest stations')
                            : context.tr('near_me'),
                        style: GoogleFonts.outfit(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        located && nearest != null
                            ? (ar
                                  ? 'أقرب مكان موثق: ${nearest.point.name(ar)} · حوالي ${NearMe.formatDistance(nearest.distanceMetersValue, ar: ar)} ${NearMe.compassLabel(nearest.bearingDegreesValue, ar: ar)}'
                                  : 'Nearest verified place: ${nearest.point.name(ar)}, about ${NearMe.formatDistance(nearest.distanceMetersValue, ar: ar)} ${NearMe.compassLabel(nearest.bearingDegreesValue, ar: ar)} of you')
                            : context.tr('near_me_hint'),
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          height: 1.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: TripsoIcon(TripsoIconName.near, size: 24),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DrawnLocationMap(pins: pins, routeTo: routeTo),
            const SizedBox(height: 10),
            if (_state == _CardState.idle || _state == _CardState.locating) ...[
              Text(
                ar
                    ? 'نشوف اللي حواليك؟ لو فعّلت موقعك هنحط صورتك على الخريطة ونرتب أقرب الأماكن والوجهات من مكانك.'
                    : 'See what is around you? With location on, your photo goes on the map and the nearest places and destinations are ordered from where you are.',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  height: 1.6,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                locationPrivacyText(ar),
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  height: 1.6,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                ar
                    ? 'الخريطة دي توضيحية لحد ما تفعّل موقعك.'
                    : 'This map is a schematic until you turn location on.',
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  height: 1.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _state == _CardState.locating ? null : _ask,
                icon: _state == _CardState.locating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const TripsoIcon(TripsoIconName.near, size: 20),
                label: Text(ar ? 'استخدم موقعي' : 'Use my location'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => setState(() => _state = _CardState.skipped),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  ar
                      ? 'مش دلوقتي — كمّل من غير موقع'
                      : 'Not now — continue without location',
                ),
              ),
            ] else if (_state == _CardState.skipped ||
                _state == _CardState.problem) ...[
              Text(
                _state == _CardState.skipped
                    ? (ar
                          ? 'تمام، كمّل من غير موقع. اختار مدينة بنفسك:'
                          : 'All good — continue without location. Pick a city yourself:')
                    : _problemText(ar),
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  height: 1.6,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              ManualCityPicker(
                cities: cities,
                onPick: (city) => openCityDetails(context, city),
              ),
              const SizedBox(height: 6),
              Wrap(
                children: [
                  TextButton(
                    onPressed: _ask,
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    child: Text(
                      ar ? 'جرّب تفعيل الموقع تاني' : 'Try location again',
                    ),
                  ),
                  if (_problem == LocationAccessProblem.deniedForever)
                    TextButton(
                      onPressed: Geolocator.openAppSettings,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: Text(ar ? 'افتح الإعدادات' : 'Open settings'),
                    ),
                ],
              ),
            ] else ...[
              // Located: distances are computed from real coordinates.
              Text(
                nearest == null
                    ? (ar
                          ? 'لسه مفيش أماكن بإحداثيات موثقة قريبة منك في الكتالوج، فمش هنخمّن. اختار مدينة بنفسك:'
                          : 'No verified-coordinate places near you in the catalog yet, so we will not guess. Pick a city yourself:')
                    : (ar
                          ? 'المسافات محسوبة من إحداثيات الأماكن الحقيقية، وموقعك مش بيتحفظ ولا بيتبعت لحد.'
                          : 'Distances are computed from the places’ real coordinates; your location is not saved or sent anywhere.'),
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  height: 1.6,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (nearest == null) ...[
                const SizedBox(height: 10),
                ManualCityPicker(
                  cities: cities,
                  onPick: (city) => openCityDetails(context, city),
                ),
              ],
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () =>
                    navigateTo(context, routeName: NearMeScreen.routeName),
                icon: const TripsoIcon(TripsoIconName.near, size: 20),
                label: Text(ar ? 'شوف اللي حواليك' : 'See what is near you'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
