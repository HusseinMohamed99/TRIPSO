import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/day_timeline.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// A day of the journey drawn as nodes on a dashed route.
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
    if (minutes < 60) return trStatic('duration_minutes', {'n': '$minutes'});
    final int hours = minutes ~/ 60;
    final int rest = minutes % 60;
    return rest == 0
        ? trStatic('duration_hours', {'n': '$hours'})
        : trStatic('duration_hours_minutes', {'h': '$hours', 'm': '$rest'});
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
      elevation: 0,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8).r,
      child: Padding(
        padding: const EdgeInsets.all(16).r,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('day_label', {'n': '${timeline.dayIndex}'}),
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                if (dateText.isNotEmpty)
                  Text(
                    dateText,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 13.sp,
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.6),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),
            if (sorted.stops.isEmpty)
              Text(
                context.tr('no_stops_day'),
                style: GoogleFonts.outfit(
                  fontSize: 13.sp,
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.6),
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
                        width: 82.w,
                        child: Text(
                          stop.unavailableReason == null ? stop.timeOfDay : '—',
                          style: GoogleFonts.ibmPlexMono(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Container(
                            width: 12.w,
                            height: 12.w,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).cardColor,
                                width: 1,
                              ),
                            ),
                          ),
                          if (!isLast)
                            Expanded(
                              child: SizedBox(
                                width: 1,
                                child: RotatedBox(
                                  quarterTurns: 1,
                                  child: RouteDivider(),
                                ),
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
                                style: GoogleFonts.outfit(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                stop.unavailableReason ??
                                    '${_formatDuration(stop.durationMinutes)}\n${context.tr('tickets_amount', {'amount': stop.ticketPrice})}',
                                style: GoogleFonts.outfit(
                                  fontSize: 12.sp,
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.6),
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
            Divider(
              height: 1.h,
              color: Theme.of(context).colorScheme.onSurface
                  .withValues(alpha: 0.15),
            ),
            SizedBox(height: 8.h),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 16.w,
              runSpacing: 8.h,
              children: [
                Text(
                  context.tr('total_duration', {
                    'duration': _formatDuration(sorted.totalMinutes()),
                  }),
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  context.tr('tickets_amount', {
                    'amount':
                        '\$${ticketsTotal.toStringAsFixed(ticketsWhole ? 0 : 2)}',
                  }),
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.primary,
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
