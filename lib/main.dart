import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tripso/firebase_options.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/mobile/screens/historical_city/historical_city.dart';
import 'package:tripso/mobile/screens/guided_tour/guided_tour_screen.dart';
import 'package:tripso/mobile/screens/landmark_lens/landmark_lens_screen.dart';
import 'package:tripso/mobile/screens/passport/passport_screen.dart';
import 'package:tripso/mobile/screens/plan_ideas/plan_ideas_screen.dart';
import 'package:tripso/mobile/screens/trip_mode/trip_mode_screen.dart';
import 'package:tripso/mobile/screens/near_me/near_me_screen.dart';
import 'package:tripso/mobile/screens/weekend/weekend_screen.dart';
import 'package:tripso/mobile/screens/city_map/city_map_screen.dart';
import 'package:tripso/mobile/screens/offline_packs/offline_packs_screen.dart';
import 'package:tripso/mobile/screens/trip_tools/trip_tools_screen.dart';
import 'package:tripso/mobile/screens/journal/journal_screen.dart';
import 'package:tripso/mobile/screens/story_trails/story_trails_screen.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/on_boarding_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/mobile/screens/password/forget_password_screen.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/plans/create_customize_plan.dart';
import 'package:tripso/mobile/screens/plans/my_plans.dart';
import 'package:tripso/mobile/screens/plans/planner_screen.dart';
import 'package:tripso/mobile/screens/plans/pick_plan.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/plans/shared_plans_screen.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/mobile/screens/profile/backup_screen.dart';
import 'package:tripso/mobile/screens/profile/my_profile.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/mobile/screens/sights/popular_sights.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/mobile/screens/sights/sights_screen.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/mobile/screens/splash/splash_screen.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/remote_config_service.dart';
import 'package:tripso/shared/services/auth_identity.dart';
import 'package:tripso/shared/services/backup_background.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/sentry_service.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/theme_mode.dart';
import 'package:tripso/shared/widget/atlas_widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ScreenUtil.ensureScreenSize();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Offline: Firestore cache serves cities/places/plans without network;
  // the app shows cached data honestly rather than blank screens.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await CacheHelper.init();
  CacheHelper.onBackupDataChanged = BackupBackground.scheduleRetry;
  unawaited(BackupBackground.initialize());

  await loadThemeMode();
  await loadAppLocale();

  await reconcileAuthIdentity();

  if (kDebugMode) {
    print(uId);
  }

  // Remote Config never blocks startup; defaults apply on failure.
  await RemoteConfigService.instance.init();

  Future<void> launchApp() async {
    // App-scoped container, mirroring the old root BlocProvider: the
    // notifier is created once here and the initial user/city loads run
    // immediately, before the first frame.
    final container = ProviderContainer();
    container.read(tripsoProvider.notifier)
      ..getUserData()
      ..getCityData();
    runApp(
      UncontrolledProviderScope(container: container, child: const MyApp()),
    );
  }

  await SentryService.init(appRunner: launchApp);
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  String? _lastHandledLink;
  DateTime? _lastHandledAt;

  @override
  void initState() {
    super.initState();
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) => _handleDeepLink(uri),
      onError: (_) {},
    );
    unawaited(_handleInitialLink());
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleInitialLink() async {
    try {
      final uri = await _appLinks.getInitialLink();
      if (uri != null) {
        // Let the two-second splash finish so it cannot replace the
        // destination the user explicitly opened.
        await Future<void>.delayed(const Duration(milliseconds: 2300));
        await _handleDeepLink(uri);
      }
    } catch (_) {
      // A malformed or unavailable launch link must never block startup.
    }
  }

  Future<void> _handleDeepLink(Uri uri) async {
    final target = TripsoDeepLink.parse(uri);
    if (target == null || target.kind == DeepLinkKind.home) return;
    final now = DateTime.now();
    if (_lastHandledLink == uri.toString() &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(seconds: 3)) {
      return;
    }
    _lastHandledLink = uri.toString();
    _lastHandledAt = now;

    // The navigator is created by MaterialApp below; on a cold start a
    // link can arrive one frame before it exists.
    for (var attempt = 0; attempt < 50; attempt++) {
      if (_navigatorKey.currentState != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    final navigator = _navigatorKey.currentState;
    if (navigator == null || !mounted) return;
    final tripso = ref.read(tripsoProvider.notifier);

    switch (target.kind) {
      case DeepLinkKind.passport:
        navigator.pushNamed(PassportScreen.routeName);
      case DeepLinkKind.plans:
        navigator.pushNamed(MyPlansScreen.routeName);
      case DeepLinkKind.city:
        final city = await tripso.resolveDeepLinkCity(target.cityId!);
        if (!mounted || city == null) return;
        navigator.pushNamed(
          CityDetailsScreen.routeName,
          arguments: ScreenArgs(
            cityModel: city,
            placeModel: tripso.placeModel ?? _emptyPlace(city.cId),
            bestPLanModel: _emptyBestPlan(city.name, city.country),
          ),
        );
      case DeepLinkKind.place:
        final city = await tripso.resolveDeepLinkCity(target.cityId!);
        if (!mounted || city == null) return;
        final place = await tripso.resolveDeepLinkPlace(
          cityId: target.cityId!,
          placeId: target.placeId!,
        );
        if (!mounted || place == null) return;
        navigator.pushNamed(
          SightDetailsScreen.routeName,
          arguments: ScreenArgs(
            cityModel: city,
            placeModel: place,
            bestPLanModel: _emptyBestPlan(city.name, city.country),
          ),
        );
      case DeepLinkKind.home:
        return;
    }
  }

  BestPLanModel _emptyBestPlan(String city, String country) => BestPLanModel(
    city: city,
    country: country,
    name: '',
    pId: '',
    days: const [],
  );

  // ScreenArgs requires a place even for a city-only link. This empty
  // stand-in is never rendered by CityDetailsScreen.
  PlaceModel _emptyPlace(String cityId) => PlaceModel(
    name: '',
    history: '',
    timeOfDay: const [],
    image: '',
    location: '',
    tickets: '',
    pId: '',
    isPopular: false,
    address: '',
    rate: '',
  );

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole app on every tripso state change, exactly as
    // the old root BlocConsumer did (maintenance gate + orientation are
    // re-evaluated per state).
    return Consumer(
      builder: (context, ref, child) {
        ref.watch(tripsoProvider);
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        if (RemoteConfigService.instance.maintenanceMode) {
          return const MaintenanceScreen();
        }
        return ScreenUtilInit(
          designSize: const Size(360, 690),
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                // Respect system font scaling, clamped so fixed-height
                // Atlas layouts stay safe at very large settings.
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(minScaleFactor: 0.8, maxScaleFactor: 1.6),
              ),
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: appThemeMode,
                builder: (context, mode, _) {
                  return ValueListenableBuilder<Locale>(
                    valueListenable: appLocale,
                    builder: (context, locale, _) {
                      return MaterialApp(
                        navigatorKey: _navigatorKey,
                        locale: locale,
                        supportedLocales: supportedLocales,
                        localizationsDelegates: const [
                          GlobalMaterialLocalizations.delegate,
                          GlobalWidgetsLocalizations.delegate,
                          GlobalCupertinoLocalizations.delegate,
                        ],
                        debugShowCheckedModeBanner: false,
                        theme: ThemeApp.lightTheme,
                        darkTheme: ThemeApp.darkTheme,
                        themeMode: mode,
                        routes: {
                          PrefScreen.routeName: (_) => const PrefScreen(),
                          OnBoard.routeName: (_) => const OnBoard(),
                          SplashScreen.routeName: (_) => const SplashScreen(),
                          CitiesScreen.routeName: (_) => const CitiesScreen(),
                          HomeLayout.routeName: (_) => const HomeLayout(),
                          CityDetailsScreen.routeName: (_) =>
                              const CityDetailsScreen(),
                          SignInScreen.routeName: (_) => const SignInScreen(),
                          SignUpScreen.routeName: (_) => const SignUpScreen(),
                          ForgotPassword.routeName: (_) =>
                              const ForgotPassword(),
                          UpdatePassword.routeName: (_) =>
                              const UpdatePassword(),
                          SearchScreen.routeName: (_) => const SearchScreen(),
                          LandmarkLensScreen.routeName: (_) =>
                              const LandmarkLensScreen(),
                          PassportScreen.routeName: (_) =>
                              const PassportScreen(),
                          PlanIdeasScreen.routeName: (_) =>
                              const PlanIdeasScreen(),
                          GuidedTourScreen.routeName: (_) =>
                              const GuidedTourScreen(),
                          TripModeScreen.routeName: (_) =>
                              const TripModeScreen(),
                          NearMeScreen.routeName: (_) => const NearMeScreen(),
                          WeekendScreen.routeName: (_) => const WeekendScreen(),
                          CityMapScreen.routeName: (_) => const CityMapScreen(),
                          OfflinePacksScreen.routeName: (_) =>
                              const OfflinePacksScreen(),
                          TripToolsScreen.routeName: (_) =>
                              const TripToolsScreen(),
                          JournalScreen.routeName: (_) => const JournalScreen(),
                          StoryTrailsScreen.routeName: (_) =>
                              const StoryTrailsScreen(),
                          MyProfileScreen.routeName: (_) =>
                              const MyProfileScreen(),
                          BackupScreen.routeName: (_) => const BackupScreen(),
                          WishListScreen.routeName: (_) =>
                              const WishListScreen(),
                          'ExploreScreen': (_) => const CitiesScreen(),
                          MyPlansScreen.routeName: (_) => const MyPlansScreen(),
                          SharedPlansScreen.routeName: (_) =>
                              const SharedPlansScreen(),
                          PlannerScreen.routeName: (_) => const PlannerScreen(),
                          TopPlansScreen.routeName: (_) =>
                              const TopPlansScreen(),
                          HistoricalCity.routeName: (_) =>
                              const HistoricalCity(),
                          SightsScreen.routeName: (_) => const SightsScreen(),
                          SightDetailsScreen.routeName: (_) =>
                              const SightDetailsScreen(),
                          PopularSightsScreen.routeName: (_) =>
                              const PopularSightsScreen(),
                          EditProfile.routeName: (_) => EditProfile(),
                          PickPlans.routeName: (_) => const PickPlans(),
                          CreateCustomizePlan.routeName: (_) =>
                              const CreateCustomizePlan(),
                          SelectDateScreen.routeName: (_) =>
                              const SelectDateScreen(),
                        },
                        initialRoute: SplashScreen.routeName,
                        onUnknownRoute: (_) => MaterialPageRoute<void>(
                          settings: const RouteSettings(
                            name: SplashScreen.routeName,
                          ),
                          builder: (_) => const SplashScreen(),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The maintenance gate precedes the normal app's ScreenUtilInit.
    return ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (context, _) => ValueListenableBuilder<ThemeMode>(
        valueListenable: appThemeMode,
        builder: (context, mode, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeApp.lightTheme,
          darkTheme: ThemeApp.darkTheme,
          themeMode: mode,
          home: Builder(
            builder: (context) => Scaffold(
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(32.r),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CompassMark(size: 104),
                        SizedBox(height: 24.h),
                        SizedBox(width: 140.w, child: const RouteDivider()),
                        SizedBox(height: 24.h),
                        Text(
                          'TRIPSO is under maintenance',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          'We are improving your travel experience. '
                          'Please close the app and try again in a little while.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
