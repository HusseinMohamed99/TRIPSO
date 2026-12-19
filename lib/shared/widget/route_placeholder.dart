import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// «المسار» identity empty/placeholder state (DESIGN.md §1/§9): a dashed
/// cobalt route with teal/sunny/coral station dots behind a duotone icon
/// tile — never a broken-image look, no image asset involved, so it
/// renders identically offline and in tests. The route motif is
/// geography: it keeps the same physical direction in Arabic and
/// English (DESIGN.md §8), hence the fixed LTR painter.
class RoutePlaceholder extends StatelessWidget {
  const RoutePlaceholder({
    super.key,
    this.icon = TripsoIconName.route,
    this.title,
    this.message,
  });

  final TripsoIconName icon;
  final String? title;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Semantics(
      image: true,
      label: title,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: dark ? TripColors.nightSurface : TripColors.chipBg,
          border: Border.all(
            color: dark ? TripColors.nightLine : TripColors.line,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned.fill(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: CustomPaint(painter: _RouteMotifPainter()),
              ),
            ),
            // Compact form for short frames (capture size, small
            // phones): smaller tile, message dropped first — the
            // placeholder must never overflow its frame.
            LayoutBuilder(
              builder: (context, constraints) {
                final compact =
                    constraints.maxHeight.isFinite &&
                    constraints.maxHeight < 280;
                final tile = compact ? 64.0 : 104.0;
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: compact ? 12 : 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: tile,
                          height: tile,
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xFF12295C)
                                : TripColors.surface,
                            borderRadius: BorderRadius.circular(
                              compact ? 22 : 34,
                            ),
                            border: Border.all(
                              color: dark
                                  ? TripColors.nightLine
                                  : TripColors.line,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: TripsoIcon(icon, size: compact ? 34 : 54),
                        ),
                        if (title != null || message != null) ...[
                          SizedBox(height: compact ? 10 : 16),
                          // Solid backdrop: the dashed route motif must
                          // never cross the explanatory copy (final trial).
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: dark
                                  ? TripColors.nightSurface
                                  : TripColors.chipBg,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (title != null)
                                  Text(
                                    title!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      height: 1.2,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                if (message != null && !compact) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    message!,
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.outfit(
                                      fontSize: 14,
                                      height: 1.6,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Dashed route rising from a teal start station through a sunny station
/// to a coral pin station (appmark journey, DESIGN.md §13).
class _RouteMotifPainter extends CustomPainter {
  const _RouteMotifPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final start = Offset(size.width * 0.08, size.height * 0.86);
    final mid = Offset(size.width * 0.5, size.height * 0.52);
    final end = Offset(size.width * 0.92, size.height * 0.14);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.92,
        size.width * 0.3,
        size.height * 0.42,
        mid.dx,
        mid.dy,
      )
      ..cubicTo(
        size.width * 0.7,
        size.height * 0.62,
        size.width * 0.66,
        size.height * 0.1,
        end.dx,
        end.dy,
      );
    final dashPaint = Paint()
      ..color = TripColors.cobalt
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final ui.PathMetric metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + 7).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), dashPaint);
        distance += 14;
      }
    }
    void station(Offset centre, Color ring, {bool filled = false}) {
      canvas.drawCircle(
        centre,
        9,
        Paint()..color = filled ? ring : TripColors.surface,
      );
      canvas.drawCircle(
        centre,
        9,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      if (!filled) {
        canvas.drawCircle(centre, 3, Paint()..color = ring);
      }
    }

    station(start, TripColors.teal);
    station(mid, TripColors.sunny);
    station(end, TripColors.coral, filled: true);
  }

  @override
  bool shouldRepaint(_RouteMotifPainter oldDelegate) => false;
}

/// Route-spine days motif for the planner empty state: day station cards
/// hanging off a dashed cobalt spine (DESIGN.md §5/§6). The spine sits
/// at the reading-start side, so it mirrors with language like the
/// preview (right in Arabic, left in English); station order follows
/// reading direction. Labels are supplied by the caller (localized).
class RouteSpineDays extends StatelessWidget {
  const RouteSpineDays({super.key, required this.dayLabels});

  final List<String> dayLabels;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      children: [
        for (var i = 0; i < dayLabels.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      const SizedBox(height: 18),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == 0
                              ? TripColors.coral
                              : (dark
                                    ? TripColors.nightSurface
                                    : TripColors.surface),
                          border: Border.all(
                            color: i == 0
                                ? TripColors.coral
                                : TripColors.cobalt,
                            width: 3,
                          ),
                        ),
                      ),
                      if (i < dayLabels.length - 1)
                        const Expanded(
                          child: CustomPaint(
                            size: Size(3, double.infinity),
                            painter: _SpinePainter(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: i < dayLabels.length - 1 ? 12 : 0,
                    ),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        border: Border.all(
                          color: dark ? TripColors.nightLine : TripColors.line,
                          width: 1.5,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          TripsoIcon(
                            i == 0
                                ? TripsoIconName.pin
                                : TripsoIconName.station,
                            size: 25,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dayLabels[i],
                              style: GoogleFonts.outfit(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SpinePainter extends CustomPainter {
  const _SpinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TripColors.cobalt
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (double y = 4; y < size.height; y += 14) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + 7).clamp(0.0, size.height)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SpinePainter oldDelegate) => false;
}
