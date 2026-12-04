import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:provider/provider.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/adaptive/dialog.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/components/log_out.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/app_search_bar.dart';
import 'package:tripso/shared/widget/destination_card.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/section_header.dart';

/// TRIPSO v3 Home — the entry feed after the splash (kept class + route
/// name from the old CitiesScreen).
///
/// Greeting + avatar → big search bar → "Destination of the day" hero →
/// category pills (filter the trending row) → "Trending places" →
/// "Curated plans".
class CitiesScreen extends StatefulWidget {
  static const String routeName = 'CitiesScreen';

  const CitiesScreen({super.key});

  @override
  State<CitiesScreen> createState() => _CitiesScreenState();
}

class _CitiesScreenState extends State<CitiesScreen> {
  late StreamSubscription subscription;
  bool isDeviceConnected = false;
  bool isAlertSet = false;

  /// Category pill selection: index into [kTripCategories] ('All' = 0).
  int _selectedCategoryIndex = 0;

  StreamSubscription<List<ConnectivityResult>> getConnectivity() {
    return subscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) async {
      isDeviceConnected =
          await InternetConnectionChecker.instance.hasConnection;

      if (!isDeviceConnected && !isAlertSet) {
        checkInternet();
        setState(() => isAlertSet = true);
      }
    });
  }

  @override
  void initState() {
    getConnectivity();
    super.initState();
  }

  @override
  void dispose() {
    subscription.cancel();
    super.dispose();
  }

  void checkInternet() {
    MyDialog.showMessage(
      context,
      'Please check your internet connectivity',
      posActionTitle: 'OK',
      posAction: () async {
        Navigator.pop(context, 'Cancel');
        setState(() => isAlertSet = false);

        isDeviceConnected =
            await InternetConnectionChecker.instance.hasConnection;

        if (!isDeviceConnected && !isAlertSet) {
          checkInternet();
          setState(() => isAlertSet = true);
        }
      },
    );
  }

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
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
  List<PlaceModel> _trendingPlaces(TripsoCubit cubit) {
    final List<PlaceModel> source = cubit.popularPlace.isNotEmpty
        ? cubit.popularPlace
        : cubit.place.where((place) => place.isPopular).toList();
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

  @override
  Widget build(BuildContext context) {
    final cubit = TripsoCubit.get(context);
    final weatherProvider = Provider.of<WeatherProvider>(context);
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        if (cubit.city.isEmpty) {
          return Scaffold(
            appBar: thirdAppBar(),
            body: Center(
              child: state is GetCityDataLoadingState
                  ? AdaptiveIndicator(os: getOs())
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            state is GetCityDataErrorState
                                ? 'Unable to load destinations. Please check your connection and try again.'
                                : 'No destinations available yet.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: cubit.getCityData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
            ),
          );
        }

        final CityModel heroCity = _destinationOfTheDay(cubit.city);
        // The weather provider holds the weather for the LAST city the
        // user opened — only show its temperature on the hero when it is
        // actually this city's weather; otherwise hide the temp.
        final double? heroTemp =
            weatherProvider.weatherData != null &&
                weatherProvider.cityName == heroCity.name
            ? weatherProvider.weatherData!.temp
            : null;
        final List<PlaceModel> trending = _trendingPlaces(cubit);
        final String firstName =
            cubit.userModel?.firstName.trim().isNotEmpty == true
            ? cubit.userModel!.firstName.trim()
            : 'traveller';
        final String? avatarUrl = cubit.userModel?.image;

        return Scaffold(
          appBar: thirdAppBar(),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24.r,
                        backgroundColor: TripColors.sunset.withAlpha(30),
                        child: avatarUrl != null && avatarUrl.isNotEmpty
                            ? ClipOval(
                                child: CachedNetworkImage(
                                  imageUrl: avatarUrl,
                                  width: 48.w,
                                  height: 48.h,
                                  fit: BoxFit.cover,
                                  progressIndicatorBuilder:
                                      (context, url, downloadProgress) =>
                                          Center(
                                            child: AdaptiveIndicator(
                                              os: getOs(),
                                            ),
                                          ),
                                  errorWidget: (context, url, error) => Icon(
                                    Icons.person,
                                    color: TripColors.sunset,
                                    size: 24.sp,
                                  ),
                                ),
                              )
                            : Text(
                                firstName[0].toUpperCase(),
                                style: GoogleFonts.fraunces(
                                  fontSize: 20.sp,
                                  fontWeight: FontWeight.bold,
                                  color: TripColors.sunset,
                                ),
                              ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_greeting()},',
                              style: GoogleFonts.outfit(
                                fontSize: 13.sp,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withAlpha(160),
                              ),
                            ),
                            Text(
                              firstName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.fraunces(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Log out',
                        onPressed: () => logOut(context),
                        icon: Icon(
                          Icons.logout_rounded,
                          color: TripColors.sunset,
                          size: 22.sp,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  AppSearchBar(
                    onTap: () =>
                        navigateTo(context, routeName: SearchScreen.routeName),
                  ),
                  SizedBox(height: 24.h),
                  SectionHeader(
                    title: 'Destination of the day',
                    subtitle: 'A new place to dream about, every day',
                  ),
                  SizedBox(height: 12.h),
                  DestinationCard(
                    city: heroCity,
                    isHero: true,
                    temperature: heroTemp,
                    onTap: () => openCityDetails(
                      context,
                      heroCity,
                      placeModel: cubit.placeModel,
                      bestPLanModel: cubit.bestPLanModel,
                    ),
                  ),
                  SizedBox(height: 24.h),
                  SectionHeader(title: 'Trending places'),
                  SizedBox(height: 12.h),
                  FilterChipRow(
                    labels: kTripCategories,
                    selectedIndex: _selectedCategoryIndex,
                    onSelected: (index) {
                      setState(() => _selectedCategoryIndex = index);
                    },
                  ),
                  SizedBox(height: 16.h),
                  if (trending.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(24.r),
                      ),
                      child: Text(
                        cubit.cityModel == null
                            ? 'Open a destination to see its trending places.'
                            : 'No trending places match this filter right now.',
                        style: GoogleFonts.outfit(
                          fontSize: 14.sp,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withAlpha(160),
                        ),
                      ),
                    )
                  else
                    SizedBox(
                      height: 236.h,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: trending.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(width: 16.w),
                        itemBuilder: (context, index) => PlaceCard(
                          place: trending[index],
                          cityName: cubit.cityModel?.name,
                        ),
                      ),
                    ),
                  SizedBox(height: 24.h),
                  if (cubit.bestPlan.isNotEmpty) ...[
                    SectionHeader(
                      title: 'Curated plans',
                      subtitle: 'Ready-made itineraries from the locals',
                      actionLabel: 'See all',
                      onActionTap: () {
                        final BestPLanModel first = cubit.bestPlan.first;
                        navigateTo(
                          context,
                          routeName: TopPlansScreen.routeName,
                          arguments: ScreenArgs(
                            cityModel:
                                cubit.cityModel ??
                                fallbackCityModel(name: first.city),
                            placeModel:
                                cubit.placeModel ?? fallbackPlaceModel(),
                            bestPLanModel: first,
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 12.h),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: cubit.bestPlan.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(height: 16.h),
                      itemBuilder: (context, index) => _CuratedPlanCard(
                        plan: cubit.bestPlan[index],
                        estimatedBudget: _estimatedPlanBudget(
                          cubit.bestPlan[index],
                          cubit.place,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 24.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CuratedPlanCard extends StatelessWidget {
  const _CuratedPlanCard({required this.plan, required this.estimatedBudget});

  final BestPLanModel plan;
  final double? estimatedBudget;

  @override
  Widget build(BuildContext context) {
    final cubit = TripsoCubit.get(context);
    final int daysCount = plan.days?.length ?? 0;
    CityModel? planCity;
    for (final CityModel city in cubit.city) {
      if (city.name == plan.city) {
        planCity = city;
        break;
      }
    }
    return InkWell(
      borderRadius: BorderRadius.circular(24.r),
      onTap: () {
        navigateTo(
          context,
          routeName: TopPlansScreen.routeName,
          arguments: ScreenArgs(
            cityModel:
                planCity ??
                cubit.cityModel ??
                fallbackCityModel(name: plan.city),
            placeModel: cubit.placeModel ?? fallbackPlaceModel(),
            bestPLanModel: plan,
          ),
        );
      },
      child: Card(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        elevation: 2,
        margin: EdgeInsets.zero,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          children: [
            if (planCity != null)
              SizedBox(
                width: 96.w,
                height: 96.h,
                child: CachedNetworkImage(
                  imageUrl: planCity.image,
                  fit: BoxFit.cover,
                  progressIndicatorBuilder: (context, url, downloadProgress) =>
                      Center(child: AdaptiveIndicator(os: getOs())),
                  errorWidget: (context, url, error) => Icon(
                    Icons.map_outlined,
                    color: TripColors.sunset,
                    size: 28.sp,
                  ),
                ),
              )
            else
              Container(
                width: 96.w,
                height: 96.h,
                color: TripColors.teal,
                alignment: Alignment.center,
                child: Icon(
                  Icons.map_outlined,
                  color: TripColors.warmWhite,
                  size: 28.sp,
                ),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '${plan.city} · ${daysCount == 0 ? 'Flexible' : '$daysCount-day'} plan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withAlpha(160),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      estimatedBudget == null
                          ? 'Ticket prices vary by stop'
                          : estimatedBudget! > 0
                          ? '≈ \$${estimatedBudget!.toStringAsFixed(0)} in tickets'
                          : 'Free tickets',
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: TripColors.sunset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(right: 12.w),
              child: Icon(
                Icons.arrow_forward_ios,
                size: 14.sp,
                color: TripColors.sunset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
