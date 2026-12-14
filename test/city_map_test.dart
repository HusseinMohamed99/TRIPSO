import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/city_map.dart';
import 'package:tripso/shared/services/near_me.dart';

void main() {
  final points = NearMe.verifiedPoints(); // Giza trio

  test('markers project inside the canvas, north up', () {
    final projection = MapProjection(points);
    final projected = [for (final p in points) projection.project(p)];
    for (final pos in projected) {
      expect(pos.x, inInclusiveRange(0, 1));
      expect(pos.y, inInclusiveRange(0, 1));
    }
    // Khufu is the northernmost and easternmost: top-right area.
    expect(projected[0].y, lessThan(projected[2].y));
    expect(projected[0].x, greaterThan(projected[2].x));
  });

  test('a single point projects to the centre', () {
    final projection = MapProjection([points.first]);
    final pos = projection.project(points.first);
    expect(pos.x, closeTo(0.5, 0.001));
    expect(pos.y, closeTo(0.5, 0.001));
  });

  test('scale bar is a round length fitting a third of the canvas', () {
    final projection = MapProjection(points);
    final bar = projection.scaleBar;
    expect(bar.meters, greaterThan(0));
    expect(bar.fraction, lessThanOrEqualTo(1 / 3 + 0.001));
    // Giza trio spans ~1 km, so the bar should be a few hundred metres.
    expect(bar.meters, inInclusiveRange(100, 500));
    expect(projection.metersAcrossCanvas, inInclusiveRange(800, 4000));
  });

  test('tap near a marker selects it, far tap selects nothing', () {
    final projection = MapProjection(points);
    final khufu = projection.project(points.first);
    expect(projection.nearestMarker(khufu.x, khufu.y), 0);
    expect(projection.nearestMarker(0.01, 0.99), isNull);
  });

  test('empty points do not crash', () {
    final projection = MapProjection(const []);
    expect(projection.nearestMarker(0.5, 0.5), isNull);
  });
}
