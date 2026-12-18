import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// The same all-days ticket summary, presented as an expense ledger.
class BudgetCard extends StatelessWidget {
  const BudgetCard({
    super.key,
    required this.summary,
    this.currencySymbol = '\$',
  });
  final TripBudgetSummary summary;
  final String currencySymbol;

  String _money(double value) {
    final bool isWhole = value.truncateToDouble() == value;
    return '$currencySymbol${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(6.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('trip_budget'),
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 22.sp,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 12.h),
          Divider(height: 1, color: theme.dividerColor),
          if (summary.perDay.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12.h),
              child: Text(
                context.tr('budget_no_stops'),
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...summary.perDay.entries.map(
              (entry) => Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('day_label', {'n': '${entry.key}'}),
                            style: GoogleFonts.outfit(fontSize: 14.sp),
                          ),
                        ),
                        if (entry.key == summary.mostExpensiveDay) ...[
                          Icon(
                            Icons.star,
                            size: 14.sp,
                            color: theme.brightness == Brightness.dark
                                ? TripColors.darkBrass
                                : TripColors.brass,
                          ),
                          SizedBox(width: 8.w),
                        ],
                        Expanded(
                          child: Text(
                            _money(entry.value),
                            textAlign: TextAlign.end,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 14.sp,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: theme.dividerColor),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16.w,
              runSpacing: 8.h,
              children: [
                Text(
                  context.tr('total_label'),
                  style: GoogleFonts.dmSerifDisplay(fontSize: 22.sp),
                ),
                Text(
                  _money(summary.total),
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 28.sp,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Text(
            summary.itemCount == 1
                ? context.tr('one_stop')
                : context.tr('stops_count', {'n': '${summary.itemCount}'}),
            style: GoogleFonts.outfit(
              fontSize: 12.sp,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
