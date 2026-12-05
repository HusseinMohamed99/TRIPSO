import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Horizontal weather strip for the place-details screen (TRIPSO v3).
///
/// Takes a list of [WeatherModel] days and renders one card per day:
/// weekday, condition icon, temperature and min/max.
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
    if (days.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16).r,
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24).r,
        ),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 22.sp,
              color: TripColors.sunset,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                'Weather unavailable right now — check your connection and try again.',
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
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
        SizedBox(
          height: 144.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (context, index) => SizedBox(width: 12.w),
            itemBuilder: (context, index) {
              final WeatherModel day = days[index];
              final DateTime date = day.date.toLocal();
              final String weekday = _weekdays[date.weekday - 1];
              final String month = _months[date.month - 1];
              return Container(
                width: 104.w,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ).r,
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(24).r,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      weekday,
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$month ${date.day}',
                      style: GoogleFonts.outfit(
                        fontSize: 11.sp,
                        color: Theme.of(
                          context,
                        ).textTheme.bodySmall?.color?.withValues(alpha: 0.65),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    SizedBox(
                      width: 40.w,
                      height: 40.h,
                      child: CachedNetworkImage(
                        imageUrl: _iconUrl(day.image),
                        fit: BoxFit.contain,
                        errorWidget: (context, url, error) => Icon(
                          Icons.wb_sunny_outlined,
                          size: 28.sp,
                          color: TripColors.gold,
                        ),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _temp(day.temp),
                        maxLines: 1,
                        style: GoogleFonts.fraunces(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${_temp(day.minTemp)} / ${_temp(day.maxTemp)}',
                        maxLines: 1,
                        style: GoogleFonts.outfit(
                          fontSize: 11.sp,
                          color: Theme.of(
                            context,
                          ).textTheme.bodySmall?.color?.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (days.length == 1) ...[
          SizedBox(height: 8.h),
          Text(
            'Live forecast for today — the weather service returns one day at a time.',
            style: GoogleFonts.outfit(
              fontSize: 12.sp,
              fontStyle: FontStyle.italic,
              color: Theme.of(
                context,
              ).textTheme.bodySmall?.color?.withValues(alpha: 0.6),
            ),
          ),
        ],
      ],
    );
  }
}
