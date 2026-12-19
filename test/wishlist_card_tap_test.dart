// Regression: saved wishlist card was a static Card — tapping the
// saved place did nothing, only the heart responded (Mac emulator
// trial, master 1d09339). Whole card must reopen place details; the
// heart must remove only, without navigating.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/sights/sight_details_screen.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/model/arg_model.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/wishlist_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_state.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';

import 'support/widget_fonts.dart';

class _SeedNotifier extends TripsoNotifier {
  String? deletedId;

  @override
  Future<void> loadAllPlanDays() async {}

  @override
  void deleteWishList(String wishListId) {
    deletedId = wishListId;
    wishList = wishList.where((e) => e.wishListId != wishListId).toList();
    publish(UnFavoriteSuccessState());
  }
}

WishListModel _abuSimbel() => WishListModel(
  uId: 'guest',
  wishListCityID: 'aswan',
  wishListName: 'Abu Simbel Temples',
  wishListHistory: 'Rock temples of Ramesses II.',
  wishListTimeOfDay: const ['Morning'],
  wishListImage: '',
  wishListLocation: 'Aswan',
  wishListTickets: 'EGP 600',
  wishListId: 'abu-simbel',
  wishListIsPopular: true,
  wishListAddress: 'Abu Simbel',
  wishListRate: '4.9',
);

Future<_SeedNotifier> _pump(WidgetTester tester) async {
  appLocale.value = const Locale('en');
  SharedPreferences.setMockInitialValues({});
  final notifier = _SeedNotifier()
    ..wishList = [_abuSimbel()]
    ..city = [
      CityModel(
        name: 'Aswan',
        cId: 'aswan',
        image: '',
        history: '',
        country: 'Egypt',
        isPopular: false,
      ),
    ]
    // A different city is loaded, as on guest home: it must not leak
    // into the reopened place's details.
    ..cityModel = CityModel(
      name: 'Abu Dhabi',
      cId: 'abu-dhabi',
      image: '',
      history: '',
      country: 'UAE',
      isPopular: false,
    );
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      builder: (_, child) => ProviderScope(
        overrides: [tripsoProvider.overrideWith(() => notifier)],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('en'),
          supportedLocales: supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeApp.lightTheme,
          home: const Scaffold(body: WishListScreen()),
          routes: {
            SightDetailsScreen.routeName: (context) {
              final args =
                  ModalRoute.of(context)!.settings.arguments! as ScreenArgs;
              return Scaffold(
                body: Text(
                  'details:${args.placeModel.name}:${args.cityModel.cId}',
                ),
              );
            },
          },
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });
  return notifier;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpWidgetFonts();

  testWidgets('tapping saved card opens its place details', (tester) async {
    final notifier = await _pump(tester);
    expect(find.text('Abu Simbel Temples'), findsOneWidget);
    await tester.tap(find.text('Abu Simbel Temples'));
    await tester.pumpAndSettle();
    expect(find.text('details:Abu Simbel Temples:aswan'), findsOneWidget);
    expect(notifier.deletedId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('heart removes only, without navigating', (tester) async {
    final notifier = await _pump(tester);
    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pump(const Duration(milliseconds: 300));
    expect(notifier.deletedId, 'abu-simbel');
    expect(find.textContaining('details:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stalled photo placeholder falls back instead of '
      'shimmering forever', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 160,
          height: 90,
          child: AtlasImagePlaceholder(timeout: Duration(milliseconds: 100)),
        ),
      ),
    );
    expect(find.byType(AtlasImageFallback), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(AtlasImageFallback), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
