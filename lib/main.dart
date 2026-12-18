import 'dart:async';

import 'package:tripso/shared/services/startup_links.dart';
import 'package:tripso/shared/widget/destination_card.dart'
    show pushCityDetails;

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
import 'package:tripso/mobile/screens/profile/settings_screens.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/mobile/screens/sights/popular_sights.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/mobile/screens/sights/sights_screen.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/mobile/screens/splash/splash_screen.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/shared/components/show_toast.dart';
import 'package:tripso/shared/constants/constants.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/services/app_gate.dart';
import 'package:tripso/shared/services/remote_config_service.dart';
import 'package:tripso/shared/widget/app_gate_screens.dart';
import 'package:tripso/shared/services/auth_identity.dart';
import 'package:tripso/shared/services/backup_background.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/services/sentry_service.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:tripso/shared/services/analytics_service.dart';
import 'package:tripso/shared/services/crash_reporting.dart';
import 'package:tripso/shared/services/performance_service.dart';
import 'package:tripso/shared/services/push_service.dart';
import 'package:tripso/shared/services/seasonal_icon.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/theme_mode.dart';

void main() async {
  SentryService.ensureBinding();
  ScreenUtil.ensureScreenSize();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // App Check (approved by name 2026-12-18): monitor mode first.
  // Enforcement stays OFF in the Firebase console until verified on a
  // real device — see docs/APP_CHECK.md. Debug builds use the debug
  // provider so emulator runs keep working.
  if (!kIsWeb) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
  }
  CrashReporting.instance.install();
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(tripsoPushBackgroundHandler);
  }
  // Offline: Firestore cache serves cities/places/plans without network;
  // the app shows cached data honestly rather than blank screens.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    // Bounded offline cache (was unlimited): 100 MB is ample for the
    // catalogue + user plans and cannot eat the phone's storage.
    cacheSizeBytes: 100 * 1024 * 1024,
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
  unawaited(
    applySeasonalIcon(
      RemoteConfigService.instance.seasonal.effectiveIconVariant,
    ),
  );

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

  await PerformanceService.instance.measure(
    'app_startup',
    () => SentryService.init(appRunner: launchApp),
  );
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
  late final _startupLinks = StartupLinks(
    startRoutes: {CitiesScreen.routeName, PrefScreen.routeName},
    open: _handleDeepLink,
  );

  bool _optionalUpdateShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowOptionalUpdate();
      _deferredStartup();
    });
    _linkSubscription = _appLinks.uriLinkStream.listen(
      _startupLinks.receive,
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  /// Non-critical startup work runs after the first frame (link 3):
  /// analytics app_open, push tap routing, crash context.
  Future<void> _deferredStartup() async {
    final locale = appLocale.value.languageCode;
    unawaited(
      AnalyticsService.instance.appOpen(
        locale: locale,
        signedIn: uId != null && uId!.isNotEmpty,
      ),
    );
    unawaited(
      CrashReporting.instance.setContext(locale: locale, screen: 'splash'),
    );
    if (kIsWeb) return;
    try {
      FirebaseMessaging.onMessage.listen(presentForegroundPush);
      FirebaseMessaging.onMessageOpenedApp.listen(_openPush);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) _openPush(initial);
    } catch (_) {
      // Push is optional; the app never depends on it to start.
    }
  }

  void _openPush(RemoteMessage message) {
    final payload = PushPayload.parse(message.data);
    if (payload == null) return;
    unawaited(
      AnalyticsService.instance.log('push_open', {
        'locale': appLocale.value.languageCode,
        'kind': payload.kind,
      }),
    );
    _startupLinks.receive(
      Uri.parse('tripso://open').replace(
        queryParameters: switch (payload.target.kind) {
          DeepLinkKind.city => {'city': payload.target.cityId ?? ''},
          DeepLinkKind.place => {
            'city': payload.target.cityId ?? '',
            'place': payload.target.placeId ?? '',
          },
          DeepLinkKind.passport => {'open': 'passport'},
          DeepLinkKind.plans => {'open': 'plans'},
          DeepLinkKind.home => {'open': 'home'},
        },
      ),
    );
  }

  void _maybeShowOptionalUpdate() {
    if (_optionalUpdateShown || !mounted) return;
    final gate = RemoteConfigService.instance.gate;
    if (gate.state != AppGateState.optionalUpdate) return;
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    _optionalUpdateShown = true;
    showOptionalUpdatePrompt(
      context,
      updateUrl: gate.updateUrl,
      onLater: () => RemoteConfigService.instance.snoozeOptionalUpdate(),
    );
  }

  Future<void> _handleDeepLink(DeepLinkTarget target) async {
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
        await pushCityDetails(
          navigator,
          ScreenArgs(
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
        final gate = RemoteConfigService.instance.gate;
        if (gate.state == AppGateState.maintenance) {
          return _GateApp(
            child: MaintenanceGateScreen(
              message: RemoteConfigService.instance.maintenanceMessage,
              until: RemoteConfigService.instance.maintenanceUntil,
            ),
          );
        }
        if (gate.state == AppGateState.forcedUpdate) {
          return _GateApp(child: ForcedUpdateScreen(updateUrl: gate.updateUrl));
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
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(minScaleFactor: 0.8, maxScaleFactor: 1.6),
              ),
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: appThemeMode,
                builder: (context, mode, _) {
                  return ValueListenableBuilder<Locale>(
                    valueListenable: appLocale,
                    builder: (context, locale, _) {
                      return MaterialApp(
                        navigatorKey: _navigatorKey,
                        scaffoldMessengerKey: scaffoldMessengerKey,
                        navigatorObservers: [_startupLinks],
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
                        builder: (context, child) =>
                            AnnotatedRegion<SystemUiOverlayStyle>(
                              value:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? SystemUiOverlayStyle.light
                                  : SystemUiOverlayStyle.dark,
                              child: child!,
                            ),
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
                          SettingsScreen.routeName: (_) =>
                              const SettingsScreen(),
                          NotificationsScreen.routeName: (_) =>
                              const NotificationsScreen(),
                          FingerprintScreen.routeName: (_) =>
                              const FingerprintScreen(),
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

/// Locale/theme shell for the blocking gate screens, which render
/// before (and instead of) the normal app.
class _GateApp extends StatelessWidget {
  const _GateApp({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) => ValueListenableBuilder<Locale>(
        valueListenable: appLocale,
        builder: (context, locale, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeApp.lightTheme,
          darkTheme: ThemeApp.darkTheme,
          themeMode: mode,
          locale: locale,
          supportedLocales: supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: child,
        ),
      ),
    );
  }
}
