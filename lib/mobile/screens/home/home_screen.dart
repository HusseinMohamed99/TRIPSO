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
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/widget/location_map_card.dart';
import 'package:tripso/shared/widget/route_spine.dart';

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
        final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
        final user = tripso.userModel;
        // Quick tools (preview steps 5/14): one horizontally scrollable
        // row of identity tiles — never wraps, every target >= 48.
        final tools =
            <({TripsoIconName icon, String label, VoidCallback onTap})>[
              (
                icon: TripsoIconName.compass,
                label: context.tr('surprise_me'),
                onTap: _surpriseMe,
              ),
              (
                icon: TripsoIconName.route,
                label: context.tr('start_my_trip'),
                onTap: () =>
                    navigateTo(context, routeName: TripModeScreen.routeName),
              ),
              (
                icon: TripsoIconName.near,
                label: context.tr('near_me'),
                onTap: () =>
                    navigateTo(context, routeName: NearMeScreen.routeName),
              ),
              (
                icon: TripsoIconName.cal,
                label: context.tr('weekend'),
                onTap: () =>
                    navigateTo(context, routeName: WeekendScreen.routeName),
              ),
              (
                icon: TripsoIconName.map,
                label: context.tr('city_map'),
                onTap: () =>
                    navigateTo(context, routeName: CityMapScreen.routeName),
              ),
              (
                icon: TripsoIconName.suitcase,
                label: context.tr('trip_tools'),
                onTap: () =>
                    navigateTo(context, routeName: TripToolsScreen.routeName),
              ),
              (
                icon: TripsoIconName.lens,
                label: context.tr('landmark_lens'),
                onTap: () => navigateTo(
                  context,
                  routeName: LandmarkLensScreen.routeName,
                ),
              ),
              (
                icon: TripsoIconName.passport,
                label: context.tr('living_passport'),
                onTap: () =>
                    navigateTo(context, routeName: PassportScreen.routeName),
              ),
              (
                icon: TripsoIconName.download,
                label: context.tr('offline_packs'),
                onTap: () => navigateTo(
                  context,
                  routeName: OfflinePacksScreen.routeName,
                ),
              ),
              (
                icon: TripsoIconName.journal,
                label: context.tr('travel_journal'),
                onTap: () =>
                    navigateTo(context, routeName: JournalScreen.routeName),
              ),
              (
                icon: TripsoIconName.station,
                label: context.tr('story_trails'),
                onTap: () =>
                    navigateTo(context, routeName: StoryTrailsScreen.routeName),
              ),
              (
                icon: TripsoIconName.landmark,
                label: context.tr('guided_tour'),
                onTap: () =>
                    navigateTo(context, routeName: GuidedTourScreen.routeName),
              ),
              (
                icon: TripsoIconName.route,
                label: context.tr('plan_ideas'),
                onTap: () =>
                    navigateTo(context, routeName: PlanIdeasScreen.routeName),
              ),
            ];
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 32.h),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header (preview steps 5/14).
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ar
                                    ? 'مسارك الجاي يبدأ منين؟'
                                    : 'Where does your next route start?',
                                style: GoogleFonts.outfit(
                                  fontSize: 26.sp,
                                  height: 1.2,
                                  fontWeight: FontWeight.w900,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                user == null
                                    ? (ar
                                          ? 'بتتصفح كضيف — خططك ومحفوظاتك على جهازك، والحساب للمزامنة.'
                                          : 'Browsing as a guest — plans and saved places stay on this device; an account syncs them.')
                                    : (ar
                                          ? 'أهلًا $firstName، اختار محطتك الجاية.'
                                          : 'Hi $firstName, pick your next station.'),
                                style: GoogleFonts.outfit(
                                  fontSize: 13.5.sp,
                                  height: 1.6,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                context.tripDate(DateTime.now()),
                                style: GoogleFonts.outfit(
                                  fontSize: 13.sp,
                                  height: 1.6,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (weather.weatherData != null &&
                                  weather.cityName?.isNotEmpty == true)
                                Text(
                                  context.tr('summary', {
                                    'city': context.cityLabel(
                                      weather.cityName ?? '',
                                    ),
                                    'temp': weather.weatherData!.temp
                                        .round()
                                        .toString(),
                                    'sky': context.weatherCondition(
                                      weather.weatherData!.weatherStateName
                                          .toLowerCase(),
                                    ),
                                  }),
                                  style: GoogleFonts.outfit(
                                    fontSize: 13.sp,
                                    height: 1.6,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Semantics(
                          button: true,
                          label: ar ? 'حسابي' : 'My account',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999.r),
                            onTap: () => tripso.changeIndex(4),
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.dividerColor,
                                  width: 1.5,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child:
                                  user?.image?.trim().startsWith('https://') ==
                                      true
                                  ? AtlasNetworkImage(
                                      imageUrl: user!.image!,
                                      fit: BoxFit.cover,
                                    )
                                  : const Center(
                                      child: TripsoIcon(
                                        TripsoIconName.user,
                                        size: 24,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (user == null) ...[
                      SizedBox(height: 12.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 15.w,
                          vertical: 13.h,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18.r),
                        ),
                        child: Row(
                          children: [
                            const TripsoIcon(TripsoIconName.user, size: 20),
                            SizedBox(width: 9.w),
                            Expanded(
                              child: Text(
                                ar
                                    ? 'وضع الضيف: خططك ومحفوظاتك بتتحفظ على جهازك، والحساب للمزامنة.'
                                    : 'Guest mode: plans and saved places stay on this device; an account syncs them.',
                                style: GoogleFonts.outfit(
                                  fontSize: 13.5.sp,
                                  height: 1.6,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const OccasionBanner(),
                    SizedBox(height: 14.h),
                    AppSearchBar(
                      hintText: ar
                          ? 'دوّر على مدينة أو مكان…'
                          : context.tr('search_hint'),
                      onTap: () => navigateTo(
                        context,
                        routeName: SearchScreen.routeName,
                      ),
                    ),
                    // Location-first map card (preview steps 5/12/14).
                    const LocationMapCard(),
                    SizedBox(height: 24.h),
                    SectionHeader(title: context.tr('day_destination')),
                    SizedBox(height: 12.h),
                    // Photo hero: real catalogue city photo (rights gate
                    // already applied to city.image), identity fallback.
                    DestinationCard(
                      city: heroCity,
                      isHero: true,
                      temperature: heroTemperature,
                    ),
                    SizedBox(height: 24.h),
                    SectionHeader(title: ar ? 'أدوات سريعة' : 'Quick tools'),
                    SizedBox(height: 12.h),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final tool in tools) ...[
                            _QuickTool(
                              icon: tool.icon,
                              label: tool.label,
                              onTap: tool.onTap,
                            ),
                            SizedBox(width: 10.w),
                          ],
                        ],
                      ),
                    ),
                    SizedBox(height: 24.h),
                    SectionHeader(
                      title: ar ? 'محطات على مسارك' : 'Stations on your route',
                      subtitle: context.tripCount(
                        'waiting',
                        tripso.city.length,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    // Cities as stations hanging off the route spine.
                    RouteSpine(
                      key: const ValueKey('destination-spine'),
                      children: [
                        for (var i = 0; i < tripso.city.length; i++)
                          StationCard(
                            title: ArabicContent.cityName(
                              tripso.city[i],
                              ar ? 'ar' : 'en',
                            ),
                            subtitle: context.countryLabel(
                              tripso.city[i].country,
                            ),
                            imageUrl: tripso.city[i].image,
                            tag: i == 0
                                ? (ar ? 'ابدأ من هنا' : 'Start here')
                                : null,
                            onTap: () => openCityDetails(
                              context,
                              tripso.city[i],
                              placeModel: tripso.placeModel,
                              bestPLanModel: tripso.bestPLanModel,
                            ),
                          ),
                      ],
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
                      // Places as stations on the same route spine.
                      RouteSpine(
                        currentIndex: -1,
                        children: [
                          for (final place in trending)
                            StationCard(
                              title: ArabicContent.placeName(
                                place,
                                ar ? 'ar' : 'en',
                              ),
                              subtitle: [
                                if (tripso.cityModel?.name.isNotEmpty == true)
                                  context.cityLabel(tripso.cityModel!.name),
                                if (place.rate.trim().isNotEmpty)
                                  '★ ${place.rate.trim()}',
                              ].join(' · '),
                              imageUrl: place.image,
                              onTap: () => openPlaceDetails(
                                context,
                                place,
                                cityName: tripso.cityModel?.name,
                              ),
                            ),
                        ],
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
                  ],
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

/// One quick-tool tile (preview steps 5/14): duotone identity icon on
/// a pale tile, label under it, whole tile a >=48 target.
class _QuickTool extends StatelessWidget {
  const _QuickTool({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final TripsoIconName icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(18.r),
        onTap: onTap,
        child: SizedBox(
          width: 82.w,
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: theme.dividerColor, width: 1.5),
                ),
                child: Center(child: TripsoIcon(icon, size: 30)),
              ),
              SizedBox(height: 8.h),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 12.5.sp,
                  height: 1.4,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
