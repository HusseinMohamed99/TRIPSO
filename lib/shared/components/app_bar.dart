import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

// Background and foreground inherit the active Atlas AppBarTheme.
PreferredSizeWidget secondaryAppBar() =>
    AppBar(elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 0);

PreferredSizeWidget thirdAppBar() =>
    AppBar(elevation: 0, scrolledUnderElevation: 0, toolbarHeight: 0);

PreferredSizeWidget primaryAppBar({
  required String title,
  required Function() function,
  required Widget iconData,
  Color? titleColor,
  Color? iconColor,
  double? fontSizeTitle,
  FontWeight? fontWeightTitle,
  List<Widget>? actions,
}) => AppBar(
  elevation: 0,
  scrolledUnderElevation: 0,
  titleSpacing: 1,
  centerTitle: false,
  leading: IconButton(onPressed: function, icon: iconData, color: iconColor),
  title: Text(
    title,
    style: GoogleFonts.dmSerifDisplay(
      color: titleColor,
      fontSize: fontSizeTitle ?? 22.sp,
      fontWeight: fontWeightTitle ?? FontWeight.w400,
    ),
  ),
  actions: actions,
);
