import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/planner_screen.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/plan_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/styles/asset_path.dart';
import 'package:tripso/shared/styles/colors.dart';

/// "My trips" list — TRIPSO v3 ("Wander") rewrite.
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
            backgroundColor: TripColors.sunset,
            foregroundColor: TripColors.warmWhite,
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
                    style: GoogleFonts.fraunces(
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
                  SizedBox(height: 24.h),
                  if (trips.isEmpty)
                    Expanded(child: _EmptyTripsView(cubit: cubit))
                  else
                    Expanded(
                      child: ListView.separated(
                        itemCount: trips.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 16.h),
                        itemBuilder: (context, index) {
                          final _TripGroup trip = trips[index];
                          final CityModel? city = _cityFor(
                            cubit,
                            trip.cityId,
                          );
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
    required this.daysCount,
    required this.stopsCount,
    required this.totalText,
    required this.onTap,
  });

  final CityModel? city;
  final String cityId;
  final int daysCount;
  final int stopsCount;
  final String totalText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(24).r,
      onTap: onTap,
      child: Card(
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24).r,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 160.h,
              width: double.infinity,
              child: city == null
                  ? Container(
                      color: TripColors.teal,
                      alignment: Alignment.center,
                      child: FaIcon(
                        FontAwesomeIcons.mapLocationDot,
                        size: 40.sp,
                        color: TripColors.warmWhite,
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: city!.image,
                      fit: BoxFit.cover,
                      progressIndicatorBuilder:
                          (context, url, downloadProgress) => Center(
                            child: AdaptiveIndicator(os: getOs()),
                          ),
                      errorWidget: (context, url, error) => Container(
                        color: TripColors.teal,
                        alignment: Alignment.center,
                        child: FaIcon(
                          FontAwesomeIcons.mapLocationDot,
                          size: 40.sp,
                          color: TripColors.warmWhite,
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16).r,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          city?.name ?? cityId,
                          style: GoogleFonts.fraunces(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      FaIcon(
                        FontAwesomeIcons.chevronRight,
                        size: 16.sp,
                        color: TripColors.sunset,
                      ),
                    ],
                  ),
                  if (city != null)
                    Text(
                      city!.country,
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        color: Theme.of(
                          context,
                        ).textTheme.bodySmall?.color?.withValues(alpha: 0.65),
                      ),
                    ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      FaIcon(
                        FontAwesomeIcons.calendarDays,
                        size: 15.sp,
                        color: TripColors.sunset,
                      ),
                      Space(height: 0.h, width: 6.w),
                      Text(
                        '$daysCount day${daysCount == 1 ? '' : 's'}',
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Space(height: 0.h, width: 16.w),
                      FaIcon(
                        FontAwesomeIcons.locationDot,
                        size: 15.sp,
                        color: TripColors.sunset,
                      ),
                      Space(height: 0.h, width: 6.w),
                      Text(
                        '$stopsCount stop${stopsCount == 1 ? '' : 's'}',
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        totalText,
                        style: GoogleFonts.fraunces(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: TripColors.sunset,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
          Container(
            width: double.infinity,
            height: 220.h,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24).r,
              image: const DecorationImage(
                image: AssetImage(AssetPath.emptyImage),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            'No trips yet',
            textAlign: TextAlign.center,
            style: GoogleFonts.fraunces(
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
              backgroundColor: TripColors.sunset,
              foregroundColor: TripColors.warmWhite,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 14,
              ).r,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16).r,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
