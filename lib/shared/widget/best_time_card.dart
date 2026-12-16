import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/services/climate_normals.dart';

/// Best-time-to-visit from sourced Wikipedia climate normals.
/// Cities without sourced normals get an honest unavailable note.
class BestTimeCard extends StatelessWidget {
  const BestTimeCard({super.key, required this.cityName});
  final String cityName;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final normals = ClimateNormals.forCity(cityName);
    final style = GoogleFonts.outfit(
      fontSize: 13.sp,
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (normals == null) {
      return Text(context.tr('no_climate', {'city': cityName}), style: style);
    }
    final best = normals.bestMonths;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('best_time'),
            style: GoogleFonts.outfit(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final m in best)
                Chip(
                  label: Text(
                    '${context.tripMonth(m)} · ${normals.lows[m].round()}–${normals.highs[m].round()}${context.tr('celsius')}',
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            context.tr('climate_note', {'source': normals.sourceTitle}),
            style: style.copyWith(fontSize: 12.sp, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}
