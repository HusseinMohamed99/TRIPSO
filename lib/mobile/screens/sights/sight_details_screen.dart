import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/adaptive/indicator.dart';
import 'package:tripso/shared/components/layer.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/components/my_divider.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/sized_box.dart';
import 'package:tripso/shared/components/speak.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/weather_strip.dart';

/// Place details — TRIPSO v3 ("Wander") rewrite.
///
/// Keeps the old contract: reads [ScreenArgs] from
/// `ModalRoute.settings.arguments`, keeps class name and
/// `routeName == 'SightDetailsScreen'`.
///
/// New in v3: full-screen photo header with rounded bottom (28),
/// Fraunces title + rating / price / today's-hours chips, Listen (TTS)
/// via `speak()`, an honest single-day [WeatherStrip] (the weather
/// provider only holds one day — no fake 7-day forecast), an "Add to
/// trip" day picker that calls the existing `TripsoCubit.addMyPlan`
/// flow, map button via [MapUtils], and a real wishlist toggle
/// (`addWishList` / `deleteWishList`).
class SightDetailsScreen extends StatefulWidget {
  const SightDetailsScreen({super.key});
  static const String routeName = 'SightDetailsScreen';

  @override
  State<SightDetailsScreen> createState() => _SightDetailsScreenState();
}

class _SightDetailsScreenState extends State<SightDetailsScreen> {
  bool _didInit = false;
  bool _aboutExpanded = false;
  bool _weatherLoading = false;

  /// `timeOfDay` is stored Saturday-first: [0] Saturday … [6] Friday.
  /// Maps [DateTime.weekday] (Mon 1 … Sun 7) onto that order.
  String _todayHours(List<String> timeOfDay) {
    if (timeOfDay.isEmpty) return 'Hours unavailable';
    const List<int> weekdayToIndex = <int>[2, 3, 4, 5, 6, 0, 1];
    final int index = weekdayToIndex[DateTime.now().weekday - 1];
    if (index >= timeOfDay.length) return 'Hours unavailable';
    return timeOfDay[index];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ScreenArgs) return;
    final TripsoCubit cubit = TripsoCubit.get(context);
    // Load this city's wishlist so the heart reflects the saved state.
    cubit.getWishListData(args.cityModel.cId, uId);
    _maybeFetchWeather(args.cityModel.name);
  }

  /// Best-effort weather fetch for this city. The provider only holds
  /// one day; if it already has this city's weather we reuse it.
  /// Failures (e.g. no WEATHER_API_KEY at build time) are swallowed —
  /// [WeatherStrip] shows its own "unavailable" state.
  Future<void> _maybeFetchWeather(String cityName) async {
    final WeatherProvider provider = Provider.of<WeatherProvider>(
      context,
      listen: false,
    );
    if (provider.weatherData != null && provider.cityName == cityName) return;
    if (_weatherLoading) return;
    _weatherLoading = true;
    try {
      final WeatherModel weather = await WeatherService().getWeather(
        cityName: cityName,
      );
      if (!mounted) return;
      provider.cityName = cityName;
      provider.weatherData = weather;
    } catch (_) {
      // Weather is a nice-to-have here; the strip handles the empty case.
    } finally {
      _weatherLoading = false;
    }
  }

  void _addToTrip(BuildContext context, ScreenArgs args, int day) {
    final TripsoCubit cubit = TripsoCubit.get(context);
    // Existing flow (see pick_plan.dart): `index` is the DayN
    // subcollection, and `indexOfDay` is the day index the plan is
    // grouped under. (pick_plan.dart passes numOfDays there — a quirk
    // that lumps every day under one index; the day itself is correct.)
    //
    // `startDate` (added by Group D) is only meaningful on the Day 1
    // doc: if this trip already has a start date, re-storing it keeps
    // the countdown working for places added later from this screen.
    // Trips created from SelectDateScreen already carry their start
    // date, so nothing is invented here.
    cubit.addMyPlan(
      index: day,
      indexOfDay: day,
      dateTime: DateTime.now(),
      planCityID: args.cityModel.cId,
      planName: args.placeModel.name,
      planImage: args.placeModel.image,
      planHistory: args.placeModel.history,
      planLocation: args.placeModel.location,
      planTimeOfDay: args.placeModel.timeOfDay,
      planTickets: args.placeModel.tickets,
      planId: args.placeModel.pId,
      planAddress: args.placeModel.address,
      planRate: args.placeModel.rate,
      planIsPopular: args.placeModel.isPopular,
      startDate: day == 1 ? cubit.currentTripStartDate : null,
    );
  }

  void _toggleWishlist(BuildContext context, ScreenArgs args) {
    final TripsoCubit cubit = TripsoCubit.get(context);
    final bool isFav = cubit.wishList.any(
      (item) => item.wishListId == args.placeModel.pId,
    );
    if (isFav) {
      cubit.deleteWishList(args.placeModel.pId);
      return;
    }
    cubit.addWishList(
      wishListCityID: args.cityModel.cId,
      wishListName: args.placeModel.name,
      wishListImage: args.placeModel.image,
      wishListHistory: args.placeModel.history,
      wishListLocation: args.placeModel.location,
      wishListTimeOfDay: args.placeModel.timeOfDay,
      wishListTickets: args.placeModel.tickets,
      wishListId: args.placeModel.pId,
      wishListAddress: args.placeModel.address,
      wishListRate: args.placeModel.rate,
      wishListIsPopular: args.placeModel.isPopular,
    );
  }

  void _showDayPicker(BuildContext context, ScreenArgs args) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28).r),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20).r,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48.w,
                    height: 5.h,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(999).r,
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  'Add to trip',
                  style: GoogleFonts.fraunces(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Pick a day in ${args.cityModel.name} for ${args.placeModel.name}.',
                  style: GoogleFonts.outfit(fontSize: 14.sp),
                ),
                SizedBox(height: 16.h),
                ...List.generate(7, (index) {
                  final int day = index + 1;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: TripColors.sunset,
                      foregroundColor: TripColors.warmWhite,
                      child: Text(
                        '$day',
                        style: GoogleFonts.outfit(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    title: Text(
                      'Day $day',
                      style: GoogleFonts.outfit(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _addToTrip(context, args, day);
                    },
                  );
                }),
                const MyDivider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: TripColors.teal,
                    foregroundColor: TripColors.warmWhite,
                    child: FaIcon(
                      FontAwesomeIcons.calendarPlus,
                      size: 18.sp,
                    ),
                  ),
                  title: Text(
                    'New trip (pick start date)',
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Choose dates first, then add places day by day.',
                    style: GoogleFonts.outfit(fontSize: 12.sp),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    navigateTo(context, routeName: SelectDateScreen.routeName);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ScreenArgs) {
      return const Scaffold(
        body: Center(child: Text('Place details unavailable.')),
      );
    }
    final ScreenArgs screenArgs = args;
    final String todayHours = _todayHours(screenArgs.placeModel.timeOfDay);
    final bool isClosedToday = todayHours.trim().toLowerCase() == 'closed';

    return BlocConsumer<TripsoCubit, TripsoStates>(
      listener: (context, state) {
        if (state is AddToFavoriteSuccessState) {
          showToast(
            text: 'Added to favorites',
            state: ToastStates.success,
          );
        }
        if (state is UnFavoriteSuccessState) {
          showToast(
            text: 'Removed from favorites',
            state: ToastStates.success,
          );
        }
        if (state is AddPlanSuccessState) {
          showToast(
            text: 'Added to your plan',
            state: ToastStates.success,
          );
        }
      },
      builder: (context, state) {
        final TripsoCubit tripso = TripsoCubit.get(context);
        final bool isFav = tripso.wishList.any(
          (item) => item.wishListId == screenArgs.placeModel.pId,
        );
        final WeatherModel? weather = Provider.of<WeatherProvider>(
          context,
        ).weatherData;

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(28).r,
                    bottomRight: Radius.circular(28).r,
                  ),
                  child: Stack(
                    alignment: Alignment.bottomLeft,
                    children: [
                      SizedBox(
                        height: 380.h,
                        width: double.infinity,
                        child: CachedNetworkImage(
                          imageUrl: screenArgs.placeModel.image,
                          fit: BoxFit.cover,
                          progressIndicatorBuilder:
                              (context, url, downloadProgress) => Center(
                                child: AdaptiveIndicator(os: getOs()),
                              ),
                          errorWidget: (context, url, error) => Center(
                            child: AdaptiveIndicator(os: getOs()),
                          ),
                        ),
                      ),
                      LayerImage(
                        height: 380.h,
                        width: double.infinity,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(28).r,
                          bottomRight: Radius.circular(28).r,
                        ),
                      ),
                      Positioned(
                        top: 16.h,
                        left: 20.w,
                        child: CircleAvatar(
                          radius: 22.r,
                          backgroundColor: TripColors.night.withValues(alpha: 0.55),
                          child: IconButton(
                            onPressed: () async {
                              if (Navigator.canPop(context)) {
                                pop(context);
                              }
                              await flutterTts.pause();
                            },
                            icon: Icon(
                              Icons.arrow_back,
                              size: 24.sp,
                              color: TripColors.warmWhite,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16.h,
                        right: 20.w,
                        child: CircleAvatar(
                          radius: 22.r,
                          backgroundColor: TripColors.night.withValues(alpha: 0.55),
                          child: IconButton(
                            onPressed: () =>
                                _toggleWishlist(context, screenArgs),
                            icon: FaIcon(
                              isFav
                                  ? FontAwesomeIcons.solidHeart
                                  : FontAwesomeIcons.heart,
                              size: 22.sp,
                              color: isFav
                                  ? TripColors.coral
                                  : TripColors.warmWhite,
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20).r,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              screenArgs.cityModel.name,
                              style: GoogleFonts.outfit(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: TripColors.warmWhite,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              screenArgs.placeModel.name,
                              style: GoogleFonts.fraunces(
                                fontSize: 30.sp,
                                fontWeight: FontWeight.bold,
                                color: TripColors.warmWhite,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20).r,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 8.h,
                        children: [
                          _Chip(
                            icon: FontAwesomeIcons.solidStar,
                            label: screenArgs.placeModel.rate,
                            color: TripColors.gold,
                          ),
                          _Chip(
                            icon: FontAwesomeIcons.ticket,
                            label: screenArgs.placeModel.tickets,
                            color: TripColors.sunset,
                          ),
                          _Chip(
                            icon: FontAwesomeIcons.clock,
                            label: isClosedToday
                                ? 'Closed today'
                                : 'Today: $todayHours',
                            color: isClosedToday
                                ? TripColors.coral
                                : TripColors.teal,
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () =>
                                  speak(screenArgs.placeModel.history),
                              icon: FaIcon(
                                FontAwesomeIcons.circlePlay,
                                size: 18.sp,
                              ),
                              label: Text(
                                'Listen',
                                style: GoogleFonts.outfit(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: TripColors.sunset,
                                foregroundColor: TripColors.warmWhite,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ).r,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16).r,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                MapUtils.urlLauncher(
                                  Uri.parse(
                                    screenArgs.placeModel.location.trim(),
                                  ),
                                );
                              },
                              icon: FaIcon(
                                FontAwesomeIcons.locationArrow,
                                size: 18.sp,
                              ),
                              label: Text(
                                'Map',
                                style: GoogleFonts.outfit(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: TripColors.teal,
                                side: BorderSide(
                                  color: TripColors.teal,
                                  width: 1.5.w,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ).r,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16).r,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        'About',
                        style: GoogleFonts.fraunces(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        screenArgs.placeModel.history.trim(),
                        maxLines: _aboutExpanded ? null : 5,
                        overflow: _aboutExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(fontSize: 15.sp),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _aboutExpanded = !_aboutExpanded;
                          });
                        },
                        child: Text(
                          _aboutExpanded ? 'Show less' : 'Read more',
                          style: GoogleFonts.outfit(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                            color: TripColors.sunset,
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Row(
                        children: [
                          FaIcon(
                            FontAwesomeIcons.earthAmericas,
                            size: 20.sp,
                            color: TripColors.sunset,
                          ),
                          Space(height: 0.h, width: 12.w),
                          Expanded(
                            child: Text(
                              screenArgs.placeModel.address.trim(),
                              style: GoogleFonts.outfit(fontSize: 14.sp),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      Text(
                        'Weather',
                        style: GoogleFonts.fraunces(
                          fontSize: 22.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      WeatherStrip(
                        days: weather == null
                            ? const <WeatherModel>[]
                            : <WeatherModel>[weather],
                      ),
                      SizedBox(height: 24.h),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        leading: FaIcon(
                          FontAwesomeIcons.clock,
                          color: TripColors.sunset,
                          size: 22.sp,
                        ),
                        title: Text(
                          'Opening hours',
                          style: GoogleFonts.outfit(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        children: _openingHoursRows(
                          context,
                          screenArgs.placeModel.timeOfDay,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _showDayPicker(context, screenArgs),
                          icon: FaIcon(
                            FontAwesomeIcons.calendarPlus,
                            size: 18.sp,
                          ),
                          label: Text(
                            'Add to trip',
                            style: GoogleFonts.outfit(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: TripColors.teal,
                            foregroundColor: TripColors.warmWhite,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ).r,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16).r,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12.h),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _openingHoursRows(
    BuildContext context,
    List<String> timeOfDay,
  ) {
    const List<String> days = <String>[
      'Saturday',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    ];
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < days.length; i++) {
      final String hours = i < timeOfDay.length ? timeOfDay[i] : '—';
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4).r,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(days[i], style: GoogleFonts.outfit(fontSize: 14.sp)),
              Text(
                hours,
                style: GoogleFonts.outfit(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return rows;
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icon,
    required this.label,
    required this.color,
  });

  // NOTE: font_awesome_flutter v11 — FaIconData does NOT extend
  // IconData, so this field must be FaIconData (not IconData).
  final FaIconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8).r,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(999).r,
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FaIcon(icon, size: 14.sp, color: color),
          SizedBox(width: 6.w),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
