import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

/// Journal heading. A supplied leading numeral is set apart in display type.
/// Unnumbered sections stay unnumbered: no invented sequence or extra labels.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final number = RegExp(r'^(\d+)[.)]?\s+(.+)$').firstMatch(title);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (number != null) ...[
          Text(
            number.group(1)!,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 48.sp,
              height: 1,
              color: theme.colorScheme.primary,
            ),
          ),
          SizedBox(width: 14.w),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                number?.group(2) ?? title,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 22.sp,
                  height: 1.12,
                  fontWeight: FontWeight.w400,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 4.h),
                Text(
                  subtitle!,
                  style: GoogleFonts.outfit(
                    fontSize: 14.sp,
                    height: 1.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onActionTap,
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.primary,
              textStyle: GoogleFonts.outfit(
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}
