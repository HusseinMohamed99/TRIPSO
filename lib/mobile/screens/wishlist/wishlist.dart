import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/widget/place_card.dart' show openPlaceDetails;
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

class WishListScreen extends StatelessWidget {
  const WishListScreen({super.key});
  static const String routeName = 'WishList';

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        ref.listen<TripsoStates>(tripsoProvider, (previous, state) {
          if (state is UnFavoriteSuccessState) {
            showToast(
              text: context.tr('removed_saved'),
              state: ToastStates.success,
            );
          }
        });
        ref.watch(tripsoProvider);
        final tripso = ref.watch(tripsoProvider.notifier);
        if (tripso.wishListError != null) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(20.r),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(context.tr('load_saved_error')),
                  if (Localizations.localeOf(context).languageCode != 'ar')
                    Text(tripso.wishListError!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: () => tripso.getWishListData(
                      tripso.cityModel?.cId,
                      tripso.userModel?.uId,
                    ),
                    child: Text(context.tr('shared_retry')),
                  ),
                ],
              ),
            ),
          );
        }
        if (tripso.wishList.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20).r,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CompassMark(size: 104),
                  Space(height: 24.h, width: 0),
                  Text(
                    context.tr('empty_saved'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 26.sp,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Space(height: 12.h, width: 0),
                  Text(
                    context.tr('empty_saved_tip'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      color: Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.65),
                    ),
                  ),
                  Space(height: 24.h, width: 0),
                  ElevatedButton(
                    onPressed: () {
                      navigateTo(context, routeName: CitiesScreen.routeName);
                    },
                    child: Text(
                      context.tr('explore_destinations'),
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
                context.tr('keepsakes'),
                style: GoogleFonts.outfit(
                  fontSize: 30.sp,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Space(height: 4.h, width: 0),
              Text(
                context.tripCount('saved', tripso.wishList.length),
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  color: Theme.of(context).colorScheme.onSurface
                      .withValues(alpha: 0.65),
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
                  itemCount: tripso.wishList.length,
                  itemBuilder: (context, index) {
                    return _wishListCard(
                      context,
                      tripso.wishList[index],
                      _cityName(tripso, tripso.wishList[index].wishListCityID),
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
  String _cityName(TripsoNotifier tripso, String cityId) {
    for (final city in tripso.city) {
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
    final String placeName = wishListModel.wishListName.trim().isEmpty
        ? context.tr('saved_place')
        : wishListModel.wishListName;
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6).r,
        side: BorderSide(color: Theme.of(context).dividerColor),
      ),
      // Whole card reopens the saved place (Mac trial: static card,
      // only the heart responded). The heart IconButton inside wins
      // the gesture arena, so removing never triggers navigation.
      child: InkWell(
        onTap: () => openPlaceDetails(
          context,
          _placeFor(wishListModel),
          cityName: cityLabel,
          cityId: wishListModel.wishListCityID,
        ),
        child: Semantics(
          button: true,
          label: placeName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(6.r),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (wishListModel.unavailableReason != null)
                        const AtlasImageFallback()
                      else
                        AtlasNetworkImage(
                          imageUrl: wishListModel.wishListImage,
                          fit: BoxFit.cover,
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
                              ProviderScope.containerOf(context)
                                  .read(tripsoProvider.notifier)
                                  .deleteWishList(wishListModel.wishListId);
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
                      placeName,
                      // Two lines before ellipsizing; full name stays in
                      // the card's semantics label above.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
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
                              color: Theme.of(context).colorScheme.onSurface
                                  .withValues(alpha: 0.65),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Space(height: 6.h, width: 0),
                    Text(
                      wishListModel.unavailableReason == null
                          ? wishListModel.wishListTickets
                          : context.tr('unavailable'),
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
        ),
      ),
    );
  }

  /// Rebuilds the place from its saved wishlist copy — every field the
  /// details screen needs was stored when the place was saved.
  PlaceModel _placeFor(WishListModel item) => PlaceModel(
    name: item.wishListName,
    history: item.wishListHistory,
    timeOfDay: item.wishListTimeOfDay,
    image: item.wishListImage,
    location: item.wishListLocation,
    tickets: item.wishListTickets,
    pId: item.wishListId,
    isPopular: item.wishListIsPopular,
    address: item.wishListAddress,
    rate: item.wishListRate,
  );
}
