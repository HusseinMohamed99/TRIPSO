import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';
import 'package:tripso/shared/widget/atlas_network_image.dart';
import 'package:tripso/shared/widget/tripso_icon.dart';

/// «المسار» route spine (DESIGN.md §5/§6, preview steps 5/14):
/// a 3px dashed cobalt line with 12px station dots (white core, cobalt
/// ring; the current station coral-filled). Station cards hang off it.
/// The spine is UI sequence, so it follows reading direction
/// (start side); geography inside maps never mirrors.
class RouteSpine extends StatelessWidget {
  const RouteSpine({
    super.key,
    required this.children,
    this.currentIndex = 0,
    this.spacing = 12,
  });

  final List<Widget> children;

  /// Index of the coral-filled "start here" station; -1 for none.
  final int currentIndex;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 32.w,
                  child: CustomPaint(
                    painter: _SpineSegmentPainter(
                      isFirst: i == 0,
                      isLast: i == children.length - 1,
                      isCurrent: i == currentIndex,
                      dark: Theme.of(context).brightness == Brightness.dark,
                    ),
                  ),
                ),
                Expanded(child: children[i]),
              ],
            ),
          ),
          if (i < children.length - 1) SizedBox(height: spacing.h),
        ],
      ],
    );
  }
}

class _SpineSegmentPainter extends CustomPainter {
  const _SpineSegmentPainter({
    required this.isFirst,
    required this.isLast,
    required this.isCurrent,
    required this.dark,
  });

  final bool isFirst;
  final bool isLast;
  final bool isCurrent;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    // Dot centre sits 28px from the card top, matching the preview
    // (station dot aligned with the card's title row).
    const dotY = 28.0;
    final x = size.width / 2;
    final line = Paint()
      ..color = dark ? const Color(0xFF5B82F2) : TripColors.cobalt
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    void dashes(double from, double to) {
      var y = from;
      while (y < to) {
        final end = (y + 7).clamp(from, to);
        canvas.drawLine(Offset(x, y), Offset(x, end), line);
        y += 14;
      }
    }

    if (!isFirst) dashes(0, dotY);
    if (!isLast) dashes(dotY, size.height);
    // 12px station dot: white (night) core, cobalt ring; current coral.
    canvas.drawCircle(
      Offset(x, dotY),
      6,
      Paint()..color = dark ? TripColors.night : TripColors.surface,
    );
    canvas.drawCircle(
      Offset(x, dotY),
      6,
      Paint()
        ..color = isCurrent
            ? TripColors.coral
            : (dark ? const Color(0xFF5B82F2) : TripColors.cobalt)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    if (isCurrent) {
      canvas.drawCircle(
        Offset(x, dotY),
        2.6,
        Paint()..color = TripColors.coral,
      );
    }
  }

  @override
  bool shouldRepaint(_SpineSegmentPainter old) =>
      isFirst != old.isFirst ||
      isLast != old.isLast ||
      isCurrent != old.isCurrent ||
      dark != old.dark;
}

/// One station card hanging off the route spine: real photo thumb,
/// name first, meta second, one trailing chevron (mirrors with
/// reading direction), optional honest tag (e.g. «ابدأ من هنا»).
class StationCard extends StatelessWidget {
  const StationCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.tag,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String imageUrl;
  final String? tag;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(24.r),
      child: InkWell(
        borderRadius: BorderRadius.circular(24.r),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 15.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: theme.dividerColor, width: 1.5),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18.r),
                child: SizedBox(
                  width: 58.w,
                  height: 58.w,
                  child: AtlasNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 17.sp,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty) ...[
                      SizedBox(height: 2.h),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(
                          fontSize: 13.sp,
                          height: 1.45,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (tag != null) ...[
                      SizedBox(height: 6.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: dark
                              ? const Color(0xFF3A2C07)
                              : const Color(0xFFFFF0D2),
                          borderRadius: BorderRadius.circular(999.r),
                        ),
                        child: Text(
                          tag!,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w800,
                            color: dark
                                ? TripColors.sunny
                                : const Color(0xFF8A5D00),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              // Forward chevron follows reading direction (DESIGN §8):
              // Arabic points left, English points right.
              TripsoIcon(
                rtl ? TripsoIconName.chevL : TripsoIconName.chevR,
                size: 22,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
