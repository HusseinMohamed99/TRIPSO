import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/localization/app_locale.dart';

class HomeLayout extends StatelessWidget {
  static const String routeName = 'home_layout';
  static Color isColor = TripColors.paperWhite;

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
        final cubit = TripsoCubit.get(context);
        final theme = Theme.of(context);
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: cubit.screens[cubit.currentIndex],
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 4.h, 12.w, 6.h),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: TripColors.mapInk,
                  borderRadius: BorderRadius.circular(999.r),
                  border: Border.all(color: theme.dividerColor, width: 1),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
                  child: GNav(
                    gap: 5.w,
                    activeColor: TripColors.paperText,
                    color: TripColors.paperText,
                    backgroundColor: Colors.transparent,
                    iconSize: 16.sp,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    duration: const Duration(milliseconds: 200),
                    tabBackgroundColor: theme.colorScheme.primary,
                    tabBorderRadius: 999,
                    textStyle: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: TripColors.paperText,
                    ),
                    tabs: [
                      GButton(icon: Icons.explore, text: context.tr('explore')),
                      GButton(
                        icon: Icons.map_outlined,
                        text: context.tr('plan'),
                      ),
                      GButton(
                        icon: Icons.favorite_border,
                        text: context.tr('wishlist'),
                      ),
                      GButton(
                        icon: Icons.person,
                        leading: _profileAvatar(cubit.userModel?.image),
                        text: context.tr('profile'),
                      ),
                    ],
                    selectedIndex: cubit.currentIndex,
                    onTabChange: (index) => cubit.changeIndex(index),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _profileAvatar(String? imageUrl) {
    final fallback = Icon(
      Icons.person,
      size: 16.sp,
      color: TripColors.paperText,
    );
    if (imageUrl == null || imageUrl.isEmpty) return fallback;
    return ClipOval(
      child: AtlasNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        height: 16.r,
        width: 16.r,
      ),
    );
  }
}
