// Regression: saved Abu Simbel card + reopened details showed the raw
// Google Maps URL as the city label instead of Aswan (Mac trial,
// master b5e3fda). Search opened details with a city name but no city
// id, so the wishlist entry stored an empty city id and the card fell
// back to the stored Maps location. City id+name are now persisted at
// save time and a URL is never displayed as a label.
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
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/theme.dart';

import 'support/widget_fonts.dart';

class _SeedNotifier extends TripsoNotifier {
  @override
  Future<void> loadAllPlanDays() async {}
}

const _mapsUrl = 'https://maps.google.com/?q=Abu+Simbel+Temples%2C+Aswan';

WishListModel _entry({String cityId = '', String cityName = ''}) =>
    WishListModel(
      uId: 'guest',
      wishListCityID: cityId,
      wishListCityName: cityName,
      wishListName: 'Abu Simbel Temples',
      wishListHistory: 'Rock temples of Ramesses II.',
      wishListTimeOfDay: const ['Morning'],
      wishListImage: '',
      wishListLocation: _mapsUrl,
      wishListTickets: 'EGP 600',
      wishListId: 'abu-simbel',
      wishListIsPopular: true,
      wishListAddress: 'Abu Simbel',
      wishListRate: '4.9',
    );

Future<void> _pump(WidgetTester tester, WishListModel entry) async {
  appLocale.value = const Locale('ar');
  SharedPreferences.setMockInitialValues({});
  final notifier = _SeedNotifier()
    ..wishList = [entry]
    ..city = [
      CityModel(
        name: 'Aswan',
        nameAr: 'أسوان',
        cId: 'Aswan',
        image: '',
        history: '',
        country: 'Egypt',
        isPopular: false,
      ),
    ];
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
          locale: const Locale('ar'),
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
              return Scaffold(body: Text('details:${args.cityModel.name}'));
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
}

void main() {
  setUpWidgetFonts();

  testWidgets('search-path save shows أسوان on card and reopened title', (
    tester,
  ) async {
    await _pump(tester, _entry(cityId: 'Aswan', cityName: 'Aswan'));
    expect(find.text('أسوان'), findsOneWidget);
    expect(find.textContaining('maps.google.com'), findsNothing);
    await tester.tap(find.text('Abu Simbel Temples'));
    await tester.pumpAndSettle();
    expect(find.text('details:أسوان'), findsOneWidget);
  });

  testWidgets('legacy URL-only entry never shows the URL', (tester) async {
    await _pump(tester, _entry());
    expect(find.textContaining('maps.google.com'), findsNothing);
    expect(find.textContaining('http'), findsNothing);
    // City parsed from the stored Maps query.
    expect(find.text('Aswan'), findsOneWidget);
  });

  test('city name round-trips through storage', () {
    final restored = WishListModel.fromFireStore(
      _entry(cityId: 'Aswan', cityName: 'Aswan').toFireStore(),
    );
    expect(restored.wishListCityID, 'Aswan');
    expect(restored.wishListCityName, 'Aswan');
  });
}
