// Widget-rendered fidelity captures vs the approved 76-screen preview.
//
// NOT an emulator/device: renders real screens in the Flutter test
// renderer with seeded in-memory data, no Firebase/network. Run with:
//   CAPTURE_DIR=/abs/path flutter test test/fidelity_capture_test.dart
// Without CAPTURE_DIR the test is skipped (CI-safe).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/layout/layout.dart';
import 'package:tripso/mobile/screens/city/city_details_screen.dart';
import 'package:tripso/mobile/screens/city_map/city_map_screen.dart';
import 'package:tripso/mobile/screens/guided_tour/guided_tour_screen.dart';
import 'package:tripso/mobile/screens/historical_city/historical_city.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/journal/journal_screen.dart';
import 'package:tripso/mobile/screens/landmark_lens/landmark_lens_screen.dart';
import 'package:tripso/mobile/screens/near_me/near_me_screen.dart';
import 'package:tripso/mobile/screens/offline_packs/offline_packs_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/mobile/screens/passport/passport_screen.dart';
import 'package:tripso/mobile/screens/password/forget_password_screen.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/plan_ideas/plan_ideas_screen.dart';
import 'package:tripso/mobile/screens/plans/best_plan_details.dart';
import 'package:tripso/mobile/screens/plans/create_customize_plan.dart';
import 'package:tripso/mobile/screens/plans/my_plans.dart';
import 'package:tripso/mobile/screens/plans/planner_screen.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/plans/shared_plans_screen.dart';
import 'package:tripso/mobile/screens/plans/top_plans.dart';
import 'package:tripso/mobile/screens/profile/backup_screen.dart';
import 'package:tripso/mobile/screens/profile/edit_profile.dart';
import 'package:tripso/mobile/screens/profile/my_profile.dart';
import 'package:tripso/mobile/screens/profile/settings_screens.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/mobile/screens/sights/popular_sights.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/mobile/screens/sights/sights_screen.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/mobile/screens/splash/splash_screen.dart';
import 'package:tripso/mobile/screens/story_trails/story_trails_screen.dart';
import 'package:tripso/mobile/screens/trip_mode/trip_mode_screen.dart';
import 'package:tripso/mobile/screens/trip_tools/trip_tools_screen.dart';
import 'package:tripso/mobile/screens/weekend/weekend_screen.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/best_plan_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/app_gate_screens.dart';
import 'package:tripso/shared/widget/location_map_card.dart';
import 'package:tripso/shared/widget/occasion_banner.dart';
import 'package:tripso/shared/widget/share_card.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

import 'support/widget_fonts.dart';

final _cairo = CityModel(
  name: 'Cairo',
  cId: 'cairo',
  image: '',
  history: 'Ancient capital on the Nile.',
  country: 'Egypt',
  isPopular: true,
);
final _luxor = CityModel(
  name: 'Luxor',
  cId: 'luxor',
  image: '',
  history: 'Temples on the Nile.',
  country: 'Egypt',
  isPopular: true,
);
final _karnak = PlaceModel(
  name: 'Karnak Temple',
  pId: 'karnak',
  image: '',
  history: 'A vast temple complex.',
  location: 'Luxor',
  timeOfDay: const ['9-17'],
  tickets: '600 EGP',
  address: 'Karnak, Luxor',
  rate: '4.8',
  isPopular: true,
);
final _args = ScreenArgs(
  cityModel: _luxor,
  placeModel: _karnak,
  bestPLanModel: BestPLanModel(
    city: 'Luxor',
    country: 'Egypt',
    name: 'Luxor complete route',
    pId: 'best-luxor',
    days: const ['Karnak Temple'],
  ),
);

class _SeedNotifier extends TripsoNotifier {
  void seed({bool loaded = true, bool error = false, bool empty = false}) {
    city = empty ? [] : [_cairo, _luxor];
    cityPopular = empty ? [] : [_luxor];
    cityModel = _luxor;
    place = [_karnak];
    popularPlace = [_karnak];
    placesCityId = 'luxor';
    searchResults = [_karnak];
    userModel = UserModel(
      firstName: 'Hussein',
      lastName: 'Mohamed',
      email: 'traveller@example.com',
      phone: '',
    );
    wishList = empty
        ? []
        : [
            WishListModel(
              uId: 'u1',
              wishListCityID: 'luxor',
              wishListName: 'Karnak Temple',
              wishListImage: '',
              wishListHistory: 'A vast temple complex.',
              wishListLocation: 'Luxor',
              wishListTimeOfDay: const ['9-17'],
              wishListTickets: '600 EGP',
              wishListId: 'karnak',
              wishListAddress: 'Karnak, Luxor',
              wishListRate: '4.8',
              wishListIsPopular: true,
              isWishList: true,
            ),
          ];
    if (error) {
      publish(GetCityDataErrorState('offline'));
    } else if (loaded) {
      publish(GetCityDataSuccessState());
    } else {
      publish(GetCityDataLoadingState());
    }
  }

  @override
  Future<void> getCityData({bool forceRefresh = false}) async {}
  @override
  void getUserData() {}
  @override
  void getDataPlaces(String? cId) => placesCityId = cId;
  @override
  Future<void> getPopularPlace(String? cId) async {}
  @override
  void getDataForCity(String? cId) => cityModel = _luxor;
  @override
  void getAllBestPlan(String? cId) => bestPlansCityId = cId;
  @override
  void getWishListData(String? cId, String? uid) {}
  void getAllPlanData() {}
}

Future<void> _loadCaptureFonts() async {
  // Capture-only: real Arabic/Latin glyphs instead of test boxes.
  const scripts = [
    '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf',
    '/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf',
  ];
  for (final family in [
    'Outfit',
    'Outfit_regular',
    'Outfit_bold',
    'Outfit_extraBold',
    'Roboto',
    'Roboto_regular',
  ]) {
    final loader = FontLoader(family);
    for (final path in scripts) {
      final file = File(path);
      if (file.existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(file.readAsBytesSync())),
        );
      }
    }
    await loader.load();
  }
  // Material icons font ships with the SDK test assets.
  final iconFont = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconFont.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  final captureDir = Platform.environment['CAPTURE_DIR'];
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  testWidgets('fidelity captures (widget-rendered)', (tester) async {
    if (captureDir == null || captureDir.isEmpty) {
      markTestSkipped('CAPTURE_DIR not set');
      return;
    }
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => Directory.systemTemp.path,
        );
    await CacheHelper.init();
    await tester.runAsync(_loadCaptureFonts);
    Directory(captureDir).createSync(recursive: true);
    final log = StringBuffer();
    // True 390x844 logical: physical pixels = logical x DPR. (Was
    // 390x844 physical at DPR 2 = 195x422 logical, half-width shots
    // with phantom overflows.)
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> shoot(
      String name,
      Widget screen, {
      String locale = 'ar',
      bool dark = false,
      bool loaded = true,
      bool error = false,
      bool empty = false,
      Object? arguments,
      Future<void> Function(WidgetTester)? act,
    }) async {
      appLocale.value = Locale(locale);
      final notifier = _SeedNotifier();
      final container = ProviderContainer(
        overrides: [tripsoProvider.overrideWith(() => notifier)],
      );
      container.read(tripsoProvider.notifier);
      notifier.seed(loaded: loaded, error: error, empty: empty);
      final boundaryKey = GlobalKey();
      Object? failure;
      try {
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 690),
            builder: (_, child) => UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: Locale(locale),
                supportedLocales: supportedLocales,
                localizationsDelegates: const [
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
                onGenerateRoute: (settings) => MaterialPageRoute(
                  settings: RouteSettings(
                    name: settings.name,
                    arguments: arguments,
                  ),
                  builder: (_) =>
                      RepaintBoundary(key: boundaryKey, child: screen),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        if (act != null) {
          await act(tester);
          await tester.pump(const Duration(milliseconds: 400));
        }
        failure = tester.takeException();
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$captureDir/$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      } catch (e) {
        failure = e;
      }
      log.writeln('$name exception=${failure ?? 'none'}');
      container.dispose();
      // Reset tree so timers/streams of one screen do not leak.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      tester.takeException();
    }

    // Start / branches (steps 2-13)
    await shoot('02-splash-ar-light', const SplashScreen());
    await shoot('03-onboarding1-ar-light', const PrefScreen());
    await shoot(
      '04-onboarding2-ar-light',
      const PrefScreen(),
      act: (t) async {
        final next = find.text('التالي');
        if (next.evaluate().isNotEmpty) {
          await t.tap(next.first);
          await t.pump(const Duration(milliseconds: 900));
        }
      },
    );
    await shoot('05-home-guest-ar-light', const HomeLayout());
    await shoot(
      '06-maintenance-ar-light',
      const MaintenanceGateScreen(onRetry: _noop),
    );
    await shoot(
      '06b-forced-update-ar-light',
      const ForcedUpdateScreen(updateUrl: 'https://example.com'),
    );
    await shoot('07-signin-ar-light', const SignInScreen());
    await shoot('08-signup-ar-light', const SignUpScreen());
    await shoot('09-forgot-ar-light', const ForgotPassword());
    await shoot(
      '12-location-card-ar-light',
      const Scaffold(body: SafeArea(child: LocationMapCard())),
    );
    // Home / discover (14-24)
    await shoot('14-home-ar-light', const HomeLayout());
    await shoot('15-home-loading-ar-light', const HomeLayout(), loaded: false);
    await shoot('16-home-error-ar-light', const HomeLayout(), error: true);
    await shoot('18-explore-all-ar-light', const CitiesScreen());
    await shoot('19-weekend-ar-light', const WeekendScreen());
    await shoot('20-near-me-ar-light', const NearMeScreen());
    await shoot('21-city-map-ar-light', const CityMapScreen());
    await shoot('22-story-trails-ar-light', const StoryTrailsScreen());
    await shoot(
      '23-historical-ar-light',
      const HistoricalCity(),
      arguments: _luxor,
    );
    await shoot('24-trip-tools-ar-light', const TripToolsScreen());
    // City / places (25-32)
    await shoot(
      '25-city-ar-light',
      const CityDetailsScreen(),
      arguments: _args,
    );
    await shoot('26-sights-ar-light', const SightsScreen(), arguments: _args);
    await shoot(
      '26b-popular-ar-light',
      const PopularSightsScreen(),
      arguments: _args,
    );
    await shoot(
      '27-place-ar-light',
      const SightDetailsScreen(),
      arguments: _args,
    );
    await shoot(
      '28-share-card-ar-light',
      Scaffold(
        body: SafeArea(
          child: TripsoShareCard(
            data: ShareCardData(
              eyebrow: 'TRIPSO',
              title: 'Karnak Temple',
              subtitle: 'Luxor',
              deepLink: Uri.parse('https://example.com/place'),
            ),
          ),
        ),
      ),
    );
    await shoot('29-offline-packs-ar-light', const OfflinePacksScreen());
    await shoot('30-guided-tour-ar-light', const GuidedTourScreen());
    await shoot('31-lens-ar-light', const LandmarkLensScreen());
    // Search (33-39)
    await shoot('33-search-ar-light', const SearchScreen());
    // Plans (40-53)
    await shoot('40-my-plans-ar-light', const MyPlansScreen());
    await shoot(
      '41-my-plans-empty-ar-light',
      const MyPlansScreen(),
      empty: true,
    );
    await shoot('42-plan-ideas-ar-light', const PlanIdeasScreen());
    await shoot(
      '43-best-plans-ar-light',
      const TopPlansScreen(),
      arguments: _args,
    );
    await shoot(
      '44-best-plan-details-ar-light',
      const BestPlanDetailsScreen(pId: 'best-luxor', cId: 'luxor'),
    );
    await shoot('45-create-plan-ar-light', const CreateCustomizePlan());
    await shoot('46-select-date-ar-light', const SelectDateScreen());
    await shoot('47-planner-ar-light', const PlannerScreen());
    await shoot('51-trip-mode-ar-light', const TripModeScreen());
    await shoot('52-shared-plans-ar-light', const SharedPlansScreen());
    // Saved / memories (54-58)
    await shoot(
      '54-wishlist-ar-light',
      const Scaffold(body: SafeArea(child: WishListScreen())),
    );
    await shoot(
      '55-wishlist-empty-ar-light',
      const Scaffold(body: SafeArea(child: WishListScreen())),
      empty: true,
    );
    await shoot('56-passport-ar-light', const PassportScreen());
    await shoot('57-journal-ar-light', const JournalScreen());
    // Account (59-68)
    await shoot(
      '59-profile-ar-light',
      const Scaffold(body: SafeArea(child: MyProfileScreen())),
    );
    await shoot('60-edit-profile-ar-light', const EditProfile());
    await shoot('61-settings-ar-light', const SettingsScreen());
    await shoot('62-notifications-ar-light', const NotificationsScreen());
    await shoot('63-backup-ar-light', const BackupScreen());
    await shoot(
      '66-fingerprint-ar-light',
      const FingerprintScreen(initialEnabled: true),
    );
    await shoot('61b-settings-ar-dark', const SettingsScreen(), dark: true);
    await shoot(
      '62b-notifications-en-light',
      const NotificationsScreen(),
      locale: 'en',
    );
    await shoot(
      '66b-fingerprint-en-dark',
      const FingerprintScreen(initialEnabled: false),
      locale: 'en',
      dark: true,
    );
    await shoot('02b-splash-en-light', const SplashScreen(), locale: 'en');
    await shoot(
      '04b-onboarding2-en-dark',
      const PrefScreen(),
      locale: 'en',
      dark: true,
      act: (t) async {
        final next = find.text('Next');
        if (next.evaluate().isNotEmpty) {
          await t.tap(next.first);
          await t.pump(const Duration(milliseconds: 900));
        }
      },
    );
    await shoot('67-change-password-ar-light', const UpdatePassword());
    await shoot(
      'icons-occasion-ar-light',
      const Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              OccasionBanner(),
              Wrap(
                children: [
                  TripsoIcon(TripsoIconName.compass, size: 44),
                  TripsoIcon(TripsoIconName.route, size: 44),
                  TripsoIcon(TripsoIconName.search, size: 44),
                  TripsoIcon(TripsoIconName.heart, size: 44),
                  TripsoIcon(TripsoIconName.user, size: 44),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    // Dark (69-72) + English (73-76)
    await shoot('69-home-ar-dark', const HomeLayout(), dark: true);
    await shoot(
      '70-city-ar-dark',
      const CityDetailsScreen(),
      dark: true,
      arguments: _args,
    );
    await shoot('71-planner-ar-dark', const PlannerScreen(), dark: true);
    await shoot(
      '72-profile-ar-dark',
      const Scaffold(body: SafeArea(child: MyProfileScreen())),
      dark: true,
    );
    await shoot('73-home-en-light', const HomeLayout(), locale: 'en');
    await shoot('74-search-en-light', const SearchScreen(), locale: 'en');
    await shoot(
      '75-place-en-light',
      const SightDetailsScreen(),
      locale: 'en',
      arguments: _args,
    );
    await shoot('76-planner-en-light', const PlannerScreen(), locale: 'en');
    await shoot(
      '73b-home-en-dark',
      const HomeLayout(),
      locale: 'en',
      dark: true,
    );

    File('$captureDir/capture-log.txt').writeAsStringSync(log.toString());
  });
}

void _noop() {}
