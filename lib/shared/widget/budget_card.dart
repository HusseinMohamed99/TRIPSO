import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/styles/theme.dart';

/// Budget summary card for a custom plan (Sunset Explorer revamp, Group C).
///
/// Shows the total ticket cost, one row per day, and how many stops the
/// total covers. The most expensive day gets a gold star. When the plan
/// has no stops yet it shows a friendly empty state instead of rows.
class BudgetCard extends StatelessWidget {
  const BudgetCard({super.key, required this.summary, this.currencySymbol = '\$'});

  /// Summarised ticket costs, e.g. from
  /// `TripBudgetSummary.summarize(ticketsByDay)`.
  final TripBudgetSummary summary;

  /// Symbol shown before every amount. No currency conversion is done —
  /// this is display only.
  final String currencySymbol;

  String _money(double value) {
    final bool isWhole = value.truncateToDouble() == value;
    return '$currencySymbol${value.toStringAsFixed(isWhole ? 0 : 2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      color: ThemeApp.secondaryColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24).r,
      ),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8).r,
      child: Padding(
        padding: const EdgeInsets.all(16).r,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8).r,
                  decoration: BoxDecoration(
                    color: ThemeApp.primaryColor,
                    borderRadius: BorderRadius.circular(12).r,
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: ThemeApp.secondaryColor,
                    size: 22.sp,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    'Trip budget',
                    style: GoogleFonts.roboto(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.bold,
                      color: ThemeApp.blackPrimary,
                    ),
                  ),
                ),
                Text(
                  _money(summary.total),
                  style: GoogleFonts.roboto(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: ThemeApp.primaryColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Divider(height: 1.h, color: ThemeApp.blackPrimary.withValues(alpha: 0.15)),
            SizedBox(height: 8.h),
            if (summary.perDay.isEmpty)
              Text(
                'No stops in this plan yet — add a place to see its ticket cost here.',
                style: GoogleFonts.roboto(
                  fontSize: 13.sp,
                  color: ThemeApp.blackPrimary.withValues(alpha: 0.6),
                ),
              )
            else
              ...summary.perDay.entries.map((entry) {
                final bool isMostExpensive =
                    entry.key == summary.mostExpensiveDay;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4).r,
                  child: Row(
                    children: [
                      Text(
                        'Day ${entry.key}',
                        style: GoogleFonts.roboto(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                          color: ThemeApp.blackPrimary,
                        ),
                      ),
                      if (isMostExpensive) ...[
                        SizedBox(width: 6.w),
                        Icon(
                          Icons.star,
                          size: 14.sp,
                          color: ThemeApp.blueColor,
                        ),
                      ],
                      const Spacer(),
                      Text(
                        _money(entry.value),
                        style: GoogleFonts.roboto(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: ThemeApp.blackPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            SizedBox(height: 8.h),
            Text(
              summary.itemCount == 1
                  ? '1 stop'
                  : '${summary.itemCount} stops',
              style: GoogleFonts.roboto(
                fontSize: 12.sp,
                color: ThemeApp.blackPrimary.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
