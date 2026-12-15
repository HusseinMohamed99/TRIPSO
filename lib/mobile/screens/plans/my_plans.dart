import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Atlas Journal trips, grouped by city.
///
/// Keeps class name and `routeName == 'MyPlans'`.
///
/// Trips are grouped by city from the cubit's `allDaysPlans`
/// (`Map<int, List<PlanModel>>`, keys 1..7 always present, loaded via
/// `loadAllPlanDays()` in [initState]). Each trip card shows the city
/// (name/photo via a `cubit.city` lookup), days count and total budget
/// (sum of [TripBudget.parseTicketPrice] over that city's plans across
/// all days). Tapping a trip opens [PlannerScreen] with the city id as
/// arguments. FAB (+) opens [SelectDateScreen], as before.
///
/// Known limit (do not work around it here — the cubit owns it):
/// `loadAllPlanDays()` applies the same city filter as the old
/// `getMyAllPlan`, so it only loads plans for the currently selected
/// city. In practice the list therefore shows the selected city's
/// trip; trips for other cities appear once their city is selected.
/// Grouping is still done by city so the screen stays correct if the
/// cubit ever loads more than one city.
///
/// Fallback: if `allDaysPlans` is empty but the old single-day list
/// `cubit.allPlan` has items, those are grouped instead so old data
/// still shows.
class MyPlansScreen extends StatefulWidget {
  const MyPlansScreen({super.key});
  static const String routeName = 'MyPlans';

  @override
  State<MyPlansScreen> createState() => _MyPlansScreenState();
}

class _MyPlansScreenState extends State<MyPlansScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      TripsoCubit.get(context).loadAllPlanDays();
    });
  }

  CityModel? _cityFor(TripsoCubit cubit, String cityId) {
    for (final CityModel city in cubit.city) {
      if (city.cId == cityId) return city;
    }
    if (cubit.cityModel?.cId == cityId) return cubit.cityModel;
    return null;
  }

  /// Groups plans by city id. Returns one [_TripGroup] per city, each
  /// holding the set of day indexes that have plans for that city.
  List<_TripGroup> _groupTrips(TripsoCubit cubit) {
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
        in cubit.allDaysPlans.entries) {
      if (entry.value.isNotEmpty) hasAllDaysPlans = true;
      for (final PlanModel plan in entry.value) {
        addPlan(entry.key, plan);
      }
    }

    // Fallback for data loaded the old way: `allPlan` holds the plans
    // of a single day, grouped by their stored day index.
    if (!hasAllDaysPlans && cubit.allPlan.isNotEmpty) {
      byCity.clear();
      for (final PlanModel plan in cubit.allPlan) {
        addPlan(plan.indexOfDays, plan);
      }
    }

    final List<_TripGroup> groups = byCity.values.toList();
    groups.sort((a, b) => a.cityId.compareTo(b.cityId));
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        final TripsoCubit cubit = TripsoCubit.get(context);
        final List<_TripGroup> trips = _groupTrips(cubit);

        return Scaffold(
          floatingActionButton: FloatingActionButton(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: TripColors.paperWhite,
            onPressed: () {
              navigateTo(context, routeName: SelectDateScreen.routeName);
            },
            child: const Icon(Icons.add),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20).r,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My trips',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 30.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    trips.isEmpty
                        ? 'Plan your next adventure.'
                        : trips.length == 1
                        ? '1 trip planned'
                        : '${trips.length} trips planned',
                    style: GoogleFonts.outfit(
                      fontSize: 14.sp,
                      color: Theme.of(
                        context,
                      ).textTheme.bodySmall?.color?.withValues(alpha: 0.65),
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
                          avatar: Icon(Icons.map_outlined, size: 18.sp),
                          label: Text(context.tr('my_plans')),
                          selected: true,
                          onSelected: (_) {},
                        ),
                        SizedBox(width: 8.w),
                        ActionChip(
                          avatar: Icon(Icons.people_alt_outlined, size: 18.sp),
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

                  if (cubit.plansError != null)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Could not load your trips.'),
                            Text(
                              cubit.plansError!,
                              textAlign: TextAlign.center,
                            ),
                            TextButton(
                              onPressed: cubit.retryPlanLoading,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else if (cubit.plansLoading && trips.isEmpty)
                    const Expanded(child: AtlasSkeletonList())
                  else if (trips.isEmpty)
                    Expanded(child: _EmptyTripsView(cubit: cubit))
                  else
                    Expanded(
                      child: ListView.separated(
                        itemCount: trips.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 16.h),
                        itemBuilder: (context, index) {
                          final _TripGroup trip = trips[index];
                          final CityModel? city = _cityFor(cubit, trip.cityId);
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
            if (city == null) const Text('Destination unavailable'),
            if (hasUnavailablePlaces) const Text('Contains unavailable places'),
            Wrap(
              spacing: 16.w,
              runSpacing: 8.h,
              children: [
                Text('$daysCount day${daysCount == 1 ? '' : 's'}'),
                Text('$stopsCount stop${stopsCount == 1 ? '' : 's'}'),
                MonoData(totalText),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTripsView extends StatelessWidget {
  const _EmptyTripsView({required this.cubit});

  final TripsoCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CompassMark(size: 100),
          SizedBox(height: 16.h),
          Text(
            'No trips yet',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            'Pick a city and a start date, then add the places you want to visit — your trip will live here.',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(fontSize: 14.sp),
          ),
          SizedBox(height: 24.h),
          ElevatedButton.icon(
            onPressed: () {
              // Back to the Explore tab (index 0), where cities live.
              cubit.changeIndex(0);
            },
            icon: FaIcon(FontAwesomeIcons.compass, size: 18.sp),
            label: Text(
              'Explore destinations',
              style: GoogleFonts.outfit(
                fontSize: 15.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: TripColors.paperWhite,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 14,
              ).r,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14).r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
