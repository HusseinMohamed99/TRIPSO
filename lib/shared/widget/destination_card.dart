import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/provider/weather_provider.dart';
import 'package:tripso/shared/service/weather_service.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Minimal stand-ins used only because [ScreenArgs] requires non-null
/// [PlaceModel]/[BestPLanModel]. The app's real data comes from the cubit;
/// these are never shown as content — they just keep navigation from
/// crashing when a screen is opened before the cubit has loaded a place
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

CityModel fallbackCityModel({String name = '', String image = ''}) => CityModel(
  name: name,
  cId: '',
  image: image,
  history: '',
  country: '',
  isPopular: false,
);

/// The exact city-tap sequence from the old `grid_city_items.dart`:
/// load the city's data into the cubit, navigate to [CityDetailsScreen], then
/// fetch the weather in the background and push it into [WeatherProvider].
/// Used by [DestinationCard], the Home hero and the Explore "Surprise me"
/// button so every city entry behaves identically.
Future<void> openCityDetails(
  BuildContext context,
  CityModel city, {
  PlaceModel? placeModel,
  BestPLanModel? bestPLanModel,
}) async {
  final cubit = TripsoCubit.get(context);

  // Synchronous cubit calls first, before any await.
  cubit.getUserData();
  cubit.getDataPlaces(city.cId);
  cubit.getPopularPlace(city.cId);
  cubit.getDataForCity(city.cId);
  cubit.getAllBestPlan(city.cId);

  navigateTo(
    context,
    routeName: CityDetailsScreen.routeName,
    arguments: ScreenArgs(
      cityModel: city,
      placeModel: placeModel ?? cubit.placeModel ?? fallbackPlaceModel(),
      bestPLanModel:
          bestPLanModel ?? cubit.bestPLanModel ?? fallbackBestPlanModel(),
    ),
  );

  debugPrint('City ID = ${city.cId}');

  // Weather loads in the background, after navigation.
  final weatherProvider = Provider.of<WeatherProvider>(context, listen: false);
  weatherProvider.beginLoading(city.name);
  try {
    final weather = await WeatherService().getWeather(cityName: city.name);
    if (!context.mounted || weatherProvider.cityName != city.name) return;
    weatherProvider.weatherData = weather;
  } on WeatherException catch (error) {
    weatherProvider.finishWithoutWeather(city.name);
    debugPrint('City weather unavailable: $error');
  }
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
    final cubit = TripsoCubit.get(context);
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
              placeModel: cubit.placeModel,
              bestPLanModel: cubit.bestPLanModel,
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
                    CustomPaint(
                      painter: _DestinationScenePainter(
                        city: city.name.toLowerCase(),
                        paper: theme.scaffoldBackgroundColor,
                        ink: theme.colorScheme.onSurface,
                        blue: theme.colorScheme.secondary,
                        red: theme.colorScheme.primary,
                        brass: theme.colorScheme.tertiary,
                        divider: theme.dividerColor,
                      ),
                    ),
                    if (isHero)
                      Positioned(
                        right: 12.w,
                        bottom: 12.h,
                        child: const StampBadge(
                          text: 'DESTINATION\nOF THE DAY',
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
                          child: MonoData('${temperature!.round()}°C'),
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
                      city.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSerifDisplay(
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
                                ? city.country
                                : '${city.country}, $placesCount places',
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
                            'Explore',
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
}

/// Subject-specific ink sketches for the preview's cities; other destinations
/// use an abstract route drawing rather than inventing a local landmark.
class _DestinationScenePainter extends CustomPainter {
  const _DestinationScenePainter({
    required this.city,
    required this.paper,
    required this.ink,
    required this.blue,
    required this.red,
    required this.brass,
    required this.divider,
  });
  final String city;
  final Color paper, ink, blue, red, brass, divider;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(paper, BlendMode.src);
    canvas.save();
    canvas.scale(size.width / 320, size.height / 150);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final fill = Paint()..color = ink;
    if (city == 'luxor') {
      canvas.drawCircle(const Offset(235, 32), 18, Paint()..color = brass);
      canvas.drawRect(const Rect.fromLTWH(30, 42, 110, 8), fill);
      for (double x = 38; x < 132; x += 23) {
        canvas.drawRect(Rect.fromLTWH(x, 50, 10, 64), fill);
      }
      canvas.drawRect(const Rect.fromLTWH(30, 114, 110, 6), fill);
      canvas.drawPath(
        Path()
          ..moveTo(186, 122)
          ..lineTo(186, 82)
          ..lineTo(218, 122)
          ..close(),
        Paint()..color = red,
      );
      canvas.drawPath(
        Path()
          ..moveTo(177, 125)
          ..lineTo(226, 125)
          ..lineTo(216, 134)
          ..lineTo(187, 134)
          ..close(),
        fill,
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, 142)
          ..quadraticBezierTo(70, 134, 150, 141)
          ..quadraticBezierTo(235, 147, 320, 138),
        line..color = blue,
      );
    } else if (city == 'cairo' || city == 'giza') {
      canvas.drawCircle(const Offset(235, 30), 15, Paint()..color = brass);
      canvas.drawPath(
        Path()
          ..moveTo(20, 124)
          ..lineTo(85, 35)
          ..lineTo(150, 124)
          ..close(),
        fill,
      );
      canvas.drawPath(
        Path()
          ..moveTo(110, 124)
          ..lineTo(160, 58)
          ..lineTo(210, 124)
          ..close(),
        line,
      );
      canvas.drawLine(const Offset(0, 130), const Offset(320, 130), line);
    } else if (city == 'paris') {
      canvas.drawPath(
        Path()
          ..moveTo(120, 18)
          ..lineTo(82, 131)
          ..moveTo(120, 18)
          ..lineTo(158, 131)
          ..moveTo(95, 91)
          ..lineTo(145, 91)
          ..moveTo(106, 61)
          ..lineTo(134, 61)
          ..moveTo(73, 131)
          ..lineTo(168, 131),
        line,
      );
      canvas.drawCircle(const Offset(120, 16), 3, Paint()..color = red);
    } else if (city == 'rome') {
      canvas.drawRect(const Rect.fromLTWH(24, 35, 160, 8), fill);
      for (double x = 32; x < 180; x += 48) {
        canvas.drawPath(
          Path()
            ..moveTo(x, 124)
            ..lineTo(x, 75)
            ..arcToPoint(Offset(x + 32, 75), radius: const Radius.circular(16))
            ..lineTo(x + 32, 124),
          line,
        );
      }
      canvas.drawLine(const Offset(18, 126), const Offset(191, 126), line);
    } else {
      final contour = Paint()
        ..color = divider
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      for (double y = 15; y < 150; y += 28) {
        canvas.drawPath(
          Path()
            ..moveTo(0, y)
            ..cubicTo(65, y - 30, 130, y + 45, 200, y)
            ..quadraticBezierTo(255, y - 30, 320, y + 8),
          contour,
        );
      }
      final route = Path()
        ..moveTo(32, 112)
        ..cubicTo(78, 128, 68, 36, 128, 46)
        ..quadraticBezierTo(172, 52, 198, 25);
      final routePaint = Paint()
        ..color = blue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final metric in route.computeMetrics()) {
        for (double x = 0; x < metric.length; x += 12) {
          canvas.drawPath(
            metric.extractPath(x, (x + 6).clamp(0, metric.length)),
            routePaint,
          );
        }
      }
      canvas.drawCircle(const Offset(32, 112), 4, Paint()..color = red);
      canvas.drawCircle(const Offset(198, 25), 4, Paint()..color = brass);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DestinationScenePainter old) =>
      city != old.city ||
      paper != old.paper ||
      ink != old.ink ||
      blue != old.blue ||
      red != old.red ||
      brass != old.brass ||
      divider != old.divider;
}
