import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/trip_budget.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/widget/destination_card.dart'
    show fallbackBestPlanModel, fallbackCityModel;

/// Category filter heuristic — Legacy places may omit category, so the
/// category of a place is inferred from keywords in its name + history +
/// location (all lowercased). Keep this in sync with the category list the
/// notifier search uses ('History', 'Beaches', 'Food', 'Adventure', 'Nature'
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
/// best plan come from the notifier when loaded; otherwise minimal stand-ins
/// are used so navigation never crashes (see [fallbackCityModel] /
/// [fallbackBestPlanModel] in destination_card.dart).
ScreenArgs screenArgsForPlace(
  BuildContext context,
  PlaceModel place, {
  String? cityName,
  String? cityId,
}) {
  final tripso = ProviderScope.containerOf(context)
      .read(tripsoProvider.notifier);
  // A loaded cityModel for a *different* city must not leak into the
  // details (e.g. reopening a saved place from Wishlist while another
  // city is loaded): fall back to the place's own city id/name.
  final loaded = tripso.cityModel;
  final cityModel = (loaded != null && (cityId == null || loaded.cId == cityId))
      ? loaded
      : fallbackCityModel(name: cityName ?? '', image: '', cId: cityId ?? '');
  return ScreenArgs(
    placeModel: place,
    cityModel: cityModel,
    bestPLanModel: tripso.bestPLanModel ?? fallbackBestPlanModel(country: ''),
  );
}

/// Opens [SightDetailsScreen] for [place] (same target every place card
/// in the app uses).
void openPlaceDetails(
  BuildContext context,
  PlaceModel place, {
  String? cityName,
  String? cityId,
}) {
  navigateTo(
    context,
    routeName: SightDetailsScreen.routeName,
    arguments: screenArgsForPlace(
      context,
      place,
      cityName: cityName,
      cityId: cityId,
    ),
  );
}

String _ticketLabel(PlaceModel place) {
  final String tickets = place.tickets.trim();
  if (tickets.isEmpty) return trStatic('price_site');
  if (TripBudget.parseTicketPrice(tickets) == 0 &&
      tickets.toLowerCase().contains('free')) {
    return trStatic('price_free');
  }
  return tickets;
}

Widget _placeImage(BuildContext context, String imageUrl) {
  return AtlasNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover);
}

/// Photo sheet, shared by every vertical place-card presentation.
class PlaceCard extends StatelessWidget {
  const PlaceCard({super.key, required this.place, this.cityName, this.width});
  final PlaceModel place;
  final String? cityName;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final city =
        cityName ??
        ProviderScope.containerOf(context)
            .read(tripsoProvider.notifier)
            .cityModel
            ?.name ??
        '';
    return SizedBox(
      width: width ?? 210.w,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: () => openPlaceDetails(context, place, cityName: city),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: theme.dividerColor, width: 1),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final photo = _placeImage(context, place.image);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (constraints.hasBoundedHeight)
                    Expanded(child: photo)
                  else
                    SizedBox(height: 130.h, child: photo),
                  Padding(
                    padding: EdgeInsets.all(12.r),
                    child: _PlaceCaption(place: place, city: city),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Flat journal entry with a small photo and real place data. The optional
/// callback and default ScreenArgs navigation contract are unchanged.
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
    final city =
        cityName ??
        ProviderScope.containerOf(context)
            .read(tripsoProvider.notifier)
            .cityModel
            ?.name ??
        '';
    return InkWell(
      borderRadius: BorderRadius.circular(6.r),
      onTap: onTap ?? () => openPlaceDetails(context, place, cityName: city),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6.r),
              child: SizedBox(
                width: 88.w,
                height: 106.h,
                child: _placeImage(context, place.image),
              ),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _PlaceCaption(place: place, city: city),
                  if (ArabicContent.displayHistory(
                    name: place.name,
                    history: place.history,
                    historyAr: place.historyAr,
                    languageCode: Localizations.localeOf(context).languageCode,
                  ).text.isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Text(
                      ArabicContent.displayHistory(
                        name: place.name,
                        history: place.history,
                        historyAr: place.historyAr,
                        languageCode: Localizations.localeOf(context)
                            .languageCode,
                      ).text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 12.sp,
                        height: 1.4,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceCaption extends StatelessWidget {
  const _PlaceCaption({required this.place, required this.city});
  final PlaceModel place;
  final String city;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ArabicContent.placeName(
            place,
            Localizations.localeOf(context).languageCode,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 18.sp,
            height: 1.15,
            color: theme.colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 5.h),
        Text(
          city.isEmpty ? place.address.trim() : city,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.outfit(
            fontSize: 12.sp,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 12.w,
          runSpacing: 4.h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (place.rate.trim().isNotEmpty)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.star,
                    size: 14.sp,
                    color: theme.colorScheme.tertiary,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    place.rate.trim(),
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            Text(
              _ticketLabel(place),
              style: GoogleFonts.outfit(
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// One journal list renderer for the legacy all/popular place routes.
class PlaceJournalList extends StatelessWidget {
  const PlaceJournalList({
    super.key,
    required this.places,
    required this.cityName,
    required this.onTap,
  });
  final List<PlaceModel> places;
  final String cityName;
  final ValueChanged<PlaceModel> onTap;
  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return Center(child: Text(context.tr('no_places_yet')));
    }
    return ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
      physics: const BouncingScrollPhysics(),
      itemCount: places.length,
      separatorBuilder: (_, index) => const RouteDivider(),
      itemBuilder: (_, index) => PlaceCardRow(
        place: places[index],
        cityName: cityName,
        onTap: () => onTap(places[index]),
      ),
    );
  }
}
