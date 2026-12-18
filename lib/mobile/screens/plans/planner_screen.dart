import 'dart:convert';

import 'package:tripso/shared/widget/tripso_icon.dart';

import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/trip_extras.dart';
import 'package:tripso/shared/widget/share_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/day_timeline.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/budget_card.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/day_timeline_widget.dart';
import 'package:tripso/shared/widget/route_placeholder.dart';
import 'package:tripso/shared/localization/app_locale.dart';

/// Atlas Journal trip detail screen.
///
/// Route contract (read this before navigating here):
/// * `routeName == 'PlannerScreen'`.
/// * Arguments: the trip key, a city id ([String]), passed via
///   `ModalRoute.settings.arguments`, e.g.
///   `navigateTo(context, routeName: PlannerScreen.routeName, arguments: cityId)`.
///   Anything else falls back to the currently selected city
///   (`TripsoNotifier.cityModel`).
/// * Data comes from the notifier (Group D contract):
///   `loadAllPlanDays()` fills `allDaysPlans`
///   (`Map<int, List<PlanModel>>`, keys 1..7 always present) and
///   `currentTripStartDate` (null for old trips without a start date).
///
/// Shows, for that city: header (city photo/name), countdown to the
/// start date, day-by-day timeline ([DayTimelineWidget]), a total
/// budget card ([BudgetCard], summed across ALL days — fixing the old
/// one-day caveat), and a packing checklist persisted in
/// SharedPreferences under `tripso_packing_<cityId>`.
///
/// Known limit (do not work around it here — the notifier owns it):
/// `loadAllPlanDays()` applies the same city filter as the old
/// `getMyAllPlan`, i.e. it only loads plans for the currently selected
/// city. A trip for another city only appears once that city is
/// selected.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});
  static const String routeName = 'PlannerScreen';

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  static List<String> get _defaultPacking => <String>[
    trStatic('pack_passport'),
    trStatic('tickets_label'),
    trStatic('pack_charger'),
    trStatic('pack_sunscreen'),
    trStatic('pack_water'),
  ];

  String? _cityId;
  bool _didInit = false;
  List<_PackingItem> _packing = <_PackingItem>[];
  bool _packingLoaded = false;
  final TextEditingController _newItemController = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    final TripsoNotifier tripso = ref.read(tripsoProvider.notifier);
    _cityId = args is String && args.isNotEmpty ? args : tripso.cityModel?.cId;
    // Deferred to after the first frame (as MyPlans/TripMode already do):
    // loadAllPlanDays publishes its loading state synchronously, and
    // Riverpod forbids modifying a provider during didChangeDependencies.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(tripsoProvider.notifier).loadAllPlanDays();
    });
    if (_cityId != null) _loadPacking(_cityId!);
  }

  @override
  void dispose() {
    _newItemController.dispose();
    super.dispose();
  }

  String get _packingKey => 'tripso_packing_${_cityId ?? 'unknown'}';

  Future<void> _loadPacking(String cityId) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(_packingKey);
    List<_PackingItem> items;
    if (raw == null || raw.isEmpty) {
      items = _defaultPacking
          .map((title) => _PackingItem(title: title, done: false))
          .toList();
    } else {
      try {
        final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
        items = decoded
            .whereType<Map<String, dynamic>>()
            .map(
              (entry) => _PackingItem(
                title: (entry['title'] as String?) ?? '',
                done: (entry['done'] as bool?) ?? false,
              ),
            )
            .where((item) => item.title.isNotEmpty)
            .toList();
        if (items.isEmpty) {
          items = _defaultPacking
              .map((title) => _PackingItem(title: title, done: false))
              .toList();
        }
      } catch (_) {
        items = _defaultPacking
            .map((title) => _PackingItem(title: title, done: false))
            .toList();
      }
    }
    if (!mounted) return;
    setState(() {
      _packing = items;
      _packingLoaded = true;
    });
  }

  Future<void> _savePacking() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = jsonEncode(
      _packing
          .map(
            (item) => <String, dynamic>{'title': item.title, 'done': item.done},
          )
          .toList(),
    );
    await prefs.setString(_packingKey, raw);
  }

  CityModel? _cityFor(TripsoNotifier tripso, String? cityId) {
    if (cityId == null) return tripso.cityModel;
    for (final CityModel city in tripso.city) {
      if (city.cId == cityId) return city;
    }
    if (tripso.cityModel?.cId == cityId) return tripso.cityModel;
    return null;
  }

  /// Plans of this trip only: `allDaysPlans` is already filtered to the
  /// selected city by the notifier, but the planCityID check keeps this
  /// correct if that ever changes.
  Map<int, List<PlanModel>> _tripDays(TripsoNotifier tripso) {
    final Map<int, List<PlanModel>> result = <int, List<PlanModel>>{};
    final List<int> days = tripso.allDaysPlans.keys.toList()..sort();
    for (final int day in days) {
      final List<PlanModel> plans =
          (tripso.allDaysPlans[day] ?? const <PlanModel>[])
              .where((plan) => _cityId == null || plan.planCityID == _cityId)
              .toList();
      if (plans.isNotEmpty) result[day] = plans;
    }
    return result;
  }

  String _formatDate(DateTime date) {
    final DateTime d = date.toLocal();
    return '${localizedMonthShort(d.month)} ${d.day}, ${d.year}';
  }

  String _countdownText(DateTime? startDate) {
    if (startDate == null) return trStatic('no_start_date_set');
    final DateTime now = DateTime.now();
    final DateTime startDay = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int diff = startDay.difference(today).inDays;
    if (diff > 1) return trStatic('days_to_go', {'n': '$diff'});
    if (diff == 1) return trStatic('tomorrow_one_day');
    if (diff == 0) return trStatic('trip_starts_today');
    return trStatic('trip_started_ago', {'n': '${-diff}'});
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final TripsoNotifier tripso = ref.watch(tripsoProvider.notifier);
        final CityModel? city = _cityFor(tripso, _cityId);
        final Map<int, List<PlanModel>> tripDays = _tripDays(tripso);
        final DateTime? startDate = tripso.currentTripStartDate;

        // Total budget across ALL days (not one day, as the old
        // MyPlans card did). TripBudgetSummary.summarize takes ticket
        // strings grouped by day — it parses them itself.
        final Map<int, List<String>> ticketsByDay = <int, List<String>>{};
        int stopCount = 0;
        for (final MapEntry<int, List<PlanModel>> entry in tripDays.entries) {
          ticketsByDay[entry.key] = entry.value
              .map((plan) => plan.planTickets)
              .toList();
          stopCount += entry.value.length;
        }
        final TripBudgetSummary budget = TripBudgetSummary.summarize(
          ticketsByDay,
        );

        final List<DayTimeline> timelines = tripDays.entries.map((entry) {
          final int day = entry.key;
          return DayTimeline(
            dayIndex: day,
            date: startDate?.add(Duration(days: day - 1)),
            stops: entry.value.map((plan) {
              // planTimeOfDay holds opening hours per weekday, not a
              // visit time — the first entry is the best available
              // label, falling back to 09:00. Unparseable times sort
              // last inside DayTimelineWidget.
              final String time =
                  plan.planTimeOfDay.isNotEmpty &&
                      plan.planTimeOfDay.first.trim().isNotEmpty
                  ? plan.planTimeOfDay.first
                  : '09:00';
              return DayStop(
                name: plan.planName.trim().isEmpty
                    ? 'Saved place'
                    : plan.planName,
                unavailableReason: plan.unavailableReason,
                timeOfDay: time,
                ticketPrice: plan.planTickets,
              );
            }).toList(),
          );
        }).toList();

        final int packedCount = _packing.where((item) => item.done).length;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                if (Navigator.canPop(context)) pop(context);
              },
              icon: const Icon(Icons.arrow_back),
            ),
            title: Text(
              city?.name ?? context.tr('my_trip'),
              style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              IconButton(
                tooltip: context.tr('share_plan'),
                icon: const Icon(Icons.share_outlined),
                onPressed: tripDays.isEmpty
                    ? null
                    : () {
                        final days = tripDays.keys.toList()..sort();
                        final stops = <String>[
                          for (final day in days)
                            for (final plan in tripDays[day]!)
                              '${context.tr('day_label', {'n': '$day'})} · ${plan.planName}',
                        ];
                        showTripsoShareCard(
                          context,
                          ShareCardData(
                            eyebrow: context.tr('tripso_plan_eyebrow'),
                            title: city?.name ?? context.tr('my_trip'),
                            subtitle: stops.take(4).join('\n'),
                            meta: context.tr('stops_days_meta', {
                              'stops': '${stops.length}',
                              'days': '${days.length}',
                            }),
                            imageUrl: city?.image ?? '',
                            deepLink: city == null
                                ? TripsoDeepLink.plans()
                                : TripsoDeepLink.city(city.cId),
                            fileStem: 'tripso-plan-${city?.cId ?? 'trip'}',
                          ),
                        );
                      },
              ),
              IconButton(
                tooltip: context.tr('export_plan_file'),
                icon: const Icon(Icons.file_download_outlined),
                onPressed: tripDays.isEmpty
                    ? null
                    : () => TripExtras.exportPlanFile(
                        city?.name ?? context.tr('my_trip'),
                        tripDays,
                      ),
              ),
            ],
          ),
          body: tripso.plansError != null
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.r),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(context.tr('could_not_load_trip')),
                        Text(tripso.plansError!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: tripso.retryPlanLoading,
                          child: Text(context.tr('retry')),
                        ),
                      ],
                    ),
                  ),
                )
              : tripso.plansLoading && tripDays.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : tripDays.isEmpty
              ? _EmptyTripView(
                  cityName: city?.name,
                  onExplore: () {
                    // One clear next action: back to the Explore
                    // tab, where places are added to days.
                    tripso.changeIndex(0);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20).r,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (city != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20).r,
                          child: SizedBox(
                            height: 200.h,
                            width: double.infinity,
                            child: AtlasNetworkImage(
                              imageUrl: city.image,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      SizedBox(height: 16.h),
                      Text(
                        city?.name ?? context.tr('my_trip'),
                        style: GoogleFonts.outfit(
                          fontSize: 28.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (city == null)
                        Text(context.tr('destination_unavailable_retained')),
                      if (tripDays.values
                          .expand((plans) => plans)
                          .any((plan) => plan.unavailableReason != null))
                        Text(context.tr('some_places_unavailable')),
                      if (city != null)
                        Text(
                          context.tr('country_days_stops', {
                            'country': context.countryLabel(city.country),
                            'days': '${tripDays.length}',
                            'stops': '$stopCount',
                          }),
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            color: Theme.of(context).textTheme.bodySmall?.color
                                ?.withValues(alpha: 0.65),
                          ),
                        ),
                      SizedBox(height: 24.h),
                      _CountdownCard(
                        startDate: startDate,
                        text: _countdownText(startDate),
                        formatDate: _formatDate,
                      ),
                      SizedBox(height: 24.h),
                      BudgetCard(summary: budget),
                      SizedBox(height: 24.h),
                      Text(
                        context.tr('day_by_day'),
                        style: GoogleFonts.outfit(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      ...timelines.map(
                        (timeline) => IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                width: 32.w,
                                child: Column(
                                  children: [
                                    SizedBox(height: 8.h),
                                    Container(
                                      width: 24.r,
                                      height: 24.r,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Theme.of(context).cardColor,
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                      ),
                                      child: Text(
                                        '${timeline.dayIndex}',
                                        style: GoogleFonts.outfit(
                                          fontSize: 12.sp,
                                        ),
                                      ),
                                    ),
                                    if (timeline != timelines.last)
                                      const Expanded(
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
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: DayTimelineWidget(timeline: timeline),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 24.h),
                      _PackingCard(
                        items: _packing,
                        loaded: _packingLoaded,
                        packedCount: packedCount,
                        controller: _newItemController,
                        onToggle: (index, done) {
                          setState(() {
                            _packing[index] = _PackingItem(
                              title: _packing[index].title,
                              done: done,
                            );
                          });
                          _savePacking();
                        },
                        onRemove: (index) {
                          setState(() {
                            _packing.removeAt(index);
                          });
                          _savePacking();
                        },
                        onAdd: () {
                          final String title = _newItemController.text.trim();
                          if (title.isEmpty) return;
                          setState(() {
                            _packing.add(
                              _PackingItem(title: title, done: false),
                            );
                            _newItemController.clear();
                          });
                          _savePacking();
                        },
                      ),
                      SizedBox(height: 12.h),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _PackingItem {
  const _PackingItem({required this.title, required this.done});

  final String title;
  final bool done;
}

class _CountdownCard extends StatelessWidget {
  const _CountdownCard({
    required this.startDate,
    required this.text,
    required this.formatDate,
  });

  final DateTime? startDate;
  final String text;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20).r,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(20).r,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12).r,
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(14).r,
            ),
            child: TripsoIcon(TripsoIconName.clock, size: 24.sp),
          ),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('departure_label'),
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                SizedBox(height: 2.h),
                Text.rich(
                  TextSpan(
                    children: [
                      for (final part in text.split(
                        RegExp(r'(?<=\d)(?=\D)|(?<=\D)(?=\d)'),
                      ))
                        TextSpan(
                          text: part,
                          style: RegExp(r'^\d+$').hasMatch(part)
                              ? GoogleFonts.outfit(
                                  fontSize: 28.sp,
                                  letterSpacing: 3,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                )
                              : GoogleFonts.outfit(
                                  fontSize: 18.sp,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                        ),
                    ],
                  ),
                ),
                if (startDate != null)
                  Text(
                    context.tr('starts_on_date', {
                      'date': formatDate(startDate!),
                    }),
                    style: GoogleFonts.outfit(
                      fontSize: 13.sp,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  Text(
                    context.tr('pick_start_countdown'),
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class _PackingCard extends StatelessWidget {
  const _PackingCard({
    required this.items,
    required this.loaded,
    required this.packedCount,
    required this.controller,
    required this.onToggle,
    required this.onRemove,
    required this.onAdd,
  });

  final List<_PackingItem> items;
  final bool loaded;
  final int packedCount;
  final TextEditingController controller;
  final void Function(int index, bool done) onToggle;
  final void Function(int index) onRemove;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16).r,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TripsoIcon(TripsoIconName.suitcase, size: 20.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    context.tr('packing_checklist'),
                    style: GoogleFonts.outfit(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  context.tr('packed_count', {
                    'packed': '$packedCount',
                    'total': '${items.length}',
                  }),
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    color: Theme.of(context).textTheme.bodySmall?.color
                        ?.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            if (!loaded)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8).r,
                child: Text(
                  context.tr('nothing_pack_yet'),
                  style: GoogleFonts.outfit(fontSize: 14.sp),
                ),
              )
            else
              ...List.generate(items.length, (index) {
                final _PackingItem item = items[index];
                return Row(
                  children: [
                    Checkbox(
                      value: item.done,
                      activeColor: Theme.of(context).cardColor,
                      checkColor: Theme.of(context).colorScheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.onSurface,
                        width: 1,
                      ),
                      onChanged: (value) => onToggle(index, value ?? false),
                    ),
                    Expanded(
                      child: Text(
                        item.title,
                        style: GoogleFonts.outfit(
                          fontSize: 15.sp,
                          decoration: item.done
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => onRemove(index),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: context.tr('remove_item'),
                    ),
                  ],
                );
              }),
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: context.tr('add_item_hint'),
                      hintStyle: GoogleFonts.outfit(fontSize: 14.sp),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14).r,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ).r,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => onAdd(),
                  ),
                ),
                SizedBox(width: 8.w),
                IconButton.filled(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: TripColors.paperWhite,
                  ),
                  tooltip: context.tr('add_item'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Planner empty state (preview steps 41/47): route-spine day stations
/// waiting for stops, then ONE clear next action.
class _EmptyTripView extends StatelessWidget {
  const _EmptyTripView({this.cityName, required this.onExplore});

  final String? cityName;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RouteSpineDays(
            dayLabels: [
              for (var day = 1; day <= 3; day++)
                context.tr('day_label', {'n': '$day'}),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('no_stops_trip_yet'),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            cityName == null
                ? context.tr('add_places_details_page')
                : context.tr('add_places_city_details', {'city': cityName!}),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 14,
              height: 1.6,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: onExplore,
              icon: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: TripColors.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const TripsoIcon(TripsoIconName.compass, size: 19),
              ),
              label: Text(
                context.tr('explore_destinations'),
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: TripColors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: TripColors.coral,
                foregroundColor: TripColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
