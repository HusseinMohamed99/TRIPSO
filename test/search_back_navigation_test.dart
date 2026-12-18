// Regression: Search back arrow crashed the app when Search was the
// bottom-nav tab (root route): unconditional Navigator.pop removed
// the root route -> _history.isNotEmpty assertion, red screen
// (Mac emulator trial, master 04c8b56).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/shared/components/navigator.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/theme.dart';

import 'support/widget_fonts.dart';

class _SeedNotifier extends TripsoNotifier {
  int? lastTab;

  @override
  Future<void> loadAllPlanDays() async {}

  @override
  void changeIndex(int index) {
    lastTab = index;
    currentIndex = index;
  }
}

Future<_SeedNotifier> _pump(WidgetTester tester, Widget home) async {
  appLocale.value = const Locale('ar');
  SharedPreferences.setMockInitialValues({});
  final notifier = _SeedNotifier()..currentIndex = 2;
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
          home: home,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle(const Duration(milliseconds: 50));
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

  testWidgets('tab-mode Search back goes to Explore tab, no crash', (
    tester,
  ) async {
    // Search as the root route, exactly like the bottom-nav tab.
    final notifier = await _pump(tester, const SearchScreen());
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(notifier.lastTab, 0, reason: 'back from tab lands on Explore');
    expect(find.byType(SearchScreen), findsOneWidget);
  });

  testWidgets('pushed Search back pops to the previous screen', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SearchScreen()),
              ),
              child: const Text('open-search'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open-search'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(SearchScreen), findsNothing);
    expect(find.text('open-search'), findsOneWidget);
  });

  testWidgets('shared pop() helper never pops the root route', (tester) async {
    await _pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => pop(context),
              child: const Text('pop-root'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('pop-root'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('pop-root'), findsOneWidget);
  });
}
