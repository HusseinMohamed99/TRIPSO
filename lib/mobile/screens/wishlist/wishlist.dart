import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

class WishListScreen extends StatelessWidget {
  const WishListScreen({super.key});
  static const String routeName = 'WishList';

  @override
  Widget build(BuildContext context) {
    var cubit = TripsoCubit.get(context);
    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {
        if (state is UnFavoriteSuccessState) {
          showToast(text: 'Removed from wishlist', state: ToastStates.success);
        }
      },
      builder: (context, state) {
        if (cubit.wishListError != null) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(20.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your keepsakes.'),
                  Text(cubit.wishListError!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => cubit.getWishListData(
                      cubit.cityModel?.cId,
                      cubit.userModel?.uId,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        if (cubit.wishList.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20).r,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CompassMark(size: 104),
                  Space(height: 24.h, width: 0),
                  Text(
                    'No saved places yet',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Space(height: 12.h, width: 0),
                  Text(
                    'Tap the heart on any place to keep it here\nfor your next trip.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  Space(height: 24.h, width: 0),
                  ElevatedButton(
                    onPressed: () {
                      navigateTo(context, routeName: CitiesScreen.routeName);
                    },
                    child: Text(
                      'Explore destinations',
                      style: GoogleFonts.outfit(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(20).r,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Keepsakes',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 30.sp,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Space(height: 4.h, width: 0),
              Text(
                '${cubit.wishList.length} saved place${cubit.wishList.length == 1 ? '' : 's'}',
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              Space(height: 16.h, width: 0),
              Expanded(
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16.w,
                    mainAxisSpacing: 16.h,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: cubit.wishList.length,
                  itemBuilder: (context, index) {
                    return _wishListCard(
                      context,
                      cubit.wishList[index],
                      _cityName(cubit, cubit.wishList[index].wishListCityID),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Resolves the city display name for a saved place from the loaded
  /// cities; falls back to the place's stored location string.
  String _cityName(TripsoCubit cubit, String cityId) {
    for (final city in cubit.city) {
      if (city.cId == cityId) return city.name;
    }
    return '';
  }

  Widget _wishListCard(
    BuildContext context,
    WishListModel wishListModel,
    String cityName,
  ) {
    final String cityLabel = cityName.isNotEmpty
        ? cityName
        : wishListModel.wishListLocation;
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(6.r),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: wishListModel.wishListImage,
                    fit: BoxFit.cover,
                    progressIndicatorBuilder:
                        (context, url, downloadProgress) =>
                            Center(child: AdaptiveIndicator(os: getOs())),
                    errorWidget: (context, url, error) => Container(
                      color: Theme.of(context).cardColor,
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        size: 28.sp,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8.h,
                    left: 8.w,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          shape: BoxShape.circle,
                        ),
                        padding: EdgeInsets.all(2.r),
                        child: SizedBox.square(
                          dimension: 58.r,
                          child: FittedBox(
                            child: StampBadge(
                              text: wishListModel.wishListCityID,
                              size: 88,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8.h,
                    right: 8.w,
                    child: CircleAvatar(
                      radius: 18.r,
                      backgroundColor: Theme.of(context).cardColor,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          TripsoCubit.get(
                            context,
                          ).deleteWishList(wishListModel.wishListId);
                        },
                        icon: Icon(
                          Icons.favorite,
                          size: 18.sp,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12).r,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wishListModel.wishListName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Space(height: 4.h, width: 0),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 13.sp,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    Space(width: 4.w, height: 0),
                    Expanded(
                      child: Text(
                        cityLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ],
                ),
                Space(height: 6.h, width: 0),
                Text(
                  wishListModel.wishListTickets,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
