import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/guided_tour.dart';
import 'package:tripso/shared/services/landmark_lens.dart';

void main() {
  final giza = gizaTourPoints.first;

  test('confident pyramid label from gallery matches, no GPS claimed', () {
    final m = matchLandmark({'pyramid': 0.92, 'sky': 0.8});
    expect(m.verdict, LensVerdict.sure);
    expect(m.isSure, isTrue);
    expect(m.entry!.id, 'pyramid');
    expect(m.locationAgrees, isNull);
    expect(m.siteDistanceMeters, isNull);
    expect(m.topLabels.first.$1, 'pyramid');
  });

  test('camera GPS at Giza agrees with pyramid label', () {
    final m = matchLandmark(
      {'pyramid': 0.9},
      context: CaptureContext(
        source: CaptureSource.camera,
        lat: giza.lat,
        lng: giza.lng,
        accuracyMeters: 12,
      ),
    );
    expect(m.verdict, LensVerdict.sure);
    expect(m.locationAgrees, isTrue);
    expect(m.siteDistanceMeters, lessThan(100));
  });

  test('camera GPS far from Giza downgrades pyramid to possible', () {
    // Cairo airport area is ~35 km from Giza (inside the grey zone);
    // Luxor is ~500 km away and must contradict.
    final m = matchLandmark(
      {'pyramid': 0.95},
      context: const CaptureContext(
        source: CaptureSource.camera,
        lat: 25.6872,
        lng: 32.6396,
      ),
    );
    expect(m.verdict, LensVerdict.possible);
    expect(m.isSure, isFalse);
    expect(m.locationAgrees, isFalse);
    expect(m.entry!.id, 'pyramid');
  });

  test('gallery GPS is never used as evidence', () {
    final m = matchLandmark(
      {'pyramid': 0.95},
      context: const CaptureContext(
        source: CaptureSource.gallery,
        lat: 25.6872,
        lng: 32.6396,
      ),
    );
    expect(m.locationAgrees, isNull);
    expect(m.siteDistanceMeters, isNull);
    expect(m.verdict, LensVerdict.sure);
  });

  test('weak label is possible, unknown or tiny label is not sure', () {
    final weak = matchLandmark({'statue': 0.5});
    expect(weak.verdict, LensVerdict.possible);
    expect(weak.entry!.id, 'statue');

    expect(matchLandmark({'pyramid': 0.3}).verdict, LensVerdict.notSure);
    expect(matchLandmark({'pyramid': 0.3}).entry, isNull);
    expect(matchLandmark({'cat': 0.99}).verdict, LensVerdict.notSure);
    expect(matchLandmark(const {}).verdict, LensVerdict.notSure);
  });

  test('generic temple/statue entries have no single site to confirm', () {
    for (final entry in landmarkCatalog) {
      if (entry.id == 'temple' || entry.id == 'statue') {
        expect(entry.hasSite, isFalse, reason: entry.id);
      } else {
        expect(entry.hasSite, isTrue, reason: entry.id);
        expect(entry.siteNameEn, 'Giza Plateau');
      }
    }
    final m = matchLandmark(
      {'temple': 0.9},
      context: CaptureContext(
        source: CaptureSource.camera,
        lat: giza.lat,
        lng: giza.lng,
      ),
    );
    expect(m.locationAgrees, isNull);
    expect(m.verdict, LensVerdict.sure);
  });
}
