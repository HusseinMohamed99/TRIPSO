import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/location_map_card.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// Explore Near Me.
///
/// Ranks only places whose coordinates are verified (curated Giza
/// points + catalog places carrying coordinates and a verified date)
/// by real distance from the device. When nothing verified is inside
/// the chosen radius, the screen says so and names the nearest
/// verified point with its true distance — never a guessed one.
class NearMeScreen extends StatefulWidget {
  const NearMeScreen({super.key});
  static const String routeName = 'NearMeScreen';

  @override
  State<NearMeScreen> createState() => _NearMeScreenState();
}

class _NearMeScreenState extends State<NearMeScreen> {
  LocationFix? _position;
  String? _error;
  bool _skipped = false;
  bool _locating = false;
  int _radiusKm = 10;

  Future<void> _locate(bool ar) async {
    setState(() {
      _locating = true;
      _error = null;
      _skipped = false;
    });
    try {
      // Shared in-context flow: service check + permission + one read.
      // Location stays on-device; nothing is stored or sent.
      final fix = await locateWithPermission();
      if (mounted) setState(() => _position = fix);
    } on LocationAccessException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = switch (e.problem) {
          LocationAccessProblem.serviceOff =>
            ar
                ? 'خدمة الموقع مقفولة على الجهاز. شغّلها وحاول تاني، أو اختار مدينة بنفسك تحت.'
                : 'Location services are off on this device. Turn them on and try again, or pick a city yourself below.',
          LocationAccessProblem.deniedForever =>
            ar
                ? 'إذن الموقع مقفول من الإعدادات. تقدر تفتحه من إعدادات الجهاز، أو تختار مدينة بنفسك وتكمّل عادي.'
                : 'Location permission is off in settings. You can enable it in device settings, or pick a city yourself and carry on.',
          LocationAccessProblem.denied =>
            ar
                ? 'تمام، من غير موقع مش هنخمّن مكانك. اختار مدينة بنفسك تحت وكمّل عادي.'
                : 'No problem — without location we will not guess where you are. Pick a city yourself below and carry on.',
          LocationAccessProblem.failed =>
            ar
                ? 'معرفناش نحدد موقعك. جرّب في مكان مفتوح، أو اختار مدينة بنفسك تحت.'
                : 'Could not get your location. Try again outdoors, or pick a city yourself below.',
        },
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('near_me'))),
      body: Consumer(
        builder: (context, ref, child) {
          ref.watch(tripsoProvider);
          final tripso = ref.watch(tripsoProvider.notifier);
          final points = NearMe.verifiedPoints(
            places: [...tripso.place, ...tripso.popularPlace],
            areaName: tripso.cityModel?.name ?? '',
          );
          final pos = _position;
          final nearby = pos == null
              ? const <NearbyPoint>[]
              : NearMe.withinRadius(
                  points,
                  lat: pos.lat,
                  lng: pos.lng,
                  radiusKm: _radiusKm,
                );
          final nearest = pos == null || points.isEmpty
              ? null
              : NearMe.rankAll(points, lat: pos.lat, lng: pos.lng).first;
          return ListView(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 32.h),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CompassMark(size: 64),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ar ? 'إيه القريب منك؟' : 'What is near you?',
                          style: GoogleFonts.outfit(
                            fontSize: 28.sp,
                            height: 1.12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          ar
                              ? 'بنرتب بس الأماكن اللي إحداثياتها موثقة (${points.length} مكان لحد دلوقتي). الأماكن من غير إحداثيات موثقة مش بتظهر هنا.'
                              : 'Only places with verified coordinates are ranked (${points.length} so far). Places without verified coordinates do not appear here.',
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            height: 1.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 18.h),
              FilledButton.icon(
                onPressed: _locating ? null : () => _locate(ar),
                icon: _locating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_outlined),
                label: Text(
                  pos == null
                      ? (ar ? 'حدد موقعي' : 'Find my location')
                      : (ar ? 'حدّث موقعي' : 'Refresh my location'),
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                locationPrivacyText(ar),
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  height: 1.6,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (pos == null)
                TextButton(
                  onPressed: () => setState(() {
                    _skipped = true;
                    _error = null;
                  }),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(
                    ar
                        ? 'مش دلوقتي — كمّل من غير موقع'
                        : 'Not now — continue without location',
                  ),
                ),
              if (_error != null) ...[
                SizedBox(height: 12.h),
                Text(
                  _error!,
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    height: 1.5,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              if ((_skipped || _error != null) && pos == null) ...[
                SizedBox(height: 14.h),
                Text(
                  ar ? 'اختار مدينة بنفسك:' : 'Pick a city yourself:',
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 10.h),
                ManualCityPicker(
                  cities: tripso.city,
                  onPick: (city) => openCityDetails(context, city),
                ),
              ],
              if (pos != null) ...[
                SizedBox(height: 18.h),
                // Drawn map (preview step 20): your pin at your real
                // location, nearest verified places projected from
                // their real coordinates — geography never flips.
                Builder(
                  builder: (context) {
                    final shown = nearby.take(3).toList();
                    final projected = projectPins(
                      userLat: pos.lat,
                      userLng: pos.lng,
                      points: [
                        for (final n in shown)
                          (lat: n.point.lat, lng: n.point.lng),
                      ],
                    );
                    final catalogue = [...tripso.place, ...tripso.popularPlace];
                    return DrawnLocationMap(
                      pins: [
                        MapPinData(
                          label: ar ? 'انت هنا' : 'You are here',
                          x: 0.5,
                          y: 0.46,
                          isUser: true,
                          initial:
                              tripso.userModel?.firstName.trim().isNotEmpty ==
                                  true
                              ? tripso.userModel!.firstName
                                    .trim()
                                    .characters
                                    .first
                              : '',
                          imageUrl: tripso.userModel?.image ?? '',
                        ),
                        for (var i = 0; i < shown.length; i++)
                          () {
                            // Real catalogue photo + tap target when the
                            // verified point is a catalogue place.
                            final place = cataloguePlaceForPoint(
                              shown[i].point,
                              catalogue,
                            );
                            return MapPinData(
                              label: shown[i].point.name(ar),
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
                            );
                          }(),
                      ],
                      routeTo: shown.isEmpty ? -1 : 1,
                    );
                  },
                ),
                SizedBox(height: 8.h),
                Text(
                  ar
                      ? 'المسافات تقريبية ومحسوبة من إحداثيات الأماكن الحقيقية، وموقعك مش بيتحفظ ولا بيتبعت لحد.'
                      : 'Distances are approximate, computed from the places’ real coordinates; your location is not saved or sent anywhere.',
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    height: 1.6,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              SizedBox(height: 18.h),
              // One elegant scrollable row of radius chips — never wraps.
              FilterChipRow(
                labels: [
                  for (final km in NearMe.radiusOptionsKm)
                    ar ? '$km كم' : '$km km',
                ],
                selectedIndex: NearMe.radiusOptionsKm.indexOf(_radiusKm),
                onSelected: (index) =>
                    setState(() => _radiusKm = NearMe.radiusOptionsKm[index]),
              ),
              SizedBox(height: 20.h),
              if (pos == null)
                Text(
                  ar
                      ? 'دوس «حدد موقعي» وهنرتب الأماكن الموثقة حسب قربها منك فعلًا.'
                      : 'Tap "Find my location" and verified places will be ranked by their real distance from you.',
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else if (nearby.isEmpty) ...[
                SectionHeader(
                  title: ar
                      ? 'مفيش أماكن موثقة في $_radiusKm كم'
                      : 'No verified places within $_radiusKm km',
                ),
                SizedBox(height: 10.h),
                Text(
                  nearest == null
                      ? (ar
                            ? 'لسه مفيش أماكن بإحداثيات موثقة في الكتالوج.'
                            : 'The catalog has no verified-coordinate places yet.')
                      : (ar
                            ? 'أقرب مكان موثق هو ${nearest.point.name(ar)} على بعد ${NearMe.formatDistance(nearest.distanceMetersValue, ar: ar)} ${NearMe.compassLabel(nearest.bearingDegreesValue, ar: ar)}. جرّب نطاق أكبر.'
                            : 'The nearest verified place is ${nearest.point.name(ar)}, ${NearMe.formatDistance(nearest.distanceMetersValue, ar: ar)} ${NearMe.compassLabel(nearest.bearingDegreesValue, ar: ar)} of you. Try a wider radius.'),
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else ...[
                SectionHeader(
                  title: ar ? 'الأقرب ليك' : 'Closest to you',
                  subtitle: ar
                      ? '${nearby.length} مكان موثق في $_radiusKm كم'
                      : '${nearby.length} verified '
                            '${nearby.length == 1 ? 'place' : 'places'} within $_radiusKm km',
                ),
                SizedBox(height: 8.h),
                for (var i = 0; i < nearby.length; i++) ...[
                  _NearbyTile(ar: ar, nearby: nearby[i]),
                  if (i < nearby.length - 1) const RouteDivider(),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

class _NearbyTile extends StatelessWidget {
  const _NearbyTile({required this.ar, required this.nearby});

  final bool ar;
  final NearbyPoint nearby;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final point = nearby.point;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.change_history_outlined,
            size: 26.sp,
            color: theme.colorScheme.primary,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.name(ar),
                  style: GoogleFonts.outfit(
                    fontSize: 19.sp,
                    height: 1.15,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (point.area(ar).isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    point.area(ar),
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                SizedBox(height: 6.h),
                MonoData(
                  '${NearMe.formatDistance(nearby.distanceMetersValue, ar: ar)} · '
                  '${NearMe.compassLabel(nearby.bearingDegreesValue, ar: ar)} · '
                  '${nearby.bearingDegreesValue.round()}°',
                ),
                if (point.history(ar).isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Text(
                    point.history(ar),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      height: 1.45,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                SizedBox(height: 10.h),
                OutlinedButton.icon(
                  onPressed: () => MapUtils.urlLauncher(
                    Uri.parse(
                      'https://www.google.com/maps/search/?api=1'
                      '&query=${point.lat},${point.lng}',
                    ),
                  ),
                  icon: const Icon(Icons.directions_outlined),
                  label: Text(ar ? 'افتح في الخرائط' : 'Open in maps'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
