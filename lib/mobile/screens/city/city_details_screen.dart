import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/mobile/screens/city_map/city_map_screen.dart';
import 'package:tripso/mobile/screens/offline_packs/offline_packs_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/widget/place_card.dart';
import 'package:tripso/shared/widget/section_header.dart';
import 'package:tripso/shared/widget/weather_strip.dart';
import 'package:tripso/shared/widget/best_time_card.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/widget/share_card.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

/// Selected-city content. Public places and weather do not require sign-in.
class CityDetailsScreen extends ConsumerWidget {
  const CityDetailsScreen({super.key, this.arguments});
  static const routeName = 'CityDetailsScreen';
  final ScreenArgs? arguments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(weatherProvider);
    final routeArguments =
        arguments ?? ModalRoute.of(context)?.settings.arguments;
    if (routeArguments is! ScreenArgs) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('no_destination_selected'))),
      );
    }
    final args = routeArguments;
    final city = args.cityModel;
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        final tripso = ref.watch(tripsoProvider.notifier);
        final sameWeatherCity = weather.cityName == city.name;
        final days = sameWeatherCity && weather.weatherData != null
            ? <WeatherModel>[weather.weatherData!]
            : <WeatherModel>[];
        final selectedPlaces = tripso.placesCityId == city.cId;
        final selectedPlans = tripso.bestPlansCityId == city.cId;

        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: context.tr('share_city'),
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => showTripsoShareCard(
                  context,
                  ShareCardData(
                    eyebrow: context.countryLabel(city.country),
                    title: ArabicContent.cityName(
                      city,
                      Localizations.localeOf(context).languageCode,
                    ),
                    subtitle: ArabicContent.displayHistory(
                      name: city.name,
                      history: city.history,
                      historyAr: city.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).text,
                    imageUrl: city.image,
                    deepLink: TripsoDeepLink.city(city.cId),
                    fileStem: 'tripso-city-${city.cId}',
                  ),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: AtlasNetworkImage(
                    imageUrl: city.image,
                    width: double.infinity,
                    height: 180.h,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  ArabicContent.cityName(
                    city,
                    Localizations.localeOf(context).languageCode,
                  ),
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 28.sp,
                    height: 1.12,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  context.countryLabel(city.country),
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (ArabicContent.displayHistory(
                  name: city.name,
                  history: city.history,
                  historyAr: city.historyAr,
                  languageCode: Localizations.localeOf(context).languageCode,
                ).text.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Text(
                    ArabicContent.displayHistory(
                      name: city.name,
                      history: city.history,
                      historyAr: city.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(fontSize: 14.sp, height: 1.5),
                  ),
                  if (ArabicContent.displayHistory(
                        name: city.name,
                        history: city.history,
                        historyAr: city.historyAr,
                        languageCode: Localizations.localeOf(context)
                            .languageCode,
                      ).attribution !=
                      null)
                    Text(
                      ArabicContent.displayHistory(
                        name: city.name,
                        history: city.history,
                        historyAr: city.historyAr,
                        languageCode: Localizations.localeOf(context)
                            .languageCode,
                      ).attribution!,
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        fontStyle: FontStyle.italic,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
                SizedBox(height: 20.h),
                OutlinedButton.icon(
                  onPressed: () => navigateTo(
                    context,
                    routeName: CityMapScreen.routeName,
                    arguments: city.name,
                  ),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(context.tr('city_map')),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                SizedBox(height: 16.h),
                OfflinePackCard(
                  city: city,
                  places: selectedPlaces ? tripso.place : const [],
                ),
                SizedBox(height: 24.h),
                SectionHeader(
                  title: context.tr('weather_title'),
                  subtitle: context.cityLabel(city.name),
                ),
                SizedBox(height: 12.h),
                if (sameWeatherCity && weather.isLoading)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator(),
                  )
                else
                  WeatherStrip(days: days),
                SizedBox(height: 12.h),
                BestTimeCard(cityName: city.name),
                SizedBox(height: 24.h),
                SectionHeader(title: context.tr('places_label')),
                SizedBox(height: 12.h),
                if (selectedPlaces && tripso.placesLoading)
                  const AtlasSkeletonList()
                else if (selectedPlaces && tripso.placesError != null)
                  _Retry(
                    message: context.tr('unable_load_places'),
                    onRetry: () => tripso.getDataPlaces(city.cId),
                  )
                else if (!selectedPlaces || tripso.place.isEmpty)
                  Text(context.tr('no_places_city_yet'))
                else
                  for (final place in tripso.place) ...[
                    PlaceCardRow(
                      place: place,
                      cityName: city.name,
                      onTap: () {
                        Navigator.pushNamed(
                          context,
                          SightDetailsScreen.routeName,
                          arguments: ScreenArgs(
                            cityModel: city,
                            placeModel: place,
                            bestPLanModel: args.bestPLanModel,
                          ),
                        );
                      },
                    ),
                    const RouteDivider(),
                  ],
                SizedBox(height: 12.h),
                SectionHeader(title: context.tr('best_plans')),
                SizedBox(height: 12.h),
                if (selectedPlans && tripso.bestPlansLoading)
                  const AtlasSkeletonList(rows: 2)
                else if (selectedPlans && tripso.bestPlansError != null)
                  _Retry(
                    message: context.tr('unable_load_plans'),
                    onRetry: () => tripso.getAllBestPlan(city.cId),
                  )
                else if (!selectedPlans || tripso.bestPlan.isEmpty)
                  Text(context.tr('no_best_plans_city_yet'))
                else
                  for (final plan in tripso.bestPlan)
                    Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(6.r),
                        onTap: () => Navigator.pushNamed(
                          context,
                          TopPlansScreen.routeName,
                          arguments: ScreenArgs(
                            cityModel: city,
                            placeModel: args.placeModel,
                            bestPLanModel: plan,
                          ),
                        ),
                        child: TicketCard(
                          route: MonoData(plan.pId),
                          title: Text(plan.name),
                          subtitle: Text(
                            context.tr('days_count', {
                              'n': '${plan.days?.length ?? 0}',
                            }),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(message),
      TextButton(onPressed: onRetry, child: Text(context.tr('retry'))),
    ],
  );
}
