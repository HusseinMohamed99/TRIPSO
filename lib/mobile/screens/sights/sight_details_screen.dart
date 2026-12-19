import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/components/my_divider.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/components/speak.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/weather_strip.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/section_header.dart';
import 'package:tripso/model/ticket_prices.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/services/ticket_catalog.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/content_trust.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tripso/shared/widget/share_card.dart';
import 'package:url_launcher/url_launcher.dart';

/// Atlas Journal sight details. ScreenArgs, narration, map, wishlist and trip
/// actions retain their existing contracts. Weather remains independent, with
/// the provider's real single-day forecast and the existing fetch timeout.
/// Bidi-isolates a Latin time range so Arabic UI never reorders it
/// (final trial: «AM - 5:00 PM 6:00»). U+2066 LRI … U+2069 PDI.
String bidiIsolateHours(String hours) => '\u2066$hours\u2069';

/// Direction for catalogue copy by its own script: English history in
/// Arabic UI reads LTR with punctuation in place; Arabic reads RTL.
TextDirection copyDirection(String text) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(text)
    ? TextDirection.rtl
    : TextDirection.ltr;

class SightDetailsScreen extends ConsumerStatefulWidget {
  const SightDetailsScreen({super.key});
  static const String routeName = 'SightDetailsScreen';

  @override
  ConsumerState<SightDetailsScreen> createState() => _SightDetailsScreenState();
}

class _SightDetailsScreenState extends ConsumerState<SightDetailsScreen> {
  bool _didInit = false;
  bool _aboutExpanded = false;
  bool _weatherLoading = false;

  /// `timeOfDay` is stored Saturday-first: [0] Saturday … [6] Friday.
  /// Maps [DateTime.weekday] (Mon 1 … Sun 7) onto that order.
  String _todayHours(List<String> timeOfDay) {
    if (timeOfDay.isEmpty) return trStatic('hours_unavailable');
    const List<int> weekdayToIndex = <int>[2, 3, 4, 5, 6, 0, 1];
    final int index = weekdayToIndex[DateTime.now().weekday - 1];
    if (index >= timeOfDay.length) return trStatic('hours_unavailable');
    return timeOfDay[index];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didInit) return;
    _didInit = true;
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ScreenArgs) return;
    final TripsoNotifier tripso = ref.read(tripsoProvider.notifier);
    // Load this city's wishlist so the heart reflects the saved state.
    tripso.getWishListData(args.cityModel.cId, uId);
    _maybeFetchWeather(args.cityModel.name);
  }

  /// Best-effort weather fetch for this city. The provider only holds
  /// one day; if it already has this city's weather we reuse it.
  /// Failures (e.g. no WEATHER_API_KEY at build time) are swallowed —
  /// [WeatherStrip] shows its own "unavailable" state.
  Future<void> _maybeFetchWeather(String cityName) async {
    final weatherState = ref.read(weatherProvider);
    if (weatherState.weatherData != null && weatherState.cityName == cityName) {
      return;
    }
    if (_weatherLoading) return;
    _weatherLoading = true;
    try {
      final WeatherModel weather = await WeatherService().getWeather(
        cityName: cityName,
      );
      if (!mounted) return;
      ref
          .read(weatherProvider.notifier)
          .setCityWeather(cityName: cityName, weather: weather);
    } catch (_) {
      // Weather is a nice-to-have here; the strip handles the empty case.
    } finally {
      _weatherLoading = false;
    }
  }

  void _addToTrip(BuildContext context, ScreenArgs args, int day) {
    final TripsoNotifier tripso = ref.read(tripsoProvider.notifier);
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
    tripso.addMyPlan(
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
      startDate: day == 1 ? tripso.currentTripStartDate : null,
    );
  }

  void _toggleWishlist(BuildContext context, ScreenArgs args) {
    final TripsoNotifier tripso = ref.read(tripsoProvider.notifier);
    final bool isFav = tripso.wishList.any(
      (item) => item.wishListId == args.placeModel.pId,
    );
    if (isFav) {
      tripso.deleteWishList(args.placeModel.pId);
      return;
    }
    tripso.addWishList(
      wishListCityID: args.cityModel.cId,
      wishListCityName: args.cityModel.name,
      wishListCityNameAr: args.cityModel.nameAr ?? '',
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

  void _reportWrongInfo(BuildContext context, ScreenArgs args) {
    final language = Localizations.localeOf(context).languageCode;
    final text = ContentTrust.reportText(
      placeName: args.placeModel.name,
      cityName: args.cityModel.name,
      placeId: args.placeModel.pId,
      languageCode: language,
    );
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sheetContext.tr('report_wrong_info'),
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                sheetContext.tr('report_wrong_info_body', {
                  'place': args.placeModel.name,
                  'city': args.cityModel.name,
                }),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  SharePlus.instance.share(ShareParams(text: text));
                },
                icon: const Icon(Icons.share_outlined),
                label: Text(sheetContext.tr('report_send_email')),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!sheetContext.mounted) return;
                  Navigator.of(sheetContext).pop();
                  showToast(
                    text: sheetContext.tr('report_copied'),
                    state: ToastStates.success,
                  );
                },
                icon: const Icon(Icons.copy_outlined),
                label: Text(sheetContext.tr('report_copy')),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDayPicker(BuildContext context, ScreenArgs args) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20).r),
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
                  context.tr('add_to_trip'),
                  style: GoogleFonts.outfit(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  context.tr('pick_day_for', {
                    'city': args.cityModel.name,
                    'place': args.placeModel.name,
                  }),
                  style: GoogleFonts.outfit(fontSize: 14.sp),
                ),
                SizedBox(height: 16.h),
                ...List.generate(7, (index) {
                  final int day = index + 1;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: TripColors.white,
                      child: Text(
                        '$day',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(
                      context.tr('day_label', {'n': '$day'}),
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
                    backgroundColor: Theme.of(context).colorScheme.secondary,
                    foregroundColor: TripColors.white,
                    child: TripsoIcon(TripsoIconName.cal, size: 18.sp),
                  ),
                  title: Text(
                    context.tr('new_trip_pick_dates'),
                    style: GoogleFonts.outfit(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    context.tr('choose_dates_first'),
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
    final weatherState = ref.watch(weatherProvider);
    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ScreenArgs) {
      return Scaffold(
        body: Center(child: Text(context.tr('place_details_unavailable'))),
      );
    }
    final ScreenArgs screenArgs = args;
    final String todayHours = _todayHours(screenArgs.placeModel.timeOfDay);
    final bool isClosedToday = todayHours.trim().toLowerCase() == 'closed';
    final theme = Theme.of(context);
    return Consumer(
      builder: (context, ref, child) {
        ref.listen<TripsoStates>(tripsoProvider, (previous, state) {
          if (state is AddToFavoriteSuccessState) {
            showToast(
              text: context.tr('added_favorites'),
              state: ToastStates.success,
            );
          }
          if (state is UnFavoriteSuccessState) {
            showToast(
              text: context.tr('removed_favorites'),
              state: ToastStates.success,
            );
          }
          if (state is AddPlanSuccessState) {
            showToast(
              text: context.tr('added_to_plan'),
              state: ToastStates.success,
            );
          }
        });
        ref.watch(tripsoProvider);
        final TripsoNotifier tripso = ref.watch(tripsoProvider.notifier);
        final bool isFav = tripso.wishList.any(
          (item) => item.wishListId == screenArgs.placeModel.pId,
        );
        final WeatherModel? weather = weatherState.weatherData;
        return Scaffold(
          appBar: AppBar(
            title: Text(screenArgs.cityModel.name),
            leading: IconButton(
              tooltip: context.tr('back'),
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                if (Navigator.canPop(context)) {
                  pop(context);
                }
                await flutterTts.pause();
              },
            ),
            actions: [
              IconButton(
                tooltip: context.tr('share_place'),
                onPressed: () => showTripsoShareCard(
                  context,
                  ShareCardData(
                    eyebrow: screenArgs.cityModel.name,
                    title: ArabicContent.placeName(
                      screenArgs.placeModel,
                      Localizations.localeOf(context).languageCode,
                    ),
                    subtitle: ArabicContent.displayHistory(
                      name: screenArgs.placeModel.name,
                      history: screenArgs.placeModel.history,
                      historyAr: screenArgs.placeModel.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).text,
                    meta: screenArgs.placeModel.address,
                    imageUrl: screenArgs.placeModel.image,
                    deepLink: TripsoDeepLink.place(
                      cityId: screenArgs.cityModel.cId,
                      placeId: screenArgs.placeModel.pId,
                    ),
                    fileStem: 'tripso-place-${screenArgs.placeModel.pId}',
                  ),
                ),
                icon: const Icon(Icons.ios_share_rounded),
              ),
              IconButton(
                tooltip: isFav
                    ? context.tr('remove_wishlist')
                    : context.tr('save_wishlist'),
                onPressed: () => _toggleWishlist(context, screenArgs),
                icon: TripsoIcon(TripsoIconName.heart, size: 22.sp),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20.r),
                  child: AtlasNetworkImage(
                    imageUrl: screenArgs.placeModel.image,
                    height: 200.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                SizedBox(height: 18.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        ArabicContent.placeName(
                          screenArgs.placeModel,
                          Localizations.localeOf(context).languageCode,
                        ),
                        style: GoogleFonts.outfit(
                          fontSize: 28.sp,
                          height: 1.12,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (screenArgs.placeModel.rate.trim().isNotEmpty) ...[
                      SizedBox(width: 12.w),
                      Theme(
                        data: theme.copyWith(
                          colorScheme: theme.colorScheme.copyWith(
                            primary: theme.colorScheme.tertiary,
                          ),
                        ),
                        child: StampBadge(
                          text: '★\n${screenArgs.placeModel.rate}',
                          size: 74,
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 14.h),
                _Chip(
                  icon: TripsoIconName.clock,
                  label: isClosedToday
                      ? context.tr('closed_today')
                      : context.tr('today_hours', {
                          'hours': bidiIsolateHours(todayHours),
                        }),
                  color: isClosedToday
                      ? theme.colorScheme.error
                      : theme.colorScheme.secondary,
                ),
                SizedBox(height: 20.h),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => speak(
                          ArabicContent.displayHistory(
                            name: screenArgs.placeModel.name,
                            history: screenArgs.placeModel.history,
                            historyAr: screenArgs.placeModel.historyAr,
                            languageCode: Localizations.localeOf(context)
                                .languageCode,
                          ).text,
                        ),
                        icon: TripsoIcon(TripsoIconName.listen, size: 18.sp),
                        label: Text(context.tr('listen')),
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size(0, 48.h),
                          elevation: 0,
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: TripColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          MapUtils.urlLauncher(
                            Uri.parse(screenArgs.placeModel.location.trim()),
                          );
                        },
                        icon: TripsoIcon(TripsoIconName.near, size: 18.sp),
                        label: Text(context.tr('map_label')),
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(0, 48.h),
                          foregroundColor: theme.colorScheme.secondary,
                          side: BorderSide(color: theme.dividerColor, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                SectionHeader(title: context.tr('field_notes')),
                SizedBox(height: 10.h),
                Text(
                  ArabicContent.displayHistory(
                    name: screenArgs.placeModel.name,
                    history: screenArgs.placeModel.history,
                    historyAr: screenArgs.placeModel.historyAr,
                    languageCode: Localizations.localeOf(context).languageCode,
                  ).text,
                  textDirection: copyDirection(
                    ArabicContent.displayHistory(
                      name: screenArgs.placeModel.name,
                      history: screenArgs.placeModel.history,
                      historyAr: screenArgs.placeModel.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).text,
                  ),
                  maxLines: _aboutExpanded ? null : 5,
                  overflow: _aboutExpanded
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _aboutExpanded = !_aboutExpanded;
                    });
                  },
                  child: Text(
                    _aboutExpanded
                        ? context.tr('show_less')
                        : context.tr('read_more'),
                  ),
                ),
                Text(
                  ContentTrust.verifiedDateLabel(
                            screenArgs.placeModel.verifiedAt,
                          ) !=
                          null
                      ? '${context.tr('info_verified', {'date': ContentTrust.verifiedDateLabel(screenArgs.placeModel.verifiedAt)!})}'
                            '${screenArgs.placeModel.source != null ? ' · ${screenArgs.placeModel.source}' : ''}'
                      : context.tr('info_not_verified_yet'),
                  style: GoogleFonts.outfit(
                    fontSize: 12.sp,
                    fontStyle: FontStyle.italic,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (ContentTrust.photoAttribution(
                      imageUrl: screenArgs.placeModel.image,
                      author: screenArgs.placeModel.imageAuthor,
                      license: screenArgs.placeModel.license,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ) !=
                    null)
                  Text(
                    ContentTrust.photoAttribution(
                      imageUrl: screenArgs.placeModel.image,
                      author: screenArgs.placeModel.imageAuthor,
                      license: screenArgs.placeModel.license,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    )!,
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: () => _reportWrongInfo(context, screenArgs),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(context.tr('report_wrong_info')),
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                  ),
                ),
                if (ArabicContent.displayHistory(
                      name: screenArgs.placeModel.name,
                      history: screenArgs.placeModel.history,
                      historyAr: screenArgs.placeModel.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).attribution !=
                    null)
                  Text(
                    ArabicContent.displayHistory(
                      name: screenArgs.placeModel.name,
                      history: screenArgs.placeModel.history,
                      historyAr: screenArgs.placeModel.historyAr,
                      languageCode: Localizations.localeOf(context)
                          .languageCode,
                    ).attribution!,
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 20.sp,
                      color: theme.colorScheme.secondary,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        screenArgs.placeModel.address.trim(),
                        textDirection: copyDirection(
                          screenArgs.placeModel.address,
                        ),
                        style: GoogleFonts.outfit(fontSize: 14.sp),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                TicketCard(
                  route: MonoData(screenArgs.placeModel.pId),
                  title: Text(context.tr('admission')),
                  subtitle: _AdmissionPrices(
                    prices: TicketCatalog.forPlace(screenArgs.placeModel),
                    legacyTickets: screenArgs.placeModel.tickets,
                  ),
                ),
                SizedBox(height: 24.h),
                SectionHeader(title: context.tr('weather_title')),
                SizedBox(height: 12.h),
                WeatherStrip(
                  days: weather == null
                      ? const <WeatherModel>[]
                      : <WeatherModel>[weather],
                ),
                SizedBox(height: 24.h),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  leading: TripsoIcon(TripsoIconName.clock, size: 20.sp),
                  title: Text(
                    context.tr('opening_hours'),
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
                    onPressed: () => _showDayPicker(context, screenArgs),
                    icon: TripsoIcon(TripsoIconName.cal, size: 18.sp),
                    label: Text(context.tr('add_to_trip')),
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(0, 48.h),
                      elevation: 0,
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: TripColors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _openingHoursRows(BuildContext context, List<String> timeOfDay) {
    final List<String> days = <String>[
      for (int i = 0; i < 7; i++) localizedWeekdaySaturdayFirst(i),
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
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  hours,
                  textDirection: TextDirection.ltr,
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                  ),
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
  const _Chip({required this.icon, required this.label, required this.color});

  final TripsoIconName icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8).r,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(999).r,
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TripsoIcon(icon, size: 19.sp),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ticket categories (Egyptian / foreigner / student) from an official
/// source with provenance, or an honest unavailable state. The legacy
/// free-form ticket string is only shown when no official categories
/// are verified, and never dressed up as official.
class _AdmissionPrices extends StatelessWidget {
  const _AdmissionPrices({required this.prices, required this.legacyTickets});

  final TicketPriceCategories? prices;
  final String legacyTickets;

  String _format(num? value, String currency, BuildContext context) {
    if (value == null) {
      return Localizations.localeOf(context).languageCode == 'ar'
          ? 'غير متاح'
          : 'Unavailable';
    }
    final text = value % 1 == 0 ? '${value.toInt()}' : '$value';
    return '$text $currency';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final p = prices;
    if (p == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('ticket_unavailable')),
          if (legacyTickets.trim().isNotEmpty) ...[
            SizedBox(height: 6.h),
            Text(
              legacyTickets.trim(),
              style: GoogleFonts.outfit(
                fontSize: 16.sp,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ],
      );
    }
    final rows = <(String, num?)>[
      (context.tr('ticket_egyptian'), p.egyptian),
      (context.tr('ticket_egyptian_student'), p.egyptianStudent),
      (context.tr('ticket_foreigner'), p.foreigner),
      (context.tr('ticket_foreigner_student'), p.foreignerStudent),
    ];
    final verified = p.verifiedAt == null
        ? ''
        : ' · ${p.verifiedAt!.year}-${p.verifiedAt!.month.toString().padLeft(2, '0')}-${p.verifiedAt!.day.toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 3.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(label)),
                Text(
                  _format(value, p.currency, context),
                  style: GoogleFonts.outfit(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w600,
                    color: value == null
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        if (p.note != null) ...[SizedBox(height: 6.h), Text(p.note!)],
        SizedBox(height: 8.h),
        Text(
          '${ar ? 'المصدر' : 'Source'}: ${p.sourceName}$verified',
          style: GoogleFonts.outfit(
            fontSize: 12.sp,
            fontStyle: FontStyle.italic,
          ),
        ),
        Text(
          context.tr('ticket_check_official'),
          style: GoogleFonts.outfit(fontSize: 12.sp),
        ),
        if (p.sourceUrl != null)
          TextButton(
            onPressed: () => launchUrl(
              Uri.parse(p.sourceUrl!),
              mode: LaunchMode.externalApplication,
            ),
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(ar ? 'المصدر الرسمي' : 'Official source'),
          ),
      ],
    );
  }
}
