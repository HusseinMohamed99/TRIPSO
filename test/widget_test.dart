// Foundation tests for the TRIPSO revamp (Group A).
//
// Model round-trips plus isolated Atlas Journal form/profile rendering checks.
// The old default counter test was deleted — the app has no counter and
// MyApp needs Firebase initialised, so it could never pass.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/mobile/screens/password/forget_password_screen.dart';
import 'package:tripso/mobile/screens/password/update_password_screen.dart';
import 'package:tripso/mobile/screens/profile/my_profile.dart';
import 'package:tripso/mobile/screens/profile/settings_screens.dart';
import 'package:tripso/mobile/screens/wishlist/wishlist.dart';
import 'package:tripso/model/user_model.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/network/cache_helper.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/model/plan_model.dart';

class _JournalFontManifest implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['Outfit', 'DMSerifDisplay', 'IBMPlexMono'])
      for (final weight in [
        'Regular',
        'Medium',
        'SemiBold',
        'Bold',
        'ExtraBold',
      ])
        'test-fonts/$family-$weight.ttf',
  ];
  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('CityModel', () {
    test('fromFireStore/toFireStore round-trip', () {
      const data = <String, dynamic>{
        'name': 'Cairo',
        'image': 'https://upload.wikimedia.org/wikipedia/commons/cairo.jpg',
        'cId': 'cairo',
        'history': 'Ancient capital on the Nile.',
        'country': 'Egypt',
        'isPopular': true,
      };

      final model = CityModel.fromFireStore(data);

      expect(model.name, 'Cairo');
      expect(model.cId, 'cairo');
      expect(model.country, 'Egypt');
      expect(model.isPopular, isTrue);
      expect(model.toFireStore(), data);
    });
  });

  group('PlaceModel', () {
    test('fromFireStore/toFireStore round-trip', () {
      const data = {
        'name': 'Pyramids of Giza',
        'image': 'https://upload.wikimedia.org/wikipedia/commons/giza.jpg',
        'history': 'Built around 2580 BC.',
        'location': 'Giza',
        'timeOfDay': ['Morning', 'Afternoon'],
        'tickets': '200 EGP',
        'pId': 'giza-pyramids',
        'address': 'Al Haram, Giza',
        'rate': '4.8',
        'isPopular': true,
      };

      final model = PlaceModel.fromFireStore(data);

      expect(model.name, 'Pyramids of Giza');
      expect(model.pId, 'giza-pyramids');
      expect(model.timeOfDay, ['Morning', 'Afternoon']);
      expect(model.rate, '4.8');
      expect(model.toFireStore(), data);
    });
  });

  group('PlanModel', () {
    test('fromFireStore/toFireStore round-trip, DateTime survives', () {
      // Local (non-UTC) DateTime: fromFireStore rebuilds it with
      // DateTime.fromMillisecondsSinceEpoch, which is also local.
      final date = DateTime(2026, 6, 1, 10, 30);
      final data = <String, dynamic>{
        'uId': 'user-1',
        'planCityID': 'cairo',
        'planName': 'Giza day trip',
        'planImage': 'https://upload.wikimedia.org/wikipedia/commons/giza.jpg',
        'planHistory': 'Built around 2580 BC.',
        'planLocation': 'Giza',
        'planTimeOfDay': ['Morning'],
        'planTickets': '200 EGP',
        'planId': 'giza-pyramids',
        'planIsPopular': true,
        'planAddress': 'Al Haram, Giza',
        'planRate': '4.8',
        'planAdded': true,
        'indexOfDays': 1,
        'dateTime': date.millisecondsSinceEpoch,
      };

      final model = PlanModel.fromFireStore(data);

      expect(model.planName, 'Giza day trip');
      expect(model.indexOfDays, 1);
      expect(model.dateTime, date);
      expect(
        model.dateTime.millisecondsSinceEpoch,
        date.millisecondsSinceEpoch,
      );
      expect(model.toFireStore(), data);
    });
  });

  group('prefix search bounds', () {
    test('upper bound sorts after every name with the prefix', () {
      // Same '\uf8ff' sentinel searchCityByPrefix uses in its Firestore
      // range query: name >= query and name <= query + '\uf8ff'.
      const query = 'Cai';
      final upperBound = '$query\uf8ff';

      expect('Cairo'.compareTo(query) >= 0, isTrue);
      expect('Cairo'.compareTo(upperBound) < 0, isTrue);
      expect('Paris'.compareTo(upperBound) < 0, isFalse);
    });
  });
  group('Atlas Journal forms and passport', () {
    setUp(() async {
      GoogleFonts.config.allowRuntimeFetching = false;
      fonts.assetManifest = _JournalFontManifest();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            final key = utf8.decode(
              message!.buffer.asUint8List(
                message.offsetInBytes,
                message.lengthInBytes,
              ),
            );
            return key.startsWith('test-fonts/') ? ByteData(0) : null;
          });
      SharedPreferences.setMockInitialValues({});
      await CacheHelper.init();
      appThemeMode.value = ThemeMode.light;
    });
    tearDown(() {
      fonts.clearCache();
      fonts.assetManifest = null;
      GoogleFonts.config.allowRuntimeFetching = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null);
      appThemeMode.value = ThemeMode.system;
    });
    Future<void> pump(
      WidgetTester tester,
      Widget child, {
      bool dark = false,
      TripsoNotifier? tripso,
    }) async {
      tester.view.physicalSize = const Size(360, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          builder: (context, _) => ProviderScope(
            overrides: [
              if (tripso != null) tripsoProvider.overrideWith(() => tripso),
            ],
            child: MaterialApp(
              theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
              home: child,
              routes: {
                SettingsScreen.routeName: (_) => const SettingsScreen(),
                NotificationsScreen.routeName: (_) =>
                    const NotificationsScreen(),
                FingerprintScreen.routeName: (_) => const FingerprintScreen(),
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Flush async vector-icon/system-font callbacks before disposal.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }

    for (final dark in [false, true]) {
      testWidgets(
        'sign-in keeps required fields, validation and password toggle, ${dark ? 'dark' : 'light'}',
        (tester) async {
          await pump(tester, const SignInScreen(), dark: dark);
          expect(find.byType(TextFormField), findsNWidgets(2));
          expect(
            tester
                .widget<TextFormField>(find.byType(TextFormField).first)
                .controller,
            isNotNull,
          );
          expect(
            tester.widget<TextField>(find.byType(TextField).last).obscureText,
            isTrue,
          );
          await tester.tap(find.byIcon(Icons.visibility_outlined));
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField).last).obscureText,
            isFalse,
          );
          await tester.ensureVisible(find.text('Sign in').last);
          await tester.tap(find.text('Sign in').last);
          await tester.pumpAndSettle();
          expect(find.text('Email Address is Required'), findsOneWidget);
          expect(find.text('Password is Required'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets(
        'sign-up retains all five fields and invalid inputs, ${dark ? 'dark' : 'light'}',
        (tester) async {
          await pump(tester, const SignUpScreen(), dark: dark);
          expect(find.byType(TextFormField), findsNWidgets(5));
          for (final field in tester.widgetList<TextFormField>(
            find.byType(TextFormField),
          )) {
            expect(field.validator!(''), isNotNull);
          }
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets(
        'recovery and password confirmation retain validation, ${dark ? 'dark' : 'light'}',
        (tester) async {
          await pump(tester, const ForgotPassword(), dark: dark);
          expect(
            tester.widget<TextFormField>(find.byType(TextFormField)).validator!(
              '',
            ),
            'Email is Required',
          );
          expect(tester.takeException(), isNull);
          await pump(tester, const UpdatePassword(), dark: dark);
          expect(find.byType(TextFormField), findsNWidgets(2));
          for (final field in tester.widgetList<TextFormField>(
            find.byType(TextFormField),
          )) {
            expect(field.validator!(''), 'Password is Required');
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      'profile Settings row opens standalone settings; appearance persists',
      (tester) async {
        final tripso = TripsoNotifier()
          ..userModel = UserModel(
            firstName: 'Test',
            lastName: 'Traveller',
            email: 'traveller@example.com',
            phone: '',
          );
        await pump(
          tester,
          const Scaffold(body: MyProfileScreen()),
          tripso: tripso,
        );
        expect(find.text('Traveller’s passport'), findsOneWidget);
        // Appearance moved to the standalone Settings screen (step 61);
        // the profile row navigates there, same persisted state.
        await tester.ensureVisible(find.text('Settings'));
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(appThemeMode.value, ThemeMode.dark);
        expect(CacheHelper.getData(key: 'tripso_theme_mode'), 'dark');
        await tester.tap(find.text('Light'));
        await tester.pumpAndSettle();
        expect(appThemeMode.value, ThemeMode.light);
        expect(CacheHelper.getData(key: 'tripso_theme_mode'), 'light');
        expect(tester.takeException(), isNull);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
      },
    );
    testWidgets('empty keepsakes preserves the explore affordance', (
      tester,
    ) async {
      final tripso = TripsoNotifier();
      await pump(
        tester,
        const Scaffold(body: WishListScreen()),
        tripso: tripso,
      );
      expect(find.text('No saved places yet'), findsOneWidget);
      expect(find.text('Explore destinations'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
