import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// Atlas Journal weather field log, shared by city and sight details.
///
/// Takes a list of [WeatherModel] days and renders one card per day:
/// mono date, condition/icon, serif temperature and min/max.
///
/// Honest single-day fallback: the weather provider only ever holds ONE
/// day ([WeatherModel] is parsed from `forecastday[0]` only), so callers
/// normally pass a one-element list. That is shown as-is — no fake
/// 7-day forecast is invented — with a small note underneath saying
/// only today is available. If the service ever returns more days,
/// they render automatically.
class WeatherStrip extends StatelessWidget {
  const WeatherStrip({super.key, required this.days});

  /// Weather days to show, earliest first. May be empty (no data yet)
  /// or contain a single day (the normal case today).
  final List<WeatherModel> days;

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _iconUrl(String raw) {
    if (raw.startsWith('http')) return raw;
    if (raw.startsWith('//')) return 'https:$raw';
    return raw;
  }

  String _temp(double value) {
    final bool isWhole = value.truncateToDouble() == value;
    return '${value.toStringAsFixed(isWhole ? 0 : 1)}°';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (days.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(6.r),
          border: Border.all(color: theme.dividerColor, width: 1),
        ),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 22.sp,
              color: theme.colorScheme.secondary,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'Weather unavailable right now — check your connection and try again.',
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final day in days) ...[
          Container(
            width: double.infinity,
            // Retain the overflow fix's 144h floor, while allowing long condition
            // text and larger accessibility fonts to grow instead of overflowing.
            constraints: BoxConstraints(minHeight: 144.h),
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(color: theme.dividerColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MonoData(
                  '${_weekdays[day.date.toLocal().weekday - 1]} ${_months[day.date.toLocal().month - 1]} ${day.date.toLocal().day}',
                ),
                SizedBox(height: 12.h),
                const RouteDivider(),
                SizedBox(height: 12.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 36.w,
                      height: 36.h,
                      child: CachedNetworkImage(
                        imageUrl: _iconUrl(day.image),
                        fit: BoxFit.contain,
                        errorWidget: (_, url, error) => Icon(
                          Icons.cloud_outlined,
                          size: 28.sp,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        day.weatherStateName,
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          height: 1.4,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _temp(day.temp),
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 28.sp,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            '${_temp(day.minTemp)} / ${_temp(day.maxTemp)}',
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 12.sp,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (day != days.last) SizedBox(height: 10.h),
        ],
        if (days.length == 1) ...[
          SizedBox(height: 8.h),
          Text(
            'Live forecast for today — the weather service returns one day at a time.',
            style: GoogleFonts.outfit(
              fontSize: 12.sp,
              fontStyle: FontStyle.italic,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
