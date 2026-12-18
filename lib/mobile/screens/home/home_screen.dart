import 'dart:math';

import 'package:tripso/shared/widget/tripso_icon.dart';

import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/mobile/screens/guided_tour/guided_tour_screen.dart';
import 'package:tripso/mobile/screens/landmark_lens/landmark_lens_screen.dart';
import 'package:tripso/mobile/screens/passport/passport_screen.dart';
import 'package:tripso/mobile/screens/plan_ideas/plan_ideas_screen.dart';
import 'package:tripso/mobile/screens/trip_mode/trip_mode_screen.dart';
import 'package:tripso/mobile/screens/near_me/near_me_screen.dart';
import 'package:tripso/mobile/screens/weekend/weekend_screen.dart';
import 'package:tripso/mobile/screens/city_map/city_map_screen.dart';
import 'package:tripso/mobile/screens/offline_packs/offline_packs_screen.dart';
import 'package:tripso/mobile/screens/trip_tools/trip_tools_screen.dart';
import 'package:tripso/mobile/screens/journal/journal_screen.dart';
import 'package:tripso/mobile/screens/story_trails/story_trails_screen.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/widget/app_search_bar.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/section_header.dart';
import 'package:tripso/shared/widget/occasion_banner.dart';
import 'package:tripso/shared/widget/location_map_card.dart';

/// Existing entry route; all entries now open the same four-tab shell.
class CitiesScreen extends ConsumerStatefulWidget {
  static const String routeName = 'CitiesScreen';
  const CitiesScreen({super.key});

  @override
  ConsumerState<CitiesScreen> createState() => _CitiesScreenState();
}

class _CitiesScreenState extends ConsumerState<CitiesScreen> {
  @override
  void initState() {
    super.initState();
    // Entering the Home route selects Explore, including from Wishlist's CTA.
    // This is shell selection only; loading remains owned by the notifier.
    ref.read(tripsoProvider.notifier).currentIndex = 0;
  }

  @override
  Widget build(BuildContext context) => const HomeLayout();
}

/// The single Home feed, used by tab zero without recursively creating a shell.
class HomeFeed extends ConsumerStatefulWidget {
  const HomeFeed({super.key});
  @override
  ConsumerState<HomeFeed> createState() => _HomeFeedState();
}

class _HomeFeedState extends ConsumerState<HomeFeed> {
  int _selectedCategoryIndex = 0;

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return context.tr('morning');
    if (hour < 17) return context.tr('afternoon');
    return context.tr('evening');
  }

  /// Deterministic "destination of the day": the day of the year picks
  /// the city, so every user sees the same city on the same day.
  CityModel _destinationOfTheDay(List<CityModel> cities) {
    final DateTime now = DateTime.now();
    final int dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    return cities[dayOfYear % cities.length];
  }

  /// Trending places for the currently loaded city: the popular list when
  /// it has been loaded, otherwise the popular places of the current
  /// city's place list. Empty until a city is opened (place lists only
  /// load per city — see the empty state below).
  List<PlaceModel> _trendingPlaces(TripsoNotifier tripso) {
    final List<PlaceModel> source = tripso.popularPlace.isNotEmpty
        ? tripso.popularPlace
        : tripso.place.where((place) => place.isPopular).toList();
    final String? category = _selectedCategoryIndex == 0
        ? null
        : kTripCategories[_selectedCategoryIndex];
    return source
        .where((place) => placeMatchesCategory(place, category))
        .toList();
  }

  /// Estimated ticket budget for a curated plan, from the ticket prices
  /// of its stops — but only when those stops are among the currently
  /// loaded places. BestPLanModel carries no prices of its own, and a
  /// plan's city is usually NOT the currently loaded city, so this often
  /// has nothing to match against. Returns null when no stop could be
  /// priced (the card then says ticket prices vary instead of guessing).
  double? _estimatedPlanBudget(
    BestPLanModel plan,
    List<PlaceModel> loadedPlaces,
  ) {
    final List<String>? days = plan.days;
    if (days == null || days.isEmpty) return null;
    double total = 0;
    bool matched = false;
    for (final String day in days) {
      // Each day entry is a comma-separated list of place ids
      // (see TopPlansScreen: `place.split(", ")`).
      for (final String rawId in day.split(',')) {
        final String pId = rawId.trim();
        if (pId.isEmpty) continue;
        for (final PlaceModel place in loadedPlaces) {
          if (place.pId == pId) {
            total += TripBudget.parseTicketPrice(place.tickets);
            matched = true;
          }
        }
      }
    }
    return matched ? total : null;
  }

  void _surpriseMe() {
    final tripso = ref.read(tripsoProvider.notifier);
    if (tripso.city.isEmpty) return;
    final city = tripso.city[Random().nextInt(tripso.city.length)];
    openCityDetails(
      context,
      city,
      placeModel: tripso.placeModel,
      bestPLanModel: tripso.bestPLanModel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tripso = ref.read(tripsoProvider.notifier);
    final weather = ref.watch(weatherProvider);
    final theme = Theme.of(context);
    return Consumer(
      builder: (context, ref, child) {
        final state = ref.watch(tripsoProvider);
        if (tripso.city.isEmpty) {
          if (state is GetCityDataLoadingState) {
            return const Padding(
              padding: EdgeInsets.all(20),
              child: AtlasSkeletonList(rows: 6),
            );
          }
          return Center(
            child: Padding(
              padding: EdgeInsets.all(24.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state is GetCityDataErrorState
                        ? context.tr('load_destinations_error')
                        : context.tr('no_destinations'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextButton(
                    onPressed: () => tripso.getCityData(forceRefresh: true),
                    child: Text(context.tr('shared_retry')),
                  ),
                ],
              ),
            ),
          );
        }
        final heroCity = _destinationOfTheDay(tripso.city);
        final heroTemperature = weather.cityName == heroCity.name
            ? weather.weatherData?.temp
            : null;
        final trending = _trendingPlaces(tripso);
        final firstName = tripso.userModel?.firstName.trim().isNotEmpty == true
            ? tripso.userModel!.firstName.trim()
            : context.tr('guest_name');
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            context.tr('greeting', {
                              'hello': _greeting(),
                              'name': firstName,
                            }),
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 28.sp,
                              height: 1.12,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      context.tripDate(DateTime.now()),
                      style: GoogleFonts.outfit(
                        fontSize: 14.sp,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (weather.weatherData != null &&
                        weather.cityName?.isNotEmpty == true) ...[
                      SizedBox(height: 4.h),
                      Text(
                        context.tr('summary', {
                          'city': context.cityLabel(weather.cityName ?? ''),
                          'temp': weather.weatherData!.temp.round().toString(),
                          'sky': context.weatherCondition(
                            weather.weatherData!.weatherStateName.toLowerCase(),
                          ),
                        }),
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const OccasionBanner(),
                    const LocationMapCard(),
                    SizedBox(height: 14.h),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _surpriseMe,
                            icon: TripsoIcon(
                              TripsoIconName.compass,
                              size: 16.sp,
                            ),
                            label: Text(context.tr('surprise_me')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              textStyle: GoogleFonts.outfit(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          FilledButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: TripModeScreen.routeName,
                            ),
                            icon: Icon(Icons.flag_outlined, size: 16.sp),
                            label: Text(context.tr('start_my_trip')),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: NearMeScreen.routeName,
                            ),
                            icon: Icon(Icons.near_me_outlined, size: 16.sp),
                            label: Text(context.tr('near_me')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: WeekendScreen.routeName,
                            ),
                            icon: Icon(Icons.weekend_outlined, size: 16.sp),
                            label: Text(context.tr('weekend')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: CityMapScreen.routeName,
                            ),
                            icon: Icon(Icons.map_outlined, size: 16.sp),
                            label: Text(context.tr('city_map')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: OfflinePacksScreen.routeName,
                            ),
                            icon: Icon(
                              Icons.download_for_offline_outlined,
                              size: 16.sp,
                            ),
                            label: Text(context.tr('offline_packs')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: TripToolsScreen.routeName,
                            ),
                            icon: Icon(Icons.luggage_outlined, size: 16.sp),
                            label: Text(context.tr('trip_tools')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: JournalScreen.routeName,
                            ),
                            icon: Icon(
                              Icons.auto_stories_outlined,
                              size: 16.sp,
                            ),
                            label: Text(context.tr('travel_journal')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: StoryTrailsScreen.routeName,
                            ),
                            icon: Icon(Icons.route_outlined, size: 16.sp),
                            label: Text(context.tr('story_trails')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: GuidedTourScreen.routeName,
                            ),
                            icon: Icon(Icons.explore_outlined, size: 16.sp),
                            label: Text(context.tr('guided_tour')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: LandmarkLensScreen.routeName,
                            ),
                            icon: Icon(
                              Icons.photo_camera_outlined,
                              size: 16.sp,
                            ),
                            label: Text(context.tr('landmark_lens')),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: PlanIdeasScreen.routeName,
                            ),
                            icon: Icon(Icons.route_outlined, size: 16.sp),
                            label: Text(context.tr('plan_ideas')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          OutlinedButton.icon(
                            onPressed: () => navigateTo(
                              context,
                              routeName: PassportScreen.routeName,
                            ),
                            icon: Icon(Icons.badge_outlined, size: 16.sp),
                            label: Text(context.tr('living_passport')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.colorScheme.primary,
                              side: BorderSide(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    AppSearchBar(
                      hintText: context.tr('search_hint'),
                      onTap: () => navigateTo(
                        context,
                        routeName: SearchScreen.routeName,
                      ),
                    ),
                    SizedBox(height: 24.h),
                    SectionHeader(title: context.tr('day_destination')),
                    SizedBox(height: 12.h),
                    DestinationCard(
                      city: heroCity,
                      isHero: true,
                      temperature: heroTemperature,
                    ),
                    SizedBox(height: 24.h),
                    SectionHeader(title: context.tr('trending')),
                    SizedBox(height: 12.h),
                    FilterChipRow(
                      labels: [
                        for (final category in kTripCategories)
                          context.tr('filter_$category'),
                      ],
                      selectedIndex: _selectedCategoryIndex,
                      onSelected: (index) =>
                          setState(() => _selectedCategoryIndex = index),
                    ),
                    SizedBox(height: 14.h),
                    if (trending.isEmpty)
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        child: Text(
                          tripso.cityModel == null
                              ? context.tr('open_destination')
                              : context.tr('no_trending'),
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 206.h,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: trending.length,
                          separatorBuilder: (_, index) => SizedBox(width: 12.w),
                          itemBuilder: (context, index) => SizedBox(
                            width: (index == 0 ? 196 : 168).w,
                            child: _TrendingPlaceCard(
                              place: trending[index],
                              cityName: tripso.cityModel?.name,
                            ),
                          ),
                        ),
                      ),
                    if (tripso.bestPlan.isNotEmpty) ...[
                      SizedBox(height: 24.h),
                      SectionHeader(
                        title: context.tr('curated'),
                        actionLabel: context.tr('see_all'),
                        onActionTap: () =>
                            _openPlan(context, tripso.bestPlan.first),
                      ),
                      SizedBox(height: 12.h),
                      for (final plan in tripso.bestPlan) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(6.r),
                          onTap: () => _openPlan(context, plan),
                          child: TicketCard(
                            route: MonoData('${plan.city} / ${plan.country}'),
                            title: Text(plan.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  plan.days == null || plan.days!.isEmpty
                                      ? context.tr('flexible')
                                      : context.tripCount(
                                          'days',
                                          plan.days!.length,
                                        ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  _budgetLabel(plan, tripso.place),
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  context.tr('view_plan'),
                                  style: TextStyle(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 12.h),
                      ],
                    ],
                    SizedBox(height: 24.h),
                    SectionHeader(
                      title: context.tr('destinations'),
                      subtitle: context.tripCount(
                        'waiting',
                        tripso.city.length,
                      ),
                    ),
                    SizedBox(height: 12.h),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
              sliver: SliverGrid(
                key: const ValueKey('destination-grid'),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  mainAxisExtent: 190.h,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      DestinationCard(city: tripso.city[index], height: 190.h),
                  childCount: tripso.city.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openPlan(BuildContext context, BestPLanModel plan) {
    final tripso = ref.read(tripsoProvider.notifier);
    CityModel? planCity;
    for (final city in tripso.city) {
      if (city.name == plan.city) {
        planCity = city;
        break;
      }
    }
    navigateTo(
      context,
      routeName: TopPlansScreen.routeName,
      arguments: ScreenArgs(
        cityModel:
            planCity ?? tripso.cityModel ?? fallbackCityModel(name: plan.city),
        placeModel: tripso.placeModel ?? fallbackPlaceModel(),
        bestPLanModel: plan,
      ),
    );
  }

  String _budgetLabel(BestPLanModel plan, List<PlaceModel> places) {
    final estimate = _estimatedPlanBudget(plan, places);
    if (estimate == null) return context.tr('variable_prices');
    final ids = (plan.days ?? const <String>[])
        .expand((day) => day.split(','))
        .map((id) => id.trim())
        .toSet();
    final stops = places.where((place) => ids.contains(place.pId)).toList();
    if (estimate == 0) {
      return stops.isNotEmpty &&
              stops.every(
                (place) => place.tickets.toLowerCase().contains('free'),
              )
          ? context.tr('free_tickets')
          : context.tr('variable_prices');
    }
    final units = <String>{};
    for (final stop in stops) {
      if (TripBudget.parseTicketPrice(stop.tickets) <= 0) continue;
      final match = RegExp(r'([A-Z]{1,3}\$|[A-Z]{3}|[€£$¥₹₺฿])')
          .firstMatch(stop.tickets);
      units.add(match?.group(0) ?? '');
    }
    final amount = NumberFormat('#,##0.##').format(estimate);
    // Preserve the existing estimate; never invent dollars or convert currencies.
    return units.length == 1 && units.single.isNotEmpty
        ? context.tr('estimate', {'amount': '${units.single} $amount'})
        : context.tr('estimate_units', {'amount': amount});
  }
}

class _TrendingPlaceCard extends StatelessWidget {
  const _TrendingPlaceCard({required this.place, this.cityName});
  final PlaceModel place;
  final String? cityName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => openPlaceDetails(context, place, cityName: cityName),
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: theme.cardColor,
          border: Border.all(color: theme.dividerColor, width: 1),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 84.h,
              child: AtlasNetworkImage(
                imageUrl: place.image,
                fit: BoxFit.cover,
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 17.sp,
                        height: 1.12,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (cityName?.isNotEmpty == true) ...[
                      SizedBox(height: 4.h),
                      Text(
                        cityName!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (place.rate.trim().isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.star,
                            size: 14.sp,
                            color: theme.colorScheme.tertiary,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            place.rate.trim(),
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
