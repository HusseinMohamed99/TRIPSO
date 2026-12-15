import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tripso/shared/services/content_quality.dart';
import 'package:tripso/shared/services/verified_image_failures.dart';

void main() {
  test('valid image is admitted; repeated URL is shared', () async {
    var calls = 0;
    final probe = ImageAvailability(
      cachedImageAvailable: (_) async => false,
      client: MockClient((request) async {
        calls++;
        return http.Response(
          'image bytes',
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      }),
    );
    expect(await probe.check('https://photos.example/ok.jpg'), isTrue);
    expect(await probe.check('https://photos.example/ok.jpg'), isTrue);
    expect(calls, 1);
  });
  for (final status in [404, 410]) {
    test('definitively dead photo excluded: $status', () async {
      final probe = ImageAvailability(
        cachedImageAvailable: (_) async => false,
        client: MockClient((_) async => http.Response('error', status)),
      );
      expect(await probe.check('https://photos.example/$status.jpg'), isFalse);
    });
  }
  test('HTTP 200 HTML and zero-byte image are excluded', () async {
    final probe = ImageAvailability(
      cachedImageAvailable: (_) async => false,
      client: MockClient(
        (r) async => http.Response(
          r.url.path.contains('empty') ? '' : 'html',
          200,
          headers: {
            'content-type': r.url.path.contains('empty')
                ? 'image/jpeg'
                : 'text/html',
          },
        ),
      ),
    );
    expect(await probe.check('https://photos.example/not-an-image'), isFalse);
    expect(await probe.check('https://photos.example/empty.jpg'), isFalse);
  });
  test('429 Retry-After prevents repeated requests to that host', () async {
    var calls = 0;
    final probe = ImageAvailability(
      cachedImageAvailable: (_) async => false,
      client: MockClient((_) async {
        calls++;
        return http.Response('limited', 429, headers: {'retry-after': '600'});
      }),
    );
    expect(await probe.check('https://photos.example/a.jpg'), isTrue);
    expect(await probe.check('https://photos.example/b.jpg'), isTrue);
    expect(calls, 1);
  });
  test('a usable cached photo avoids another network request', () async {
    var calls = 0;
    final probe = ImageAvailability(
      cachedImageAvailable: (_) async => true,
      client: MockClient((_) async {
        calls++;
        return http.Response('', 500);
      }),
    );
    expect(await probe.check('https://photos.example/cached.jpg'), isTrue);
    expect(calls, 0);
  });
  for (final status in [400, 403, 500, 503]) {
    test('inconclusive HTTP $status retains content', () async {
      final probe = ImageAvailability(
        cachedImageAvailable: (_) async => false,
        client: MockClient((_) async => http.Response('error', status)),
      );
      expect(await probe.check('https://photos.example/$status.jpg'), isTrue);
    });
  }
  test('DNS failure excludes while a timeout remains eligible', () async {
    for (final dns in [true, false]) {
      final probe = ImageAvailability(
        cachedImageAvailable: (_) async => false,
        client: MockClient(
          (_) async => throw http.ClientException(
            dns ? 'Failed host lookup' : 'Connection timed out',
          ),
        ),
      );
      expect(await probe.check('https://photos.example/photo.jpg'), !dns);
    }
  });
  test(
    'verified definitive failures remain excluded across rate-limited retries',
    () async {
      var calls = 0;
      final probe = ImageAvailability(
        cachedImageAvailable: (_) async => false,
        client: MockClient((_) async {
          calls++;
          return http.Response('limited', 429);
        }),
      );
      expect(verifiedUnavailableImageUrls.length, 28);
      for (final url in verifiedUnavailableImageUrls) {
        expect(await probe.check(url), isFalse);
      }
      expect(calls, 0);
      // Previously unseen rate-limited photos remain eligible.
      expect(await probe.check('https://photos.example/unknown.jpg'), isTrue);
      expect(calls, 1);
    },
  );

  test('landscape cached image validates without zero-height decode', () async {
    // Regression: targetWidth:1 alone computed 1x0 for a 1311x983 cached
    // image and aborted natively (SIGABRT) on cold launch.
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(
      const ui.Rect.fromLTWH(0, 0, 1311, 983),
      ui.Paint()..color = const ui.Color(0xFF2F5D8A),
    );
    final image = await recorder.endRecording().toImage(1311, 983);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    expect(data, isNotNull);
    expect(
      await ImageAvailability.validateImageBytes(data!.buffer.asUint8List()),
      isTrue,
    );
  });
}
