import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/day_timeline.dart';
import 'package:tripso/shared/styles/theme.dart';

/// Vertical day timeline (Sunset Explorer revamp, Group C).
///
/// Renders one day of a custom plan as a timeline: time label on the
/// left, a dot with a connecting line, and the stop name with its planned
/// duration and ticket price. Stops are shown in time order
/// ([DayTimeline.sortedByTime]); stops without a usable time go last.
/// A footer row shows the day's total time and total ticket cost.
class DayTimelineWidget extends StatelessWidget {
  const DayTimelineWidget({super.key, required this.timeline});

  final DayTimeline timeline;

  String _formatDuration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final int hours = minutes ~/ 60;
    final int rest = minutes % 60;
    return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final DateTime d = date.toLocal();
    final String month = d.month.toString().padLeft(2, '0');
    final String day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final DayTimeline sorted = timeline.sortedByTime();
    final String dateText = _formatDate(timeline.date);
    final double ticketsTotal = sorted.totalTickets();
    final bool ticketsWhole = ticketsTotal.truncateToDouble() == ticketsTotal;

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
                Expanded(
                  child: Text(
                    'Day ${timeline.dayIndex}',
                    style: GoogleFonts.roboto(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.bold,
                      color: ThemeApp.blackPrimary,
                    ),
                  ),
                ),
                if (dateText.isNotEmpty)
                  Text(
                    dateText,
                    style: GoogleFonts.roboto(
                      fontSize: 13.sp,
                      color: ThemeApp.blackPrimary.withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            if (sorted.stops.isEmpty)
              Text(
                'No stops planned for this day yet.',
                style: GoogleFonts.roboto(
                  fontSize: 13.sp,
                  color: ThemeApp.blackPrimary.withValues(alpha: 0.6),
                ),
              )
            else
              ...List.generate(sorted.stops.length, (int index) {
                final DayStop stop = sorted.stops[index];
                final bool isLast = index == sorted.stops.length - 1;
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 46.w,
                        child: Text(
                          stop.timeOfDay,
                          style: GoogleFonts.roboto(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: ThemeApp.primaryColor,
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            width: 12.w,
                            height: 12.w,
                            decoration: BoxDecoration(
                              color: ThemeApp.primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: ThemeApp.secondaryColor,
                                width: 2.w,
                              ),
                            ),
                          ),
                          if (!isLast)
                            Expanded(
                              child: Container(
                                width: 2.w,
                                color: ThemeApp.primaryColor.withValues(alpha: 0.4),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16).r,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stop.name,
                                style: GoogleFonts.roboto(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: ThemeApp.blackPrimary,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                '${_formatDuration(stop.durationMinutes)}  •  Tickets ${stop.ticketPrice}',
                                style: GoogleFonts.roboto(
                                  fontSize: 12.sp,
                                  color: ThemeApp.blackPrimary.withValues(alpha: 0.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            Divider(height: 1.h, color: ThemeApp.blackPrimary.withValues(alpha: 0.15)),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total ${_formatDuration(sorted.totalMinutes())}',
                  style: GoogleFonts.roboto(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: ThemeApp.blackPrimary,
                  ),
                ),
                Text(
                  'Tickets \$${ticketsTotal.toStringAsFixed(ticketsWhole ? 0 : 2)}',
                  style: GoogleFonts.roboto(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: ThemeApp.primaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
