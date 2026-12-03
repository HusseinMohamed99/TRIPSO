import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';

/// TRIPSO v3 shared search bar ("Wander" design tokens).
///
/// Two modes:
/// * read-only (default) — a tappable bar that navigates elsewhere
///   (used on Home, where tapping opens [SearchScreen]);
/// * editable — a real [TextField] wired to a controller (used on the
///   Search screen itself).
class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    this.hintText = 'Where do you want to go?',
    this.readOnly = true,
    this.onTap,
    this.controller,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
  });

  final String hintText;
  final bool readOnly;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52.h,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: TripColors.sunset.withAlpha(60)),
        boxShadow: [
          BoxShadow(
            color: TripColors.night.withAlpha(12),
            blurRadius: 16.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: TripColors.sunset, size: 22.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: readOnly
                ? GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTap,
                    child: Container(
                      alignment: Alignment.centerLeft,
                      height: double.infinity,
                      child: Text(
                        hintText,
                        style: GoogleFonts.outfit(
                          fontSize: 15.sp,
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurface.withAlpha(140),
                        ),
                      ),
                    ),
                  )
                : TextField(
                    controller: controller,
                    autofocus: autofocus,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: GoogleFonts.outfit(
                      fontSize: 15.sp,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: InputDecoration(
                      hintText: hintText,
                      hintStyle: GoogleFonts.outfit(
                        fontSize: 15.sp,
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withAlpha(140),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
          ),
          if (!readOnly && controller != null)
            GestureDetector(
              onTap: onSubmitted == null
                  ? null
                  : () => onSubmitted!(controller!.text),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: TripColors.sunset,
                size: 20.sp,
              ),
            ),
        ],
      ),
    );
  }
}
