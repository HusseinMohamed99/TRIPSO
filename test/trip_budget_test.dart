import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_fonts/src/google_fonts_base.dart' as fonts;
import 'package:tripso/shared/styles/theme.dart';
import 'package:tripso/shared/widget/budget_card.dart';
import 'package:tripso/shared/widget/day_timeline_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/day_timeline.dart';
import 'package:tripso/model/trip_budget.dart';

class _PlannerFontManifest implements AssetManifest {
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

  group('TripBudget.parseTicketPrice', () {
    test('parses a plain number and a dollar amount', () {
      expect(TripBudget.parseTicketPrice('20'), 20);
      expect(TripBudget.parseTicketPrice('\$20'), 20);
    });

    test('parses decimals', () {
      expect(TripBudget.parseTicketPrice('15.5'), 15.5);
    });

    test('parses a number with a currency word after it', () {
      expect(TripBudget.parseTicketPrice('20 EGP'), 20);
    });

    test('returns 0 for Free, empty, null and unparseable strings', () {
      expect(TripBudget.parseTicketPrice('Free'), 0);
      expect(TripBudget.parseTicketPrice('free'), 0);
      expect(TripBudget.parseTicketPrice('free entry'), 0);
      expect(TripBudget.parseTicketPrice(''), 0);
      expect(TripBudget.parseTicketPrice(null), 0);
      expect(TripBudget.parseTicketPrice('no price'), 0);
    });
  });

  group('TripBudget.total', () {
    test('sums prices', () {
      expect(TripBudget.total(<double>[20, 15.5, 0]), 35.5);
    });

    test('empty list totals 0', () {
      expect(TripBudget.total(<double>[]), 0);
    });
  });

  group('TripBudget.byDay', () {
    test('returns per-day totals keyed by day label', () {
      expect(
        TripBudget.byDay(<int, List<double>>{
          1: <double>[20, 10],
          2: <double>[5],
        }),
        <String, double>{'Day 1': 30, 'Day 2': 5},
      );
    });
  });

  group('TripBudgetSummary.summarize', () {
    test('totals raw ticket strings per day', () {
      final TripBudgetSummary summary = TripBudgetSummary.summarize(
        <int, List<String>>{
          1: <String>['\$20', 'Free'],
          2: <String>['15.5'],
        },
      );

      expect(summary.total, 35.5);
      expect(summary.perDay, <int, double>{1: 20, 2: 15.5});
      expect(summary.itemCount, 3);
      expect(summary.mostExpensiveDay, 1);
    });

    test('empty input gives an empty summary', () {
      final TripBudgetSummary summary = TripBudgetSummary.summarize(
        <int, List<String>>{},
      );

      expect(summary.total, 0);
      expect(summary.perDay, isEmpty);
      expect(summary.itemCount, 0);
      expect(summary.mostExpensiveDay, isNull);
    });
  });

  group('DayTimeline', () {
    test('sortedByTime orders stops earliest first, bad times last', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'Lunch', timeOfDay: '14:00'),
          DayStop(name: 'Pyramids', timeOfDay: '09:00'),
          DayStop(name: 'Mystery stop', timeOfDay: 'Closed'),
        ],
      );

      final List<String> names = timeline
          .sortedByTime()
          .stops
          .map((DayStop stop) => stop.name)
          .toList();
      expect(names, <String>['Pyramids', 'Lunch', 'Mystery stop']);
    });

    test('totalMinutes adds up durations', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'A', timeOfDay: '09:00', durationMinutes: 60),
          DayStop(name: 'B', timeOfDay: '11:00', durationMinutes: 90),
          DayStop(name: 'C', timeOfDay: '13:00'),
        ],
      );

      // 60 + 90 + 60 (default duration).
      expect(timeline.totalMinutes(), 210);
    });

    test('totalTickets adds up ticket prices', () {
      const DayTimeline timeline = DayTimeline(
        dayIndex: 1,
        stops: <DayStop>[
          DayStop(name: 'A', timeOfDay: '09:00', ticketPrice: '\$20'),
          DayStop(name: 'B', timeOfDay: '11:00', ticketPrice: 'Free'),
          DayStop(name: 'C', timeOfDay: '13:00', ticketPrice: '15.5'),
        ],
      );

      expect(timeline.totalTickets(), 35.5);
    });
  });
  group('Atlas planner layout', () {
    setUp(() {
      GoogleFonts.config.allowRuntimeFetching = false;
      fonts.assetManifest = _PlannerFontManifest();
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
    });
    tearDown(() {
      fonts.clearCache();
      fonts.assetManifest = null;
      GoogleFonts.config.allowRuntimeFetching = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', null);
    });
    for (final dark in [false, true]) {
      testWidgets(
        'ledger and long route data wrap at 360x690, ${dark ? 'dark' : 'light'}',
        (tester) async {
          tester.view.physicalSize = const Size(360, 690);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            ScreenUtilInit(
              designSize: const Size(360, 690),
              builder: (context, child) => MaterialApp(
                theme: dark ? ThemeApp.darkTheme : ThemeApp.lightTheme,
                home: MediaQuery(
                  data: const MediaQueryData(
                    size: Size(360, 690),
                    textScaler: TextScaler.linear(1.5),
                  ),
                  child: Scaffold(
                    body: SingleChildScrollView(
                      child: Column(
                        children: [
                          BudgetCard(
                            summary: TripBudgetSummary.summarize({
                              1: ['600 EGP'],
                              2: ['500 EGP'],
                            }),
                          ),
                          DayTimelineWidget(
                            timeline: DayTimeline(
                              dayIndex: 2,
                              date: DateTime(2026, 12, 11),
                              stops: const [
                                DayStop(
                                  name: 'A long temple name that must wrap',
                                  timeOfDay: '6:00 AM - 5:00 PM',
                                  ticketPrice: '600 EGP',
                                ),
                                DayStop(
                                  name: 'Luxor Temple',
                                  timeOfDay: '09:00',
                                  ticketPrice: '500 EGP',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Day 1'), findsOneWidget);
          expect(find.text('Day 2'), findsNWidgets(2));
          expect(find.text('\$1100'), findsOneWidget);
          expect(
            find.text('A long temple name that must wrap'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
