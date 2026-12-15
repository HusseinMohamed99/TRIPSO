import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/model/weather_model.dart';
import 'package:tripso/shared/components/maps_utils.dart';
import 'package:tripso/shared/services/arabic_content.dart';
import 'package:tripso/shared/services/climate_normals.dart';
import 'package:tripso/shared/services/image_rights.dart';
import 'package:tripso/model/city_model.dart';
import 'package:tripso/model/place_model.dart';
import 'package:tripso/shared/widget/atlas_skeleton.dart';
import 'package:tripso/shared/widget/best_time_card.dart';

void main() {
  group('stage 2 hourly weather', () {
    test('parses forecast hours, skips malformed entries', () {
      final w = WeatherModel.fromJson({
        'current': {
          'last_updated': '2026-12-15 10:00',
          'temp_c': 20,
          'condition': {'text': 'Sunny', 'icon': '//cdn/sun.png'},
        },
        'forecast': {
          'forecastday': [
            {
              'day': {'maxtemp_c': 24, 'mintemp_c': 12},
              'hour': [
                {
                  'time': '2026-12-15 11:00',
                  'temp_c': 21.5,
                  'chance_of_rain': 10,
                  'condition': {'text': 'Sunny', 'icon': '//cdn/sun.png'},
                },
                {'time': 'bad', 'temp_c': 1},
                {
                  'time': '2026-12-15 09:00',
                  'temp_c': 18,
                  'condition': {'text': 'Clear', 'icon': '//cdn/c.png'},
                },
              ],
            },
          ],
        },
      });
      expect(w.hours.length, 2);
      expect(w.hours.first.time.hour, 9);
      expect(w.hours.last.chanceOfRain, 10);
    });
    test('missing hour list is empty, not a crash', () {
      final w = WeatherModel.fromJson({
        'current': {
          'last_updated': '2026-12-15 10:00',
          'temp_c': 20,
          'condition': {'text': 'Sunny', 'icon': '//cdn/sun.png'},
        },
        'forecast': {
          'forecastday': [
            {
              'day': {'maxtemp_c': 24, 'mintemp_c': 12},
            },
          ],
        },
      });
      expect(w.hours, isEmpty);
    });
  });

  group('stage 2 climate normals', () {
    test('priority cities sourced, best months avoid Cairo July', () {
      expect(ClimateNormals.cityCount, greaterThanOrEqualTo(28));
      final cairo = ClimateNormals.forCity('Cairo')!;
      expect(cairo.highs.length, 12);
      expect(cairo.bestMonths, isNot(contains(6)));
      expect(cairo.attribution, contains('Wikipedia'));
      expect(cairo.sourceUrl, startsWith('https://en.wikipedia.org/'));
    });
    test('unsourced city is honestly unavailable', () {
      expect(ClimateNormals.forCity('Battambang'), isNull);
    });
    testWidgets('best-time card shows months and attribution', (t) async {
      await t.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          builder: (_, _) => const MaterialApp(
            home: Scaffold(body: BestTimeCard(cityName: 'Luxor')),
          ),
        ),
      );
      expect(find.text('Best time to visit'), findsOneWidget);
      expect(find.textContaining('Wikipedia'), findsOneWidget);
    });
    testWidgets('best-time card unavailable state', (t) async {
      await t.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          builder: (_, _) => const MaterialApp(
            home: Scaffold(body: BestTimeCard(cityName: 'Battambang')),
          ),
        ),
      );
      expect(find.textContaining('no sourced climate normals'), findsOneWidget);
    });
  });

  group('stage 4 Arabic content', () {
    test('generated entries carry Arabic summary + attribution', () {
      final e = ArabicContent.entryFor('Abu Dhabi');
      expect(e, isNotNull);
      expect(e!.summaryAr, isNotEmpty);
      expect(e.attribution, contains('ويكيبيديا العربية'));
      expect(e.sourceUrl, startsWith('https://ar.wikipedia.org/'));
      expect(ArabicContent.coveredNames.length, greaterThan(250));
    });
    test('unknown place falls back honestly', () {
      final d = ArabicContent.displayHistory(
        name: 'No Such Place XYZ',
        history: 'Stored history.',
        languageCode: 'ar',
      );
      expect(d.text, 'Stored history.');
      expect(d.attribution, isNull);
    });
  });

  group('stage 3 image rights', () {
    test('unknown-rights hosts never display', () {
      expect(
        ImageRights.catalogImage('https://lh3.googleusercontent.com/p/x'),
        '',
      );
      expect(
        ImageRights.catalogImage(
          'https://dynamic-media-cdn.tripadvisor.com/x.jpg',
        ),
        '',
      );
      expect(ImageRights.catalogImage('http://upload.wikimedia.org/x.jpg'), '');
    });
    test('wikimedia-hosted images display', () {
      const u = 'https://upload.wikimedia.org/wikipedia/commons/a/ab/X.jpg';
      expect(ImageRights.catalogImage(u), u);
    });
    test('licensed Commons replacement wins over unknown original', () {
      final out = ImageRights.catalogImage(
        'https://lh3.googleusercontent.com/p/x',
        city: 'Paris',
        place: 'Palais Garnier',
      );
      expect(out, contains('wikimedia.org'));
    });
    test('no exact match falls back to compass (empty)', () {
      expect(
        ImageRights.catalogImage(
          'https://example.com/x.jpg',
          city: 'Hurghada',
          place: 'Sand City Hurghada',
        ),
        '',
      );
    });
    test('models sanitize catalogue images at load', () {
      final city = CityModel.fromFireStore({
        'name': 'Nowhere',
        'image': 'https://example.com/c.jpg',
        'history': 'h',
        'country': 'X',
        'isPopular': false,
      });
      expect(city.image, '');
      final place = PlaceModel.fromFireStore({
        'name': 'Somewhere',
        'image': 'https://example.com/p.jpg',
        'history': 'h',
        'location': '',
        'timeOfDay': [],
        'tickets': '',
        'address': '',
        'rate': '',
        'isPopular': false,
      });
      expect(place.image, '');
    });
  });

  group('stage 5 polish/security', () {
    testWidgets('skeleton list renders shimmer rows', (t) async {
      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: AtlasSkeletonList(rows: 3))),
      );
      expect(find.byType(AtlasSkeletonList), findsOneWidget);
    });
    test('map launcher refuses non-http schemes', () async {
      expect(
        await MapUtils.urlLauncher(Uri.parse('javascript:alert(1)')),
        isFalse,
      );
      expect(
        await MapUtils.urlLauncher(Uri.parse('file:///etc/passwd')),
        isFalse,
      );
      expect(await MapUtils.urlLauncher(Uri.parse('https://')), isFalse);
    });
  });
}
