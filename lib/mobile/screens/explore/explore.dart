import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/destination_card.dart';

/// TRIPSO v3 Explore — a grid of every destination plus a "Surprise me"
/// button (kept class + route name from the old ExploreScreen).
///
/// Note: this replaces the old city-detail ExploreScreen. The old version
/// read [ScreenArgs] from the route and showed one city's details; the
/// city-detail content now lives behind a city tap (HomeLayout tab 0).
///
/// Places count: the cubit only ever holds places for the CURRENTLY
/// loaded city (`cubit.place`), so no honest per-city count exists for a
/// grid of all cities. [DestinationCard] therefore shows the country +
/// "Explore" instead of an invented number.
class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});
  static const String routeName = 'ExploreScreen';

  void _surpriseMe(BuildContext context) {
    final List<CityModel> cities = TripsoCubit.get(context).city;
    if (cities.isEmpty) return;
    final CityModel city = cities[Random().nextInt(cities.length)];
    final cubit = TripsoCubit.get(context);
    openCityDetails(
      context,
      city,
      placeModel: cubit.placeModel,
      bestPLanModel: cubit.bestPLanModel,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = TripsoCubit.get(context);
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        if (cubit.city.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(20.w),
              child: Text(
                'No destinations yet — check your connection and try again.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withAlpha(160),
                ),
              ),
            ),
          );
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 8.h),
                Text(
                  'Explore',
                  style: GoogleFonts.fraunces(
                    fontSize: 30.sp,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '${cubit.city.length} destinations waiting for you',
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withAlpha(160),
                  ),
                ),
                SizedBox(height: 16.h),
                SizedBox(
                  width: double.infinity,
                  height: 52.h,
                  child: ElevatedButton.icon(
                    onPressed: () => _surpriseMe(context),
                    icon: FaIcon(
                      FontAwesomeIcons.dice,
                      size: 18.sp,
                      color: TripColors.warmWhite,
                    ),
                    label: Text(
                      'Surprise me',
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: TripColors.warmWhite,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TripColors.sunset,
                      foregroundColor: TripColors.warmWhite,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      elevation: 2,
                    ),
                  ),
                ),
                SizedBox(height: 24.h),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16.w,
                    mainAxisSpacing: 16.h,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: cubit.city.length,
                  itemBuilder: (context, index) => DestinationCard(
                    city: cubit.city[index],
                    height: 190.h,
                    onTap: () => openCityDetails(
                      context,
                      cubit.city[index],
                      placeModel: cubit.placeModel,
                      bestPLanModel: cubit.bestPLanModel,
                    ),
                  ),
                ),
                SizedBox(height: 24.h),
              ],
            ),
          ),
        );
      },
    );
  }
}
