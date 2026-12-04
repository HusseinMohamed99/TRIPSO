import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/destination_card.dart'
    show fallbackBestPlanModel, fallbackCityModel;

/// Category filter heuristic — [PlaceModel] has NO category field, so the
/// category of a place is inferred from keywords in its name + history +
/// location (all lowercased). Keep this in sync with the category list the
/// cubit search uses ('History', 'Beaches', 'Food', 'Adventure', 'Nature'
/// or null for All).
///
/// * History: pyramid, temple, museum, castle, ancient, pharaoh,
///   historic, mosque, church, citadel, palace
/// * Beaches: beach, sea, coast, island, shore, bay
/// * Food: restaurant, market, food, cafe, cuisine, bazaar
/// * Adventure: desert, safari, hike, mountain, diving, snorkel, dune
/// * Nature: park, garden, lake, river, waterfall, oasis
const List<String> kTripCategories = <String>[
  'All',
  'History',
  'Beaches',
  'Food',
  'Adventure',
  'Nature',
];

const Map<String, List<String>> _categoryKeywords = <String, List<String>>{
  'History': <String>[
    'pyramid',
    'temple',
    'museum',
    'castle',
    'ancient',
    'pharaoh',
    'historic',
    'mosque',
    'church',
    'citadel',
    'palace',
  ],
  'Beaches': <String>['beach', 'sea', 'coast', 'island', 'shore', 'bay'],
  'Food': <String>['restaurant', 'market', 'food', 'cafe', 'cuisine', 'bazaar'],
  'Adventure': <String>[
    'desert',
    'safari',
    'hike',
    'mountain',
    'diving',
    'snorkel',
    'dune',
  ],
  'Nature': <String>['park', 'garden', 'lake', 'river', 'waterfall', 'oasis'],
};

/// Returns true when [place] matches [category] (null or 'All' matches
/// everything). Unknown category strings match nothing.
bool placeMatchesCategory(PlaceModel place, String? category) {
  if (category == null || category == 'All') return true;
  final List<String>? keywords = _categoryKeywords[category];
  if (keywords == null) return false;
  final String haystack = '${place.name} ${place.history} ${place.location}'
      .toLowerCase();
  return keywords.any(haystack.contains);
}

/// Builds the [ScreenArgs] a place-details navigation needs. The city and
/// best plan come from the cubit when loaded; otherwise minimal stand-ins
/// are used so navigation never crashes (see [fallbackCityModel] /
/// [fallbackBestPlanModel] in destination_card.dart).
ScreenArgs screenArgsForPlace(
  BuildContext context,
  PlaceModel place, {
  String? cityName,
}) {
  final cubit = TripsoCubit.get(context);
  return ScreenArgs(
    placeModel: place,
    cityModel:
        cubit.cityModel ?? fallbackCityModel(name: cityName ?? '', image: ''),
    bestPLanModel: cubit.bestPLanModel ?? fallbackBestPlanModel(country: ''),
  );
}

/// Opens [SightDetailsScreen] for [place] (same target every place card
/// in the app uses).
void openPlaceDetails(
  BuildContext context,
  PlaceModel place, {
  String? cityName,
}) {
  navigateTo(
    context,
    routeName: SightDetailsScreen.routeName,
    arguments: screenArgsForPlace(context, place, cityName: cityName),
  );
}

String _ticketLabel(PlaceModel place) {
  final String tickets = place.tickets.trim();
  if (tickets.isEmpty) return 'Price on site';
  if (TripBudget.parseTicketPrice(tickets) == 0 &&
      tickets.toLowerCase().contains('free')) {
    return 'Free';
  }
  return tickets;
}

Widget _ratingChip(BuildContext context, String rate) {
  final double? value = double.tryParse(rate.trim());
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: TripColors.night.withAlpha(150),
      borderRadius: BorderRadius.circular(999.r),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star, color: TripColors.gold, size: 13.sp),
        SizedBox(width: 4.w),
        Text(
          value == null ? rate : value.toStringAsFixed(1),
          style: GoogleFonts.outfit(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: TripColors.warmWhite,
          ),
        ),
      ],
    ),
  );
}

Widget _placeImage(BuildContext context, String imageUrl) {
  return CachedNetworkImage(
    imageUrl: imageUrl,
    fit: BoxFit.cover,
    progressIndicatorBuilder: (context, url, downloadProgress) =>
        Center(child: AdaptiveIndicator(os: getOs())),
    errorWidget: (context, url, error) =>
        FaIcon(FontAwesomeIcons.info, size: 24.sp),
  );
}

/// TRIPSO v3 place card (vertical, photo on top): used in horizontal rows
/// such as Home "Trending places". Taps into [SightDetailsScreen].
class PlaceCard extends StatelessWidget {
  const PlaceCard({super.key, required this.place, this.cityName, this.width});

  final PlaceModel place;
  final String? cityName;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final String city =
        cityName ?? TripsoCubit.get(context).cityModel?.name ?? '';
    return InkWell(
      borderRadius: BorderRadius.circular(24.r),
      onTap: () => openPlaceDetails(context, place, cityName: city),
      child: Card(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        elevation: 2,
        margin: EdgeInsets.zero,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: SizedBox(
          width: width ?? 210.w,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 130.h,
                    width: double.infinity,
                    child: _placeImage(context, place.image),
                  ),
                  if (place.rate.trim().isNotEmpty)
                    Positioned(
                      top: 10.h,
                      left: 10.w,
                      child: _ratingChip(context, place.rate),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        FaIcon(
                          FontAwesomeIcons.locationDot,
                          color: TripColors.sunset,
                          size: 11.sp,
                        ),
                        SizedBox(width: 5.w),
                        Expanded(
                          child: Text(
                            city.isEmpty ? place.address.trim() : city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withAlpha(160),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 4.h,
                      ),
                      decoration: BoxDecoration(
                        color: TripColors.sunset.withAlpha(25),
                        borderRadius: BorderRadius.circular(999.r),
                      ),
                      child: Text(
                        _ticketLabel(place),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: TripColors.sunset,
                        ),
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
}

/// TRIPSO v3 place row (horizontal, photo on the left): used in vertical
/// lists such as Search results. Taps into [SightDetailsScreen].
class PlaceCardRow extends StatelessWidget {
  const PlaceCardRow({
    super.key,
    required this.place,
    this.cityName,
    this.onTap,
  });

  final PlaceModel place;
  final String? cityName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String city =
        cityName ?? TripsoCubit.get(context).cityModel?.name ?? '';
    return InkWell(
      borderRadius: BorderRadius.circular(24.r),
      onTap: onTap ?? () => openPlaceDetails(context, place, cityName: city),
      child: Card(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        elevation: 2,
        margin: EdgeInsets.zero,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 110.h,
              width: 110.w,
              child: _placeImage(context, place.image),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        FaIcon(
                          FontAwesomeIcons.locationDot,
                          color: TripColors.sunset,
                          size: 11.sp,
                        ),
                        SizedBox(width: 5.w),
                        Expanded(
                          child: Text(
                            city.isEmpty ? place.address.trim() : city,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurface.withAlpha(160),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        if (place.rate.trim().isNotEmpty) ...[
                          Icon(Icons.star, color: TripColors.gold, size: 14.sp),
                          SizedBox(width: 4.w),
                          Text(
                            place.rate.trim(),
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          SizedBox(width: 12.w),
                        ],
                        Expanded(
                          child: Text(
                            _ticketLabel(place),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: TripColors.sunset,
                            ),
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
