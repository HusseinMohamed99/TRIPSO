import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// Coordinates, ticket numbers, route codes and temperatures, never UI labels.
class MonoData extends StatelessWidget {
  const MonoData(this.data, {super.key});

  final String data;

  @override
  Widget build(BuildContext context) => Text(
    data,
    style: GoogleFonts.ibmPlexMono(
      fontSize: 12.sp,
      fontWeight: FontWeight.w400,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

/// The journal's one bold motif, drawn at any size without image assets.
class CompassMark extends StatelessWidget {
  const CompassMark({super.key, this.size = 100, this.scaleWithScreen = true});

  final double size;

  /// Fixed image frames already supply logical pixels and need no global scaler.
  final bool scaleWithScreen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: Localizations.localeOf(context).languageCode == 'ar'
          ? 'بوصلة'
          : 'Compass',
      image: true,
      child: SizedBox.square(
        dimension: scaleWithScreen ? size.r : size,
        child: CustomPaint(
          painter: _CompassPainter(
            ink: theme.colorScheme.onSurface,
            red: theme.colorScheme.primary,
            paper: theme.scaffoldBackgroundColor,
          ),
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter({
    required this.ink,
    required this.red,
    required this.paper,
  });

  final Color ink;
  final Color red;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final unit = size.shortestSide / 100;
    final ring = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(centre, 46 * unit, ring);
    canvas.drawCircle(centre, 34 * unit, ring);
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final radius = (i.isEven ? 42 : 34) * unit;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final perpendicular = Offset(-direction.dy, direction.dx);
      final needle = Path()
        ..moveTo(
          centre.dx + direction.dx * radius,
          centre.dy + direction.dy * radius,
        )
        ..lineTo(
          centre.dx + perpendicular.dx * 6 * unit,
          centre.dy + perpendicular.dy * 6 * unit,
        )
        ..lineTo(
          centre.dx - perpendicular.dx * 6 * unit,
          centre.dy - perpendicular.dy * 6 * unit,
        )
        ..close();
      canvas.drawPath(needle, Paint()..color = i == 0 || i == 1 ? red : ink);
    }
    canvas.drawCircle(centre, 6 * unit, Paint()..color = paper);
    canvas.drawCircle(centre, 6 * unit, ring);
  }

  @override
  bool shouldRepaint(_CompassPainter old) =>
      ink != old.ink || red != old.red || paper != old.paper;
}

/// Circular postmark for authentic stamp or ticket data, supplied verbatim.
class StampBadge extends StatelessWidget {
  const StampBadge({super.key, required this.text, this.size = 104});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Transform.rotate(
      angle: -8 * math.pi / 180,
      child: SizedBox.square(
        dimension: size.r,
        child: CustomPaint(
          painter: _PostmarkPainter(accent),
          child: Padding(
            padding: EdgeInsets.all(12.r),
            child: Center(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 12.sp,
                  height: 1.5,
                  fontWeight: FontWeight.w400,
                  color: accent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PostmarkPainter extends CustomPainter {
  const _PostmarkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final circle = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 1,
    );
    const segments = 40;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(
        circle,
        i * 2 * math.pi / segments,
        math.pi / segments,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_PostmarkPainter old) => color != old.color;
}

/// A quiet dashed route rule. Stroke remains one logical pixel at every scale.
class RouteDivider extends StatelessWidget {
  const RouteDivider({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 1,
    child: CustomPaint(painter: _RoutePainter(Theme.of(context).dividerColor)),
  );
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 9) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(math.min(x + 5, size.width), size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_RoutePainter old) => color != old.color;
}

/// Flat ticket shell. The route slot is data; title and subtitle are reading copy.
/// Slots have no fixed height, so real plan names and larger text can wrap.
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.route,
    required this.title,
    required this.subtitle,
  });

  final Widget route;
  final Widget title;
  final Widget subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        border: Border.all(color: theme.dividerColor, width: 1),
        borderRadius: BorderRadius.circular(6.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DefaultTextStyle(
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 12.sp,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  child: route,
                ),
                SizedBox(height: 6.h),
                DefaultTextStyle(
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 22.sp,
                    height: 1.12,
                    color: theme.colorScheme.onSurface,
                  ),
                  child: title,
                ),
              ],
            ),
          ),
          SizedBox(
            height: 24.h,
            child: CustomPaint(
              painter: _PerforationPainter(
                divider: theme.dividerColor,
                paper: theme.scaffoldBackgroundColor,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            child: DefaultTextStyle(
              style: GoogleFonts.outfit(
                fontSize: 14.sp,
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              child: subtitle,
            ),
          ),
        ],
      ),
    );
  }
}

class _PerforationPainter extends CustomPainter {
  const _PerforationPainter({required this.divider, required this.paper});
  final Color divider;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(10.r, size.height / 2 - 1);
    final line = Paint()
      ..color = divider
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (double x = radius + 5; x < size.width - radius - 5; x += 9) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 5, size.width - radius - 5), y),
        line,
      );
    }
    for (final x in [0.0, size.width]) {
      final notch = Rect.fromCircle(center: Offset(x, y), radius: radius);
      canvas.drawCircle(Offset(x, y), radius, Paint()..color = paper);
      canvas.drawArc(
        notch,
        x == 0 ? -math.pi / 2 : math.pi / 2,
        math.pi,
        false,
        line..style = PaintingStyle.stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_PerforationPainter old) =>
      divider != old.divider || paper != old.paper;
}
