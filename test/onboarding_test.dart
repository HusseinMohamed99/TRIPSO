import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/home/home_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/pref_screen.dart';
import 'package:tripso/mobile/screens/on_boarding/on_boarding_screen.dart';
import 'package:tripso/mobile/screens/sign_in/sign_in_screen.dart';
import 'package:tripso/mobile/screens/sign_up/sign_up_screen.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/route_motif.dart';
import 'package:tripso/shared/network/cache_helper.dart';

// Supply test font assets so gesture tests never fetch Google Fonts.
class _FontManifest implements AssetManifest {
  @override
  List<String> listAssets() => [
    for (final family in ['DMSerifDisplay', 'Outfit', 'IBMPlexMono'])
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

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CacheHelper.init();
    GoogleFonts.config.allowRuntimeFetching = false;
    fonts.assetManifest = _FontManifest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          if (key.startsWith('test-fonts/')) return ByteData(0);
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  tearDown(() {
    fonts.clearCache();
    fonts.assetManifest = null;
    GoogleFonts.config.allowRuntimeFetching = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', null);
  });

  // Flush async vector-icon/system-font callbacks before disposal.
  Future<void> flush(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  Future<void> showIntro(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        builder: (_, child) => MaterialApp(
          theme: ThemeApp.lightTheme,
          home: const PrefScreen(),
          routes: {
            CitiesScreen.routeName: (_) =>
                const Scaffold(body: Text('Home destination')),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Next and swipe advance slides; Skip persists completion and opens Home',
    (tester) async {
      await showIntro(tester);
      // Rule: Next/Get Started height is exactly 48 logical px on any
      // screen (not ScreenUtil-scaled 48.h, which grew to 66dp on tall
      // devices).
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.text('Next'),
                matching: find.byType(ElevatedButton),
              ),
            )
            .height,
        48,
      );
      final pageView = tester.widget<PageView>(find.byType(PageView));
      expect(pageView.controller!.page, 0);
      expect(pageView.childrenDelegate.estimatedChildCount, 2);
      expect(find.text('Choose your destination'), findsOneWidget);
      expect(find.byType(AppmarkRouteMotif), findsOneWidget);
      expect(find.text('Page 1 of 2'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(pageView.controller!.page, 1);
      expect(find.text('Plan your days along the route'), findsOneWidget);
      expect(find.byType(AppmarkRouteMotif), findsOneWidget);
      // Interests merged into page 2 (preview step 4), one scroll row.
      expect(find.byKey(const ValueKey('interests-row')), findsOneWidget);
      expect(find.text('What pulls you in?'), findsOneWidget);
      expect(find.text('Page 2 of 2'), findsOneWidget);

      expect(find.text('Start as guest'), findsOneWidget);

      await tester.tap(find.text('Skip — continue as guest'));
      await tester.pumpAndSettle();
      expect(CacheHelper.getData(key: 'Pref'), isTrue);
      expect(find.text('Home destination'), findsOneWidget);
      expect(find.byType(PrefScreen), findsNothing);
      await flush(tester);
    },
  );

  testWidgets('Start as guest completes the last slide and opens Home', (
    tester,
  ) async {
    await showIntro(tester);
    for (var i = 0; i < 1; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(
      tester
          .getSize(
            find.ancestor(
              of: find.text('Start as guest'),
              matching: find.byType(ElevatedButton),
            ),
          )
          .height,
      48,
    );
    await tester.tap(find.text('Start as guest'));
    await tester.pumpAndSettle();
    expect(CacheHelper.getData(key: 'Pref'), isTrue);
    expect(find.text('Home destination'), findsOneWidget);
    await flush(tester);
  });

  testWidgets('swiping back from page two restores Next', (tester) async {
    await showIntro(tester);
    for (var i = 0; i < 1; i++) {
      await tester.drag(find.byType(PageView), const Offset(-350, 0));
      await tester.pumpAndSettle();
    }
    expect(find.text('Start as guest'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(350, 0));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Page 1 of 2'), findsOneWidget);
    expect(CacheHelper.getData(key: 'Pref'), isNull);
    await flush(tester);
  });

  for (final signIn in [true, false]) {
    testWidgets(
      'welcome ${signIn ? 'Sign in replaces routes' : 'Sign up preserves welcome route'}',
      (tester) async {
        await tester.pumpWidget(
          ScreenUtilInit(
            designSize: const Size(360, 690),
            builder: (_, child) => MaterialApp(
              theme: ThemeApp.lightTheme,
              home: const OnBoard(),
              routes: {
                SignInScreen.routeName: (_) =>
                    const Scaffold(body: Text('Sign in destination')),
                SignUpScreen.routeName: (_) =>
                    const Scaffold(body: Text('Sign up destination')),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('BE READY TO UR NEXT ADVENTURE', findRichText: true),
          findsOneWidget,
        );
        await tester.tap(find.text(signIn ? 'Sign in' : 'Sign up'));
        await tester.pumpAndSettle();
        final destination = find.text(
          signIn ? 'Sign in destination' : 'Sign up destination',
        );
        expect(destination, findsOneWidget);
        final navigator = Navigator.of(tester.element(destination));
        expect(navigator.canPop(), !signIn);
        if (!signIn) {
          navigator.pop();
          await tester.pumpAndSettle();
          expect(find.byType(OnBoard), findsOneWidget);
        }
        expect(CacheHelper.getData(key: 'Pref'), isNull);
        expect(tester.takeException(), isNull);
        await flush(tester);
      },
    );
  }
}
