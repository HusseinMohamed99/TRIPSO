import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:tripso/mobile/screens/plans/my_plans.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/trip_mode.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// Trip Mode — "Start My Trip".
///
/// Shows today's slice of the user's own saved plan, the next stop,
/// and a check-in stamp for every stop visited. Stamps live on this
/// device only. No start date, no stops, or a rest day are all shown
/// honestly instead of being filled in.
class TripModeScreen extends ConsumerStatefulWidget {
  const TripModeScreen({super.key});
  static const String routeName = 'TripModeScreen';

  @override
  ConsumerState<TripModeScreen> createState() => _TripModeScreenState();
}

class _TripModeScreenState extends ConsumerState<TripModeScreen> {
  /// Day the user is previewing via the chip row; null = resolved day.
  int? _previewDay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(tripsoProvider.notifier).loadAllPlanDays();
    });
  }

  String _key(TripsoNotifier tripso, int dayIndex, PlanModel stop) =>
      TripMode.stopKey(
        startDate: tripso.currentTripStartDate,
        dayIndex: dayIndex,
        stop: stop,
      );

  Future<void> _toggleStamp(String key, bool checked) async {
    if (checked) {
      await TripCheckInStore.undo(key);
    } else {
      await TripCheckInStore.checkIn(key);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('trip_mode'))),
      body: Consumer(
        builder: (context, ref, child) {
          ref.watch(tripsoProvider);
          final tripso = ref.watch(tripsoProvider.notifier);
          if (tripso.plansLoading && tripso.allDaysPlans.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final resolved = TripMode.resolve(
            allDaysPlans: tripso.allDaysPlans,
            startDate: tripso.currentTripStartDate,
            today: DateTime.now(),
          );
          if (resolved.phase == TripPhase.noPlan) {
            return _EmptyTrip(ar: ar);
          }
          final dayIndex = _previewDay ?? resolved.dayIndex;
          final stops = tripso.allDaysPlans[dayIndex] ?? const <PlanModel>[];
          final keys = [for (final s in stops) _key(tripso, dayIndex, s)];
          final stamped = TripCheckInStore.checkedCount(keys);
          final next = TripMode.nextStop(
            stops,
            (s) => TripCheckInStore.isCheckedIn(_key(tripso, dayIndex, s)),
          );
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
                          ar ? 'رحلتك النهارده' : 'Your trip today',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 28.sp,
                            height: 1.12,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          _phaseLine(ar, resolved),
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            height: 1.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (stops.isNotEmpty)
                    StampBadge(
                      text:
                          '$stamped/${stops.length}\n${ar ? 'أختام' : 'STAMPS'}',
                      size: 76,
                    ),
                ],
              ),
              if (resolved.phase == TripPhase.undated) ...[
                SizedBox(height: 16.h),
                FilledButton.icon(
                  onPressed: () async {
                    await tripso.setTripStartDate(DateTime.now());
                    if (mounted) setState(() => _previewDay = null);
                  },
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(
                    ar ? 'ابدأ رحلتي النهارده' : 'Start my trip today',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
              SizedBox(height: 20.h),
              // One elegant scrollable row of day chips — never wraps.
              FilterChipRow(
                labels: [
                  ar ? 'النهارده' : 'Today',
                  for (final day in resolved.plannedDays)
                    ar ? 'يوم $day' : 'Day $day',
                ],
                selectedIndex: _previewDay == null
                    ? 0
                    : resolved.plannedDays.indexOf(_previewDay!) + 1,
                onSelected: (index) => setState(
                  () => _previewDay = index == 0
                      ? null
                      : resolved.plannedDays[index - 1],
                ),
              ),
              SizedBox(height: 20.h),
              if (stops.isEmpty)
                Text(
                  ar
                      ? 'مفيش محطات مخططة لليوم ده — يوم راحة.'
                      : 'No stops planned for this day — a rest day.',
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else ...[
                SectionHeader(
                  title: next == null
                      ? (ar ? 'خلّصت محطات اليوم' : 'Day complete')
                      : (ar ? 'المحطة الجاية' : 'Next stop'),
                  subtitle: next == null
                      ? (ar
                            ? 'كل محطات اليوم اتختمت. برافو!'
                            : 'Every stop today is stamped. Well done!')
                      : next.planName,
                ),
                SizedBox(height: 14.h),
                for (var i = 0; i < stops.length; i++) ...[
                  _StopTile(
                    ar: ar,
                    index: i,
                    stop: stops[i],
                    isNext: identical(stops[i], next),
                    stamp: TripCheckInStore.stampFor(keys[i]),
                    onToggle: () => _toggleStamp(
                      keys[i],
                      TripCheckInStore.isCheckedIn(keys[i]),
                    ),
                  ),
                  if (i < stops.length - 1) const RouteDivider(),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  String _phaseLine(bool ar, TripModeDay day) {
    final date = day.date == null
        ? ''
        : ' · ${DateFormat('EEEE, d MMMM', ar ? 'ar' : 'en').format(day.date!)}';
    return switch (day.phase) {
      TripPhase.noPlan => '',
      TripPhase.undated =>
        ar
            ? 'لسه مفيش تاريخ بداية — بنعرض يوم ${day.dayIndex} من خطتك.'
            : 'No start date set yet — showing Day ${day.dayIndex} of your plan.',
      TripPhase.beforeStart =>
        ar
            ? 'الرحلة تبدأ بعد ${day.daysUntilStart} يوم — دي أول محطاتك.$date'
            : 'Your trip starts in ${day.daysUntilStart} '
                  '${day.daysUntilStart == 1 ? 'day' : 'days'} — here is Day ${day.dayIndex}.$date',
      TripPhase.today =>
        ar
            ? 'يوم ${day.dayIndex} من رحلتك$date'
            : 'Day ${day.dayIndex} of your trip$date',
      TripPhase.afterEnd =>
        ar
            ? 'الرحلة خلصت — دي محطات آخر يوم (يوم ${day.dayIndex}).$date'
            : 'Trip finished — these are your last day\'s stops (Day ${day.dayIndex}).$date',
    };
  }
}

class _StopTile extends StatelessWidget {
  const _StopTile({
    required this.ar,
    required this.index,
    required this.stop,
    required this.isNext,
    required this.stamp,
    required this.onToggle,
  });

  final bool ar;
  final int index;
  final PlanModel stop;
  final bool isNext;
  final DateTime? stamp;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final checked = stamp != null;
    final details = <String>[
      if (stop.planAddress.trim().isNotEmpty) stop.planAddress.trim(),
      if (stop.planTimeOfDay.isNotEmpty) stop.planTimeOfDay.join(' · '),
      stop.planTickets.trim().isEmpty
          ? (ar ? 'معلومات التذاكر غير متاحة' : 'Ticket info unavailable')
          : stop.planTickets.trim(),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20.r,
            backgroundColor: checked
                ? theme.colorScheme.primary
                : theme.cardColor,
            foregroundColor: checked
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurfaceVariant,
            child: checked
                ? const Icon(Icons.check, size: 20)
                : Text('${index + 1}'),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stop.planName,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 19.sp,
                    height: 1.15,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  details.join('\n'),
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    height: 1.45,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (checked) ...[
                  SizedBox(height: 4.h),
                  MonoData(
                    '${ar ? 'اتختم' : 'STAMPED'} '
                    '${DateFormat('d MMM, HH:mm').format(stamp!)}',
                  ),
                ],
                SizedBox(height: 10.h),
                if (isNext && !checked)
                  FilledButton.icon(
                    onPressed: onToggle,
                    icon: const Icon(Icons.approval_outlined),
                    label: Text(
                      ar ? 'أنا هنا — اختمها' : 'I am here — stamp it',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: onToggle,
                    icon: Icon(checked ? Icons.undo : Icons.approval_outlined),
                    label: Text(
                      checked
                          ? (ar ? 'شيل الختم' : 'Remove stamp')
                          : (ar ? 'اختم المحطة' : 'Stamp this stop'),
                    ),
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

class _EmptyTrip extends StatelessWidget {
  const _EmptyTrip({required this.ar});
  final bool ar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.all(24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: CompassMark(size: 96)),
          SizedBox(height: 20.h),
          Text(
            ar ? 'لسه مفيش رحلة تبدأها' : 'No trip to start yet',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 26.sp,
              color: theme.colorScheme.onSurface,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            ar
                ? 'اعمل خطة وحط فيها محطات، وبعدها ارجع هنا عشان تبدأ يومك وتختم كل محطة تزورها.'
                : 'Build a plan with stops first, then come back here to '
                      'start your day and stamp every stop you visit.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 15.sp,
              height: 1.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          SizedBox(height: 20.h),
          FilledButton.icon(
            onPressed: () =>
                navigateTo(context, routeName: MyPlansScreen.routeName),
            icon: const Icon(Icons.map_outlined),
            label: Text(ar ? 'روح لخططي' : 'Go to my plans'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }
}
