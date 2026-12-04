import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/app_bar.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/extensions/color_extension.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';

class HomeLayout extends StatelessWidget {
  static const String routeName = 'home_layout';
  static Color isColor = ThemeApp.secondaryColor;

  const HomeLayout({super.key});

  @override
  Widget build(BuildContext context) {
    // Legacy city cards also use this route. Consume their selected city
    // instead of opening another copy of the global Explore tab.
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is ScreenArgs) {
      return CityDetailsScreen(arguments: arguments);
    }
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {},
      builder: (context, state) {
        var userModel = TripsoCubit.get(context).userModel;
        var tripsoCubit = TripsoCubit.get(context);
        if (kDebugMode) {
          debugPrint(
            'HomeLayout render: tab=${tripsoCubit.currentIndex}, cities=${tripsoCubit.city.length}, state=${state.runtimeType}',
          );
        }
        return Scaffold(
          appBar: thirdAppBar(),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  blurRadius: 20.r,
                  color: ThemeApp.blackPrimary.withOpacityPercent(10),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 8,
                ).r,
                child: GNav(
                  rippleColor: ThemeApp.primaryColor.withOpacityPercent(20),
                  hoverColor: ThemeApp.primaryColor.withOpacityPercent(10),
                  gap: 8.sp,
                  activeColor: ThemeApp.secondaryColor,
                  iconSize: 24.sp,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ).r,
                  duration: const Duration(milliseconds: 200),
                  tabBackgroundColor: ThemeApp.primaryColor,
                  tabBorderRadius: 999,
                  color: Theme.of(context).colorScheme.onSurface,
                  tabs: [
                    GButton(
                      icon: Icons.explore,
                      iconSize: 25.sp,
                      text: tripsoCubit.titles[tripsoCubit.currentIndex],
                      textStyle: TextStyle(
                        fontSize: 15.sp,
                        color: ThemeApp.secondaryColor,
                      ),
                    ),
                    GButton(
                      icon: Icons.map_outlined,
                      iconSize: 25.sp,
                      text: tripsoCubit.titles[tripsoCubit.currentIndex],
                      textStyle: TextStyle(
                        fontSize: 15.sp,
                        color: ThemeApp.secondaryColor,
                      ),
                    ),
                    GButton(
                      icon: Icons.favorite_border,
                      iconSize: 25.sp,
                      text: tripsoCubit.titles[tripsoCubit.currentIndex],
                      textStyle: TextStyle(
                        fontSize: 15.sp,
                        color: ThemeApp.secondaryColor,
                      ),
                    ),
                    GButton(
                      icon: Icons.person,
                      iconSize: 25.sp,
                      leading: _profileAvatar(context, userModel?.image),
                      text: tripsoCubit.titles[tripsoCubit.currentIndex],
                      textStyle: TextStyle(
                        fontSize: 15.sp,
                        color: ThemeApp.secondaryColor,
                      ),
                    ),
                  ],
                  selectedIndex: tripsoCubit.currentIndex,
                  onTabChange: (index) {
                    tripsoCubit.changeIndex(index);
                  },
                ),
              ),
            ),
          ),
          body: tripsoCubit.screens[tripsoCubit.currentIndex],
        );
      },
    );
  }

  /// Null-safe avatar for the Profile tab: the user's photo when one is
  /// set, otherwise a plain person icon (the old code force-unwrapped
  /// `userModel!.image!` and crashed when it was null).
  Widget _profileAvatar(BuildContext context, String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return CircleAvatar(
        radius: 15.r,
        backgroundColor: ThemeApp.primaryColor.withOpacityPercent(15),
        child: Icon(
          Icons.person,
          size: 18.sp,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      );
    }
    return ClipRRect(
      borderRadius: const BorderRadius.all(Radius.circular(20)).r,
      child: CircleAvatar(
        radius: 15.r,
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          height: 30.h,
          width: 30.w,
          progressIndicatorBuilder: (context, url, downloadProgress) =>
              Center(child: AdaptiveIndicator(os: getOs())),
          errorWidget: (context, url, error) => Icon(
            Icons.person,
            size: 18.sp,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
