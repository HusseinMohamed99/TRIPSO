import 'dart:math' as math;

import 'package:tripso/shared/services/guided_tour.dart';
import 'package:tripso/shared/services/near_me.dart';

/// Interactive city map math — a schematic Atlas canvas, no map tiles.
///
/// Deliberately tile-free: no third-party tile policy, attribution or
/// new package to worry about, and it works offline. Markers are
/// projected (equirectangular, longitude scaled by cos(latitude))
/// from the same verified coordinates Near Me uses — a place without
/// verified coordinates never gets a marker. North is up; the scale
/// bar is computed from the real projected span at the centre
/// latitude and labelled approximate.
class MapProjection {
  MapProjection(List<VerifiedPoint> points, {this.paddingFraction = 0.14})
    : points = List.unmodifiable(points) {
    if (points.isEmpty) {
      _minLat = _maxLat = _minLng = _maxLng = 0;
      return;
    }
    _minLat = points.map((p) => p.lat).reduce(math.min);
    _maxLat = points.map((p) => p.lat).reduce(math.max);
    _minLng = points.map((p) => p.lng).reduce(math.min);
    _maxLng = points.map((p) => p.lng).reduce(math.max);
    // A single point (or a perfectly straight line) still needs a
    // span to project into: ~1 km box around it.
    if (_maxLat - _minLat < 0.009) {
      final mid = (_maxLat + _minLat) / 2;
      _minLat = mid - 0.0045;
      _maxLat = mid + 0.0045;
    }
    if (_maxLng - _minLng < 0.009) {
      final mid = (_maxLng + _minLng) / 2;
      _minLng = mid - 0.0045;
      _maxLng = mid + 0.0045;
    }
  }

  final List<VerifiedPoint> points;
  final double paddingFraction;
  late double _minLat, _maxLat, _minLng, _maxLng;

  double get centerLat => (_minLat + _maxLat) / 2;
  double get centerLng => (_minLng + _maxLng) / 2;

  /// Projected position as fractions of the canvas (0..1, y down).
  ({double x, double y}) project(VerifiedPoint point) {
    final lngScale = math.cos(centerLat * math.pi / 180);
    final spanX = (_maxLng - _minLng) * lngScale;
    final spanY = _maxLat - _minLat;
    final span = math.max(spanX, spanY);
    final usable = 1 - paddingFraction * 2;
    final x = 0.5 + ((point.lng - centerLng) * lngScale / span) * usable;
    final y = 0.5 - ((point.lat - centerLat) / span) * usable;
    return (x: x.clamp(0.0, 1.0), y: y.clamp(0.0, 1.0));
  }

  /// Real metres spanned by the full canvas width at the centre
  /// latitude (the projection keeps x/y on one shared span, so the
  /// width span in degrees is the larger of the two axis spans).
  double get metersAcrossCanvas {
    final lngScale = math.cos(centerLat * math.pi / 180);
    final spanDegrees = math.max(
      (_maxLng - _minLng) * lngScale,
      _maxLat - _minLat,
    );
    final usable = 1 - paddingFraction * 2;
    final degreesAcross = spanDegrees / usable;
    return distanceMeters(
      centerLat,
      centerLng,
      centerLat,
      centerLng + degreesAcross / lngScale,
    );
  }

  /// A round scale-bar length (100 m … 50 km) that fits in at most a
  /// third of the canvas, with its width as a canvas fraction.
  ({int meters, double fraction}) get scaleBar {
    const nice = [50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000];
    final across = metersAcrossCanvas;
    var chosen = nice.first;
    for (final candidate in nice) {
      if (candidate <= across / 3) chosen = candidate;
    }
    return (meters: chosen, fraction: chosen / across);
  }

  /// Index of the marker nearest a tap (canvas fractions), or null
  /// when the tap is farther than [threshold] from every marker.
  int? nearestMarker(double tapX, double tapY, {double threshold = 0.09}) {
    int? best;
    var bestDistance = double.infinity;
    for (var i = 0; i < points.length; i++) {
      final projected = project(points[i]);
      final dx = projected.x - tapX;
      final dy = projected.y - tapY;
      final distance = math.sqrt(dx * dx + dy * dy);
      if (distance < bestDistance) {
        bestDistance = distance;
        best = i;
      }
    }
    return bestDistance <= threshold ? best : null;
  }
}
