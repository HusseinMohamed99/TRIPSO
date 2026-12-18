import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Appmark route motif (DESIGN.md §7/§13): a dotted route rising from a
/// teal start station through a sunny station to a coral pin. Replaces
/// the old compass/stamp motifs on splash and onboarding.
///
/// Geography never mirrors (§8): the pin stays top-right and the route
/// rises left-to-right in both Arabic and English, so the painter uses
/// physical coordinates and ignores [Directionality].
class AppmarkRouteMotif extends StatelessWidget {
  const AppmarkRouteMotif({
    super.key,
    this.size = 160,
    this.progress = 1,
    this.tile = false,
    this.semanticLabel,
  });

  /// Width in logical pixels; height follows the appmark ratio.
  final double size;

  /// 0..1 route draw-on (splash reveal); 1 = fully drawn.
  final double progress;

  /// Cobalt gradient rounded square with a sunny ring, like the app icon.
  final bool tile;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final label =
        semanticLabel ??
        (Localizations.localeOf(context).languageCode == 'ar'
            ? 'مسار TRIPSO من محطة البداية لعلامة الوجهة'
            : 'TRIPSO route from the start station to the destination pin');
    return Semantics(
      label: label,
      image: true,
      child: SizedBox(
        width: size,
        height: size * 0.82,
        child: CustomPaint(
          painter: _RouteMotifPainter(
            progress: progress.clamp(0, 1),
            tile: tile,
          ),
        ),
      ),
    );
  }
}

class _RouteMotifPainter extends CustomPainter {
  const _RouteMotifPainter({required this.progress, required this.tile});

  final double progress;
  final bool tile;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (tile) {
      final rect = RRect.fromRectAndRadius(
        Offset.zero & size,
        Radius.circular(w * 0.24),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [TripColors.cobalt, TripColors.cobaltDeep],
          ).createShader(Offset.zero & size),
      );
      canvas.drawRRect(
        rect.deflate(w * 0.035),
        Paint()
          ..color = TripColors.sunny
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.022,
      );
    }

    // Route geometry in unit space, scaled to the box. Pin top-right,
    // start bottom-left — physical, never mirrored.
    Offset at(double x, double y) => Offset(x * w, y * h);
    final start = at(0.16, 0.84);
    final sunnyStation = at(0.46, 0.58);
    final pinTip = at(0.80, 0.34);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        at(0.30, 0.62).dx,
        at(0.30, 0.62).dy,
        at(0.34, 0.72).dx,
        at(0.34, 0.72).dy,
        sunnyStation.dx,
        sunnyStation.dy,
      )
      ..cubicTo(
        at(0.58, 0.44).dx,
        at(0.58, 0.44).dy,
        at(0.66, 0.50).dx,
        at(0.66, 0.50).dy,
        pinTip.dx,
        pinTip.dy,
      );

    // Dotted route: round dots along the path, revealed by progress.
    final metric = path.computeMetrics().first;
    final dotPaint = Paint()
      ..color = tile ? TripColors.white : TripColors.cobalt;
    final step = w * 0.085;
    final reveal = metric.length * progress;
    for (var d = step * 0.4; d <= reveal; d += step) {
      final tangent = metric.getTangentForOffset(d);
      if (tangent == null) break;
      canvas.drawCircle(tangent.position, w * 0.026, dotPaint);
    }

    if (progress <= 0) return;
    final stationProgress = Curves.easeOut.transform(
      (progress / 0.45).clamp(0, 1),
    );
    // Teal start station: white core, teal ring.
    canvas.drawCircle(
      start,
      w * 0.075 * stationProgress,
      Paint()..color = TripColors.white,
    );
    canvas.drawCircle(
      start,
      w * 0.075 * stationProgress,
      Paint()
        ..color = TripColors.teal
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.038,
    );
    // Sunny station: filled sunny, white core.
    if (progress > 0.35) {
      final p = Curves.easeOutBack.transform(
        ((progress - 0.35) / 0.4).clamp(0, 1),
      );
      canvas.drawCircle(
        sunnyStation,
        w * 0.052 * p,
        Paint()..color = TripColors.sunny,
      );
      canvas.drawCircle(
        sunnyStation,
        w * 0.022 * p,
        Paint()..color = TripColors.white,
      );
    }
    // Coral pin dropping onto the route end.
    if (progress > 0.65) {
      final p = Curves.easeOutBack.transform(
        ((progress - 0.65) / 0.35).clamp(0, 1),
      );
      final r = w * 0.105 * p;
      final centre = Offset(pinTip.dx, pinTip.dy - r * 0.92);
      final pin = Path()
        ..moveTo(pinTip.dx, pinTip.dy)
        ..quadraticBezierTo(
          centre.dx - r,
          centre.dy + r * 0.35,
          centre.dx - r,
          centre.dy,
        )
        ..arcToPoint(
          Offset(centre.dx + r, centre.dy),
          radius: Radius.circular(r),
          clockwise: true,
        )
        ..quadraticBezierTo(
          centre.dx + r,
          centre.dy + r * 0.35,
          pinTip.dx,
          pinTip.dy,
        )
        ..close();
      canvas.drawPath(pin, Paint()..color = TripColors.coral);
      canvas.drawCircle(centre, r * 0.42, Paint()..color = TripColors.white);
      // Ground shadow dot under the tip.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(pinTip.dx, pinTip.dy + h * 0.035),
          width: w * 0.11 * math.min(p, 1),
          height: h * 0.028,
        ),
        Paint()
          ..color = (tile ? TripColors.white : TripColors.cobalt).withValues(
            alpha: 0.25,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_RouteMotifPainter old) =>
      progress != old.progress || tile != old.tile;
}
