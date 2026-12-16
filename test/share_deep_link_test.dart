import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/deep_link.dart';
import 'package:tripso/shared/widget/share_card.dart';

void main() {
  test('Android delegates deep links and unknown routes have a fallback', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    expect(
      manifest,
      matches(
        RegExp(
          r'android:name="flutter_deeplinking_enabled"\s+android:value="false"',
        ),
      ),
    );
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('onUnknownRoute:'),
    );
  });

  group('هدف المستخدم: مشاركة مكان برابط يفتح نفس المكان', () {
    test('يبني رابط HTTPS آمنًا ويقرأه كهدف مكان', () {
      final uri = TripsoDeepLink.place(
        cityId: 'Luxor',
        placeId: 'Karnak Temple',
      );

      expect(uri.scheme, 'https');
      expect(uri.host, 'husseinmohamed99.github.io');
      expect(uri.path, '/TRIPSO/');
      expect(
        TripsoDeepLink.parse(uri),
        const DeepLinkTarget(
          DeepLinkKind.place,
          cityId: 'Luxor',
          placeId: 'Karnak Temple',
        ),
      );
    });

    test('يقبل مخطط التطبيق ويرفض النطاقات والمسارات الغريبة', () {
      expect(
        TripsoDeepLink.parse(Uri.parse('tripso://city/Cairo')),
        const DeepLinkTarget(DeepLinkKind.city, cityId: 'Cairo'),
      );
      expect(
        TripsoDeepLink.parse(
          Uri.parse('https://example.com/TRIPSO/?city=Cairo'),
        ),
        isNull,
      );
      expect(
        TripsoDeepLink.parse(
          Uri.parse('https://husseinmohamed99.github.io/other/?city=Cairo'),
        ),
        isNull,
      );
      expect(
        TripsoDeepLink.parse(Uri.parse('tripso://place/Cairo/../secret')),
        isNull,
      );
    });

    testWidgets('بطاقة المشاركة تعرض الهوية والمكان والدعوة للفتح', (
      tester,
    ) async {
      final data = ShareCardData(
        eyebrow: 'Luxor · Egypt',
        title: 'Karnak Temple',
        subtitle: 'A real place from the TRIPSO catalog.',
        meta: 'Luxor, Egypt',
        deepLink: TripsoDeepLink.place(
          cityId: 'Luxor',
          placeId: 'Karnak Temple',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: 360, child: TripsoShareCard(data: data)),
            ),
          ),
        ),
      );

      expect(find.text('TRIPSO'), findsWidgets);
      expect(find.text('Karnak Temple'), findsOneWidget);
      expect(find.text('Open it in TRIPSO'), findsOneWidget);
      expect(data.shareText, contains(data.deepLink.toString()));
    });
  });
}
