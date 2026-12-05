import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';

Widget defaultMaterialButton({
  required Function() function,
  required String text,
  double? width,
  double? height,
  double? radius,
  bool isUpperCase = false,
  Color? color,
  Function? onTap,
}) => Builder(
  builder: (context) => SizedBox(
    width: width?.w ?? 320.w,
    height: height?.h ?? 48.h,
    child: MaterialButton(
      onPressed: function,
      color: color ?? Theme.of(context).colorScheme.primary,
      textColor: TripColors.white,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius?.r ?? 14.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(
        child: Text(
          isUpperCase ? text.toUpperCase() : text,
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 16.sp,
            color: TripColors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  ),
);

Widget defaultButton({
  required Function() function,
  required Widget widget,
  double? width,
  double? height,
  double? radius,
  bool isUpperCase = false,
  Color? color,
  Function? onTap,
}) => Builder(
  builder: (context) => SizedBox(
    width: width?.w ?? 310.w,
    height: height?.h ?? 48.h,
    child: MaterialButton(
      onPressed: function,
      color: color ?? Theme.of(context).colorScheme.primary,
      textColor: TripColors.white,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius?.r ?? 14.r),
      ),
      clipBehavior: Clip.antiAlias,
      child: FittedBox(child: widget),
    ),
  ),
);
