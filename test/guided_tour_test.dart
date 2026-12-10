import 'package:flutter_test/flutter_test.dart';
import 'package:tripso/shared/services/guided_tour.dart';

void main() {
  test('nearest point at Khufu coordinates is Khufu', () {
    final p = nearestPoint(29.97917, 31.13417, gizaTourPoints);
    expect(p.id, 'khufu');
    expect(distanceMeters(29.97917, 31.13417, p.lat, p.lng), lessThan(1));
  });
  test('Khufu to Menkaure distance is roughly 1 km', () {
    final d = distanceMeters(29.97917, 31.13417, 29.97250, 31.12833);
    expect(d, inInclusiveRange(800, 1100));
  });
  test('bearing south-west from Khufu to Menkaure', () {
    final b = bearingDegrees(29.97917, 31.13417, 29.97250, 31.12833);
    expect(b, inInclusiveRange(180, 270));
  });
}
