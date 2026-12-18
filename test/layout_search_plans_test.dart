// Layout-gap workstream B: search one-row filters + sheet, My Plans
// FAB, planner/create/select-date route placeholders, share-card and
// weekend overflow at capture size. Widget-rendered, seeded, offline.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tripso/mobile/screens/plans/create_customize_plan.dart';
import 'package:tripso/mobile/screens/plans/my_plans.dart';
import 'package:tripso/mobile/screens/plans/planner_screen.dart';
import 'package:tripso/mobile/screens/plans/select_date_screen.dart';
import 'package:tripso/mobile/screens/search/search_screen.dart';
import 'package:tripso/mobile/screens/weekend/weekend_screen.dart';
import 'package:tripso/shared/cubit/tripsoCubit/tripso_cubit.dart';
import 'package:tripso/shared/localization/app_locale.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/filter_chip_row.dart';
import 'package:tripso/shared/widget/route_placeholder.dart';
import 'package:tripso/shared/widget/share_card.dart';

import 'support/widget_fonts.dart';

class _SeedNotifier extends TripsoNotifier {
  String? lastCategory;
  double? lastMaxPrice;
  int searchCalls = 0;
  int? lastTab;

  @override
  Future<void> loadAllPlanDays() async {}

  @override
  Future<void> searchPlaces({
    required String query,
    String? category,
    double? maxPrice,
  }) async {
    searchCalls++;
    lastCategory = category;
    lastMaxPrice = maxPrice;
  }

  @override
  void changeIndex(int index) => lastTab = index;
}

Future<_SeedNotifier> _pump(
  WidgetTester tester,
  Widget screen, {
  String locale = 'ar',
  bool dark = false,
  Size size = const Size(390, 844),
}) async {
  appLocale.value = Locale(locale);
  SharedPreferences.setMockInitialValues({});
  final notifier = _SeedNotifier();
  tester.view.physicalSize = size;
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
          locale: Locale(locale),
          supportedLocales: supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: screen,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  // Let async system-font loading land its frame callback inside the
  // test instead of after the tree is disposed.
  await tester.pumpAndSettle(const Duration(milliseconds: 50));
  // Drain the async system-font frame callback before the framework
  // disposes the tree (it otherwise reports a transient callback).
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

  testWidgets('search: ONE scrollable filter row, summary first at the '
      'right in Arabic, sheet holds grouped filters', (tester) async {
    await _pump(tester, const SearchScreen());
    expect(tester.takeException(), isNull);

    final row = find.byKey(const ValueKey('search-filter-row'));
    expect(row, findsOneWidget);
    // Exactly one horizontal scrollable in the filter area (the results
    // list is vertical; recents are not scrollable).
    final horizontal = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    expect(horizontal, findsOneWidget);
    // No wrapping/stacked filter groups on the screen itself.
    expect(find.byType(Wrap), findsNothing);
    expect(find.byType(PriceFilterChips), findsNothing);

    // RTL: summary pill is the first item, at the right edge.
    final summary = find.byKey(const ValueKey('search-filter-summary'));
    final allChip = find.widgetWithText(FilterPill, 'الكل');
    expect(
      tester.getTopRight(summary).dx,
      greaterThan(tester.getTopRight(allChip).dx),
    );
    // Same row: vertical centers align.
    expect(
      (tester.getCenter(summary).dy - tester.getCenter(allChip).dy).abs(),
      lessThan(2),
    );
    // Touch target ≥48.
    expect(tester.getSize(summary).height, greaterThanOrEqualTo(48));

    // Sheet opens with grouped type + ticket filters.
    await tester.tap(summary);
    await tester.pumpAndSettle();
    expect(find.text('النوع'), findsOneWidget);
    expect(find.text('التذكرة'), findsOneWidget);
    expect(find.byType(PriceFilterChips), findsOneWidget);
    expect(find.text('اعرض النتائج'), findsOneWidget);
    expect(find.text('مسح الفلاتر'), findsOneWidget);

    // Stage a price filter, apply, summary reflects it.
    await tester.tap(find.widgetWithText(FilterPill, 'مجاني').last);
    await tester.pump();
    await tester.tap(find.text('اعرض النتائج'));
    await tester.pumpAndSettle();
    expect(find.textContaining('مجاني'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search English: summary first at the left', (tester) async {
    await _pump(tester, const SearchScreen(), locale: 'en');
    final summary = find.byKey(const ValueKey('search-filter-summary'));
    final allChip = find.widgetWithText(FilterPill, 'All');
    expect(
      tester.getTopLeft(summary).dx,
      lessThan(tester.getTopLeft(allChip).dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('my plans FAB: coral preview pill with label, ≥48, '
      'not oversized', (tester) async {
    await _pump(tester, const MyPlansScreen());
    final fab = find.byKey(const ValueKey('my-plans-new-plan-fab'));
    expect(fab, findsOneWidget);
    final size = tester.getSize(fab);
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.height, lessThanOrEqualTo(56));
    expect(find.text('خطة جديدة'), findsOneWidget);
    final widget = tester.widget<FloatingActionButton>(fab);
    expect(widget.backgroundColor, TripColors.coral);
    // Empty state: route placeholder + one primary action.
    expect(find.byType(RoutePlaceholder), findsOneWidget);
    expect(find.text('اعمل أول خطة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('planner empty: route-spine days + one clear action', (
    tester,
  ) async {
    final notifier = await _pump(tester, const PlannerScreen());
    expect(find.byType(RouteSpineDays), findsOneWidget);
    expect(find.text('يوم 1'), findsOneWidget);
    expect(find.text('يوم 3'), findsOneWidget);
    final action = find.text('استكشف الوجهات');
    expect(action, findsOneWidget);
    await tester.tap(action);
    await tester.pump();
    expect(notifier.lastTab, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('create-plan and select-date: identity placeholder, '
      'no asset image', (tester) async {
    await _pump(tester, const CreateCustomizePlan());
    expect(find.byType(RoutePlaceholder), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);

    await _pump(tester, const SelectDateScreen());
    expect(find.byType(RoutePlaceholder), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('placeholder and FAB render in dark theme', (tester) async {
    await _pump(tester, const MyPlansScreen(), dark: true);
    expect(find.byType(RoutePlaceholder), findsOneWidget);
    expect(find.byKey(const ValueKey('my-plans-new-plan-fab')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('share card: no overflow at capture size (195 wide)', (
    tester,
  ) async {
    await _pump(
      tester,
      Scaffold(
        body: SafeArea(
          child: TripsoShareCard(
            data: ShareCardData(
              eyebrow: 'TRIPSO',
              title: 'Karnak Temple',
              subtitle: 'Luxor',
              meta: '3 stops · 2 days',
              deepLink: Uri.parse('https://example.com/place'),
            ),
          ),
        ),
      ),
      size: const Size(195, 422),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('weekend Arabic: no overflow at capture size', (tester) async {
    await _pump(tester, const WeekendScreen(), size: const Size(195, 422));
    expect(tester.takeException(), isNull);
  });
}
