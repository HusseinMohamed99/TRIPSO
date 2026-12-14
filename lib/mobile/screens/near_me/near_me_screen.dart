import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/near_me.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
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
  Position? _position;
  String? _error;
  bool _locating = false;
  int _radiusKm = 10;

  Future<void> _locate(bool ar) async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(
          () => _error = ar
              ? 'خدمة الموقع مقفولة على الجهاز. شغّلها وحاول تاني.'
              : 'Location services are off on this device. Turn them on and try again.',
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(
          () => _error = ar
              ? 'محتاجين إذن الموقع عشان نرتب الأماكن حسب قربها منك. من غيره مش هنخمّن مكانك.'
              : 'Location permission is needed to rank places by distance. Without it we will not guess where you are.',
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (mounted) setState(() => _position = pos);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = ar
              ? 'معرفناش نحدد موقعك. جرّب في مكان مفتوح.'
              : 'Could not get your location. Try again outdoors.',
        );
      }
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
      body: BlocBuilder<TripsoCubit, TripsoStates>(
        builder: (context, state) {
          final cubit = TripsoCubit.get(context);
          final points = NearMe.verifiedPoints(
            places: [...cubit.place, ...cubit.popularPlace],
            areaName: cubit.cityModel?.name ?? '',
          );
          final pos = _position;
          final nearby = pos == null
              ? const <NearbyPoint>[]
              : NearMe.withinRadius(
                  points,
                  lat: pos.latitude,
                  lng: pos.longitude,
                  radiusKm: _radiusKm,
                );
          final nearest = pos == null || points.isEmpty
              ? null
              : NearMe.rankAll(
                  points,
                  lat: pos.latitude,
                  lng: pos.longitude,
                ).first;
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
                          style: GoogleFonts.dmSerifDisplay(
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
                  style: GoogleFonts.dmSerifDisplay(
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
