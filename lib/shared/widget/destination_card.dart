import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter/material.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';
import 'package:google_fonts/google_fonts.dart';

/// Minimal stand-ins used only because [ScreenArgs] requires non-null
/// [PlaceModel]/[BestPLanModel]. The app's real data comes from the notifier;
/// these are never shown as content — they just keep navigation from
/// crashing when a screen is opened before the notifier has loaded a place
/// or a best plan for the city.
PlaceModel fallbackPlaceModel({String name = '', String image = ''}) =>
    PlaceModel(
      name: name,
      history: '',
      timeOfDay: const <String>[],
      image: image,
      location: '',
      tickets: '',
      pId: '',
      isPopular: false,
      address: '',
      rate: '',
    );

BestPLanModel fallbackBestPlanModel({String city = '', String country = ''}) =>
    BestPLanModel(city: city, country: country, name: '', pId: '', days: null);

CityModel fallbackCityModel({
  String name = '',
  String image = '',
  String cId = '',
}) => CityModel(
  name: name,
  cId: cId,
  image: image,
  history: '',
  country: '',
  isPopular: false,
);

/// The exact city-tap sequence from the old `grid_city_items.dart`:
/// load the city's data into the notifier, navigate to [CityDetailsScreen], then
/// fetch the weather in the background and push it into [weatherProvider].
/// Used by [DestinationCard], the Home hero and the Explore "Surprise me"
/// button so every city entry behaves identically.
Future<void> openCityDetails(
  BuildContext context,
  CityModel city, {
  PlaceModel? placeModel,
  BestPLanModel? bestPLanModel,
}) {
  final tripsoContainer = ProviderScope.containerOf(context);
  final tripso = tripsoContainer.read(tripsoProvider.notifier);

  // Synchronous tripso calls first, before any await.
  tripso.getUserData();
  tripso.getDataPlaces(city.cId);
  tripso.getPopularPlace(city.cId);
  tripso.getDataForCity(city.cId);
  tripso.getAllBestPlan(city.cId);

  return pushCityDetails(
    Navigator.of(context),
    ScreenArgs(
      cityModel: city,
      placeModel: placeModel ?? tripso.placeModel ?? fallbackPlaceModel(),
      bestPLanModel:
          bestPLanModel ?? tripso.bestPLanModel ?? fallbackBestPlanModel(),
    ),
  );
}

/// Share the same navigation and forecast request for taps and incoming links.
Future<void> pushCityDetails(NavigatorState navigator, ScreenArgs args) {
  final container = ProviderScope.containerOf(navigator.context, listen: false);
  navigator.pushNamed(CityDetailsScreen.routeName, arguments: args);
  return container.read(weatherProvider.notifier).loadCity(args.cityModel.name);
}

/// A destination sheet: full-bleed ink drawing, readable paper footer and data.
/// The existing constructor and city-navigation sequence remain unchanged.
class DestinationCard extends StatelessWidget {
  const DestinationCard({
    super.key,
    required this.city,
    this.placesCount,
    this.temperature,
    this.height,
    this.isHero = false,
    this.onTap,
  });

  final CityModel city;
  final int? placesCount;
  final double? temperature;
  final double? height;
  final bool isHero;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tripso = ProviderScope.containerOf(context)
        .read(tripsoProvider.notifier);
    if (isHero) return _buildHero(context, tripso);
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(20.r);
    return SizedBox(
      height: height ?? (isHero ? 260.h : 190.h),
      child: InkWell(
        borderRadius: radius,
        onTap:
            onTap ??
            () => openCityDetails(
              context,
              city,
              placeModel: tripso.placeModel,
              bestPLanModel: tripso.bestPLanModel,
            ),
        child: Card(
          margin: EdgeInsets.zero,
          color: theme.cardColor,
          clipBehavior: Clip.antiAlias,
          elevation: isHero ? 2 : 0,
          shadowColor: theme.dividerColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: theme.dividerColor, width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AtlasNetworkImage(imageUrl: city.image, fit: BoxFit.cover),
                    if (isHero)
                      Positioned(
                        right: 12.w,
                        bottom: 12.h,
                        child: StampBadge(
                          text: context.tr('day_stamp'),
                          size: 120,
                        ),
                      ),
                    if (temperature != null)
                      Positioned(
                        top: 10.h,
                        right: 10.w,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            border: Border.all(
                              color: theme.dividerColor,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(999.r),
                          ),
                          child: MonoData(
                            '${temperature!.round()}${context.tr('celsius')}',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ArabicContent.cityName(
                        city,
                        Localizations.localeOf(context).languageCode,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: isHero ? 22.sp : 18.sp,
                        height: 1.12,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            placesCount == null
                                ? context.countryLabel(city.country)
                                : context.tr('place_count', {
                                    'country': context.countryLabel(
                                      city.country,
                                    ),
                                    'n': '$placesCount',
                                  }),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (placesCount == null) ...[
                          SizedBox(width: 6.w),
                          Text(
                            context.tr('explore'),
                            style: GoogleFonts.outfit(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ],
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

  /// Photo hero (preview steps 5/14 «وجهة اليوم»): the real catalogue
  /// city photo full-bleed, readable ink gradient, name + country on
  /// the photo, temperature chip when real weather exists. No photo
  /// (rights gate / missing) = cobalt identity state with the route
  /// motif, never a red X and never an invented image or rating.
  Widget _buildHero(BuildContext context, TripsoNotifier tripso) {
    final ar = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final hasPhoto = city.image.trim().startsWith('https://');
    return SizedBox(
      height: height ?? 210.h,
      child: Material(
        borderRadius: BorderRadius.circular(28.r),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap:
              onTap ??
              () => openCityDetails(
                context,
                city,
                placeModel: tripso.placeModel,
                bestPLanModel: tripso.bestPLanModel,
              ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasPhoto)
                AtlasNetworkImage(imageUrl: city.image, fit: BoxFit.cover)
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [TripColors.cobalt, TripColors.cobaltDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Center(
                    child: TripsoIcon(TripsoIconName.route, size: 72),
                  ),
                ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x140B1E3A), Color(0xD10B1E3A)],
                    stops: [0.38, 1],
                  ),
                ),
              ),
              // Preview scene overlay: white dotted route rising to a
              // coral pin. Geography — physical direction, never
              // mirrored with language (DESIGN.md §8).
              const Positioned.fill(
                child: CustomPaint(painter: _HeroRoutePainter()),
              ),
              PositionedDirectional(
                start: 16.w,
                top: 14.h,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: TripColors.sunny,
                    borderRadius: BorderRadius.circular(999.r),
                  ),
                  child: Text(
                    context.tr('day_destination'),
                    style: GoogleFonts.outfit(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: TripColors.ink,
                    ),
                  ),
                ),
              ),
              if (temperature != null)
                PositionedDirectional(
                  end: 16.w,
                  top: 14.h,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xE6FFFFFF),
                      borderRadius: BorderRadius.circular(999.r),
                    ),
                    child: Text(
                      '${temperature!.round()}${context.tr('celsius')}',
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w800,
                        color: TripColors.ink,
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                start: 18.w,
                end: 18.w,
                bottom: 16.h,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ArabicContent.cityName(city, ar ? 'ar' : 'en'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 28.sp,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            color: Color(0x730B1E3A),
                            blurRadius: 10,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      placesCount == null
                          ? context.countryLabel(city.country)
                          : context.tr('place_count', {
                              'country': context.countryLabel(city.country),
                              'n': '$placesCount',
                            }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFE3EBFF),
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

/// White dotted route + coral pin over the hero photo (preview steps
/// 5/14). Physical coordinates only: the pin stays top-right in both
/// Arabic and English (DESIGN.md §8 — geography never mirrors).
class _HeroRoutePainter extends CustomPainter {
  const _HeroRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(size.width * 0.06, size.height * 0.62);
    final pinTip = Offset(size.width * 0.94, size.height * 0.30);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.32,
        size.height * 0.34,
        size.width * 0.55,
        size.height * 0.72,
        pinTip.dx,
        pinTip.dy,
      );
    final dots = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, (d + 1).clamp(0, metric.length)),
          dots,
        );
        d += 11;
      }
    }
    canvas.drawCircle(start, 6, Paint()..color = Colors.white);
    // Coral pin drop above the route end, white core.
    final pinCenter = Offset(pinTip.dx, pinTip.dy - 13);
    final pin = Path()
      ..moveTo(pinTip.dx, pinTip.dy)
      ..quadraticBezierTo(
        pinCenter.dx - 11,
        pinCenter.dy + 4,
        pinCenter.dx - 11,
        pinCenter.dy,
      )
      ..arcToPoint(
        Offset(pinCenter.dx + 11, pinCenter.dy),
        radius: const Radius.circular(11),
      )
      ..quadraticBezierTo(
        pinCenter.dx + 11,
        pinCenter.dy + 4,
        pinTip.dx,
        pinTip.dy,
      )
      ..close();
    canvas.drawPath(pin, Paint()..color = TripColors.coral);
    canvas.drawCircle(pinCenter, 4.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_HeroRoutePainter old) => false;
}
