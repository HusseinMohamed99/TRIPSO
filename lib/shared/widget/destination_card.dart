import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/layer.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:google_fonts/google_fonts.dart';

/// Minimal stand-ins used only because [ScreenArgs] requires non-null
/// [PlaceModel]/[BestPLanModel]. The app's real data comes from the cubit;
/// these are never shown as content — they just keep navigation from
/// crashing when a screen is opened before the cubit has loaded a place
/// or a best plan for the city.
PlaceModel fallbackPlaceModel({String name = '', String image = ''}) =>
    PlaceModel(
      name: name,
      history: '',
      timeOfDay: const <String>[],
      image: image,
      location: '',
      tickets: '',
      pId: '',
      isPopular: false,
      address: '',
      rate: '',
    );

BestPLanModel fallbackBestPlanModel({String city = '', String country = ''}) =>
    BestPLanModel(city: city, country: country, name: '', pId: '', days: null);

CityModel fallbackCityModel({String name = '', String image = ''}) => CityModel(
  name: name,
  cId: '',
  image: image,
  history: '',
  country: '',
  isPopular: false,
);

/// The exact city-tap sequence from the old `grid_city_items.dart`:
/// load the city's data into the cubit, navigate to [CityDetailsScreen], then
/// fetch the weather in the background and push it into [WeatherProvider].
/// Used by [DestinationCard], the Home hero and the Explore "Surprise me"
/// button so every city entry behaves identically.
Future<void> openCityDetails(
  BuildContext context,
  CityModel city, {
  PlaceModel? placeModel,
  BestPLanModel? bestPLanModel,
}) async {
  final cubit = TripsoCubit.get(context);

  // Synchronous cubit calls first, before any await.
  cubit.getUserData();
  cubit.getDataPlaces(city.cId);
  cubit.getPopularPlace(city.cId);
  cubit.getDataForCity(city.cId);
  cubit.getAllBestPlan(city.cId);

  navigateTo(
    context,
    routeName: CityDetailsScreen.routeName,
    arguments: ScreenArgs(
      cityModel: city,
      placeModel: placeModel ?? cubit.placeModel ?? fallbackPlaceModel(),
      bestPLanModel:
          bestPLanModel ?? cubit.bestPLanModel ?? fallbackBestPlanModel(),
    ),
  );

  debugPrint('City ID = ${city.cId}');

  // Weather loads in the background, after navigation.
  final weatherProvider = Provider.of<WeatherProvider>(context, listen: false);
  weatherProvider.beginLoading(city.name);
  try {
    final weather = await WeatherService().getWeather(cityName: city.name);
    if (!context.mounted || weatherProvider.cityName != city.name) return;
    weatherProvider.weatherData = weather;
  } on WeatherException catch (error) {
    weatherProvider.finishWithoutWeather(city.name);
    debugPrint('City weather unavailable: $error');
  }
}

/// TRIPSO v3 city card ("Wander" design tokens): full-bleed photo, gradient,
/// city name + country, optional temperature chip, optional places count.
///
/// Places count: the cubit only ever holds places for the CURRENTLY loaded
/// city (`cubit.place`), so no honest per-city count exists for a grid of
/// all cities. Pass [placesCount] only when it is a real count; when it is
/// null the card shows "Explore" instead of inventing a number.
class DestinationCard extends StatelessWidget {
  const DestinationCard({
    super.key,
    required this.city,
    this.placesCount,
    this.temperature,
    this.height,
    this.isHero = false,
    this.onTap,
  });

  final CityModel city;
  final int? placesCount;
  final double? temperature;
  final double? height;
  final bool isHero;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cubit = TripsoCubit.get(context);
    final double cardHeight = height ?? (isHero ? 220.h : 190.h);
    return InkWell(
      borderRadius: BorderRadius.circular(24.r),
      onTap:
          onTap ??
          () => openCityDetails(
            context,
            city,
            placeModel: cubit.placeModel,
            bestPLanModel: cubit.bestPLanModel,
          ),
      child: Card(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        elevation: 3,
        margin: EdgeInsets.zero,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              height: cardHeight,
              width: double.infinity,
              child: CachedNetworkImage(
                imageUrl: city.image,
                fit: BoxFit.cover,
                progressIndicatorBuilder: (context, url, downloadProgress) =>
                    Center(child: AdaptiveIndicator(os: getOs())),
                errorWidget: (context, url, error) =>
                    FaIcon(FontAwesomeIcons.info, size: 30.sp),
              ),
            ),
            LayerImage(
              height: cardHeight,
              width: double.infinity,
              borderRadius: BorderRadius.circular(24.r),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 14.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(24.r),
                    bottomRight: Radius.circular(24.r),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      ThemeApp.blackPrimary.withAlpha(0),
                      ThemeApp.blackPrimary.withAlpha(180),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      city.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: isHero ? 26.sp : 20.sp,
                        fontWeight: FontWeight.bold,
                        color: TripColors.warmWhite,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Row(
                      children: [
                        FaIcon(
                          FontAwesomeIcons.locationDot,
                          color: TripColors.coral,
                          size: 12.sp,
                        ),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            placesCount != null
                                ? '${city.country} · $placesCount places'
                                : city.country,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 13.sp,
                              color: TripColors.warmWhite.withAlpha(230),
                            ),
                          ),
                        ),
                        if (placesCount == null)
                          Flexible(
                            child: Text(
                              'Explore →',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.outfit(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: TripColors.gold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (temperature != null)
              Positioned(
                top: 12.h,
                right: 12.w,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: ThemeApp.blackPrimary.withAlpha(140),
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.thermostat,
                        color: TripColors.gold,
                        size: 14.sp,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        '${temperature!.toInt()}°C',
                        style: GoogleFonts.outfit(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: TripColors.warmWhite,
                        ),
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
