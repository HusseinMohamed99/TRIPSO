import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/planner_screen.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/plans/shared_plans_screen.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/mobile/screens/plan_ideas/plan_ideas_screen.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/route_placeholder.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Atlas Journal trips, grouped by city.
///
/// Keeps class name and `routeName == 'MyPlans'`.
///
/// Trips are grouped by city from the notifier's `allDaysPlans`
/// (`Map<int, List<PlanModel>>`, keys 1..7 always present, loaded via
/// `loadAllPlanDays()` in [initState]). Each trip card shows the city
/// (name/photo via a `tripso.city` lookup), days count and total budget
/// (sum of [TripBudget.parseTicketPrice] over that city's plans across
/// all days). Tapping a trip opens [PlannerScreen] with the city id as
/// arguments. FAB (+) opens [SelectDateScreen], as before.
///
/// Known limit (do not work around it here — the notifier owns it):
/// `loadAllPlanDays()` applies the same city filter as the old
/// `getMyAllPlan`, so it only loads plans for the currently selected
/// city. In practice the list therefore shows the selected city's
/// trip; trips for other cities appear once their city is selected.
/// Grouping is still done by city so the screen stays correct if the
/// tripso ever loads more than one city.
///
/// Fallback: if `allDaysPlans` is empty but the old single-day list
/// `tripso.allPlan` has items, those are grouped instead so old data
/// still shows.
class MyPlansScreen extends ConsumerStatefulWidget {
  const MyPlansScreen({super.key});
  static const String routeName = 'MyPlans';

  @override
  ConsumerState<MyPlansScreen> createState() => _MyPlansScreenState();
}

class _MyPlansScreenState extends ConsumerState<MyPlansScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(tripsoProvider.notifier).loadAllPlanDays();
    });
  }

  CityModel? _cityFor(TripsoNotifier tripso, String cityId) {
    for (final CityModel city in tripso.city) {
      if (city.cId == cityId) return city;
    }
    if (tripso.cityModel?.cId == cityId) return tripso.cityModel;
    return null;
  }

  /// Groups plans by city id. Returns one [_TripGroup] per city, each
  /// holding the set of day indexes that have plans for that city.
  List<_TripGroup> _groupTrips(TripsoNotifier tripso) {
    final Map<String, _TripGroup> byCity = <String, _TripGroup>{};

    void addPlan(int day, PlanModel plan) {
      final _TripGroup group = byCity.putIfAbsent(
        plan.planCityID,
        () => _TripGroup(cityId: plan.planCityID),
      );
      group.days.add(day);
      group.plans.add(plan);
    }

    bool hasAllDaysPlans = false;
    for (final MapEntry<int, List<PlanModel>> entry
        in tripso.allDaysPlans.entries) {
      if (entry.value.isNotEmpty) hasAllDaysPlans = true;
      for (final PlanModel plan in entry.value) {
        addPlan(entry.key, plan);
      }
    }

    // Fallback for data loaded the old way: `allPlan` holds the plans
    // of a single day, grouped by their stored day index.
    if (!hasAllDaysPlans && tripso.allPlan.isNotEmpty) {
      byCity.clear();
      for (final PlanModel plan in tripso.allPlan) {
        addPlan(plan.indexOfDays, plan);
      }
    }

    final List<_TripGroup> groups = byCity.values.toList();
    groups.sort((a, b) => a.cityId.compareTo(b.cityId));
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final TripsoNotifier tripso = ref.watch(tripsoProvider.notifier);
        final List<_TripGroup> trips = _groupTrips(tripso);

        return Scaffold(
          // Preview "خطة جديدة" coral pill (step 40): extended FAB at
          // preview button size (52 high, ≥48 target), duotone plus on
          // a white disc so it keeps contrast on coral.
          floatingActionButton: FloatingActionButton.extended(
            key: const ValueKey('my-plans-new-plan-fab'),
            backgroundColor: TripColors.coral,
            foregroundColor: TripColors.white,
            elevation: 0,
            extendedPadding: const EdgeInsetsDirectional.only(
              start: 10,
              end: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            onPressed: () {
              navigateTo(context, routeName: SelectDateScreen.routeName);
            },
            icon: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: TripColors.surface,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const TripsoIcon(TripsoIconName.plus, size: 19),
            ),
            label: Text(
              context.tr('new_plan'),
              style: GoogleFonts.outfit(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: TripColors.white,
              ),
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20).r,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('my_trips'),
                    style: GoogleFonts.outfit(
                      fontSize: 30.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    trips.isEmpty
                        ? context.tr('next_adventure')
                        : context.tripCount('planned', trips.length),
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      color: Theme.of(context).textTheme.bodySmall?.color
                          ?.withValues(alpha: 0.65),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  // One horizontally scrollable row: my trips / shared plans.
                  SizedBox(
                    height: 44.h,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        ChoiceChip(
                          avatar: const TripsoIcon(
                            TripsoIconName.route,
                            size: 19,
                          ),
                          label: Text(context.tr('my_plans')),
                          selected: true,
                          onSelected: (_) {},
                        ),
                        SizedBox(width: 8.w),
                        ActionChip(
                          avatar: const TripsoIcon(
                            TripsoIconName.users,
                            size: 19,
                          ),
                          label: Text(context.tr('shared_plans')),
                          onPressed: () {
                            navigateTo(
                              context,
                              routeName: SharedPlansScreen.routeName,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),

                  if (tripso.plansError != null)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(context.tr('load_trips_error')),
                            if (Localizations.localeOf(context).languageCode !=
                                'ar')
                              Text(
                                tripso.plansError!,
                                textAlign: TextAlign.center,
                              ),
                            TextButton(
                              onPressed: tripso.retryPlanLoading,
                              child: Text(context.tr('shared_retry')),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (tripso.plansLoading && trips.isEmpty)
                    const Expanded(child: AtlasSkeletonList())
                  else if (trips.isEmpty)
                    const Expanded(child: _EmptyTripsView())
                  else
                    Expanded(
                      child: ListView.separated(
                        itemCount: trips.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 16.h),
                        itemBuilder: (context, index) {
                          final _TripGroup trip = trips[index];
                          final CityModel? city = _cityFor(tripso, trip.cityId);
                          final double total = trip.plans.fold<double>(
                            0,
                            (sum, plan) =>
                                sum +
                                TripBudget.parseTicketPrice(plan.planTickets),
                          );
                          final bool isWhole =
                              total.truncateToDouble() == total;
                          return _TripCard(
                            city: city,
                            hasUnavailablePlaces: trip.plans.any(
                              (plan) => plan.unavailableReason != null,
                            ),
                            cityId: trip.cityId,
                            daysCount: trip.days.length,
                            stopsCount: trip.plans.length,
                            totalText:
                                '\$${total.toStringAsFixed(isWhole ? 0 : 2)}',
                            onTap: () {
                              navigateTo(
                                context,
                                routeName: PlannerScreen.routeName,
                                arguments: trip.cityId,
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TripGroup {
  _TripGroup({required this.cityId});

  final String cityId;

  /// Day indexes (1..7) that have at least one plan for this city.
  final Set<int> days = <int>{};

  final List<PlanModel> plans = <PlanModel>[];
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.city,
    required this.cityId,
    required this.hasUnavailablePlaces,
    required this.daysCount,
    required this.stopsCount,
    required this.totalText,
    required this.onTap,
  });

  final bool hasUnavailablePlaces;
  final CityModel? city;
  final String cityId;
  final int daysCount;
  final int stopsCount;
  final String totalText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(6).r,
      onTap: onTap,
      child: TicketCard(
        route: MonoData(cityId),
        title: Row(
          children: [
            Expanded(child: Text(city?.name ?? cityId)),
            Icon(
              Icons.chevron_right,
              size: 18.sp,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (city != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: SizedBox(
                  height: 120.h,
                  width: double.infinity,
                  child: AtlasNetworkImage(
                    imageUrl: city!.image,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Text(city!.country),
            ],
            SizedBox(height: 8.h),
            if (city == null) Text(context.tr('destination_unavailable')),
            if (hasUnavailablePlaces) Text(context.tr('places_unavailable')),
            Wrap(
              spacing: 16.w,
              runSpacing: 8.h,
              children: [
                Text(context.tripCount('days', daysCount)),
                Text(context.tripCount('stops', stopsCount)),
                MonoData(totalText),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Preview step 41 empty state: route identity tile, one clear primary
/// action (make the first plan), plan ideas as the quiet alternative.
class _EmptyTripsView extends StatelessWidget {
  const _EmptyTripsView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoutePlaceholder(
            icon: TripsoIconName.journal,
            title: context.tr('no_trips'),
            message: context.tr('no_trips_tip'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                navigateTo(context, routeName: SelectDateScreen.routeName);
              },
              icon: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: TripColors.surface,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const TripsoIcon(TripsoIconName.plus, size: 17),
              ),
              label: Text(
                context.tr('make_first_plan'),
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
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () {
                navigateTo(context, routeName: PlanIdeasScreen.routeName);
              },
              icon: const TripsoIcon(TripsoIconName.compass, size: 20),
              label: Text(
                context.tr('see_plan_ideas'),
                style: GoogleFonts.outfit(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: theme.cardColor,
                side: BorderSide(color: theme.dividerColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
          // Keep the FAB clear of the last action when scrolled.
          const SizedBox(height: 76),
        ],
      ),
    );
  }
}
