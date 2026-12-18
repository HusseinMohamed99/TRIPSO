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

/// The drawn map itself: street grid, river band, dashed route from
/// the user pin to [routeTo] (index into [pins], -1 for none), and
/// photo pins. Physical positions only — never mirrored.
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
            Offset at(MapPinData p) =>
                Offset(p.x * size.width, p.y * size.height);
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _DrawnMapPainter(
                      dark: dark,
                      routeFrom: userIndex >= 0 ? at(pins[userIndex]) : null,
                      routeTo: routeTo >= 0 && routeTo < pins.length
                          ? at(pins[routeTo])
                          : null,
                    ),
                  ),
                ),
                for (final pin in pins)
                  Positioned(
                    // Physical left/top: geography never flips (DESIGN §8).
                    left: (pin.x * size.width - 48).clamp(0, size.width - 96),
                    top: (pin.y * size.height - 34).clamp(0, size.height - 84),
                    width: 96,
                    child: _MapPin(pin: pin),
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
            pin.initial.isEmpty ? '؟' : pin.initial,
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
        // Real place photo + tap target when the verified point is a
        // catalogue place; identity pin otherwise.
        final place = cataloguePlaceForPoint(point, places);
        pins.add(
          MapPinData(
            label: point.name(ar),
            x: projected[i].x,
            y: projected[i].y,
            imageUrl: place?.image ?? '',
            onTap: place == null
                ? null
                : () => openPlaceDetails(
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
