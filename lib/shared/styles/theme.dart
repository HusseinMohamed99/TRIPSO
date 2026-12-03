import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';

/// "Wander" editorial theme.
///
/// The static const names below are kept exactly as they were —
/// [ThemeApp.primaryColor] etc. are used across the app — but they now
/// point at the Wander palette in [TripColors]: primary = sunset orange,
/// secondary = warm white, black = night navy, yellow = gold,
/// blue = deep teal.
///
/// Typography: display headlines in Fraunces (bold), all UI/body text in
/// Outfit (google_fonts ^9).
class ThemeApp {
  static const primaryColor = TripColors.sunset;
  static const secondaryColor = TripColors.warmWhite;
  static const blackPrimary = TripColors.night;
  static const yellowColor = TripColors.gold;
  static const blueColor = TripColors.teal;

  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: TripColors.warmWhite,
    cardColor: TripColors.warmWhite,
    dividerColor: TripColors.lightDivider,
    colorScheme: const ColorScheme.light(
      primary: TripColors.sunset,
      secondary: TripColors.teal,
      surface: TripColors.warmWhite,
      background: TripColors.sand,
      onPrimary: TripColors.warmWhite,
      onSecondary: TripColors.warmWhite,
      onSurface: TripColors.ink,
      onBackground: TripColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: TripColors.warmWhite,
      foregroundColor: TripColors.ink,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: TripColors.warmWhite,
        systemNavigationBarDividerColor: TripColors.warmWhite,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    cardTheme: CardThemeData(
      color: TripColors.warmWhite,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TripColors.sunset,
        foregroundColor: TripColors.warmWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    iconTheme: const IconThemeData(color: TripColors.ink),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.fraunces(
        fontSize: 36.sp,
        fontWeight: FontWeight.bold,
        color: TripColors.ink,
      ),
      displayMedium: GoogleFonts.fraunces(
        fontSize: 30.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: GoogleFonts.fraunces(
        fontSize: 25.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.bold,
      ),
      bodyMedium: GoogleFonts.outfit(
        fontSize: 22.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: GoogleFonts.outfit(
        fontSize: 20.sp,
        fontWeight: FontWeight.w500,
      ),
      displaySmall: GoogleFonts.outfit(
        fontSize: 17.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.w500,
      ),
      titleMedium: GoogleFonts.outfit(
        fontSize: 14.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.w500,
      ),
      titleSmall: GoogleFonts.outfit(
        fontSize: 12.sp,
        color: TripColors.ink,
        fontWeight: FontWeight.w500,
      ),
    ),
  );

  static final ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: primaryColor,
    scaffoldBackgroundColor: TripColors.nightDeep,
    cardColor: TripColors.darkCard,
    dividerColor: TripColors.darkDivider,
    colorScheme: const ColorScheme.dark(
      primary: TripColors.sunset,
      secondary: TripColors.teal,
      surface: TripColors.nightCard,
      background: TripColors.nightDeep,
      onPrimary: TripColors.warmWhite,
      onSecondary: TripColors.warmWhite,
      onSurface: TripColors.sand,
      onBackground: TripColors.sand,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: TripColors.nightDeep,
      foregroundColor: TripColors.sand,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: TripColors.nightDeep,
        systemNavigationBarDividerColor: TripColors.nightCard,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    ),
    cardTheme: CardThemeData(
      color: TripColors.darkCard,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TripColors.sunset,
        foregroundColor: TripColors.warmWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    ),
    iconTheme: const IconThemeData(color: TripColors.sand),
    textTheme: TextTheme(
      displayLarge: GoogleFonts.fraunces(
        fontSize: 36.sp,
        fontWeight: FontWeight.bold,
        color: TripColors.sand,
      ),
      displayMedium: GoogleFonts.fraunces(
        fontSize: 30.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: GoogleFonts.fraunces(
        fontSize: 25.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.bold,
      ),
      bodyMedium: GoogleFonts.outfit(
        fontSize: 22.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: GoogleFonts.outfit(
        fontSize: 20.sp,
        fontWeight: FontWeight.w500,
      ),
      displaySmall: GoogleFonts.outfit(
        fontSize: 17.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.w500,
      ),
      titleMedium: GoogleFonts.outfit(
        fontSize: 14.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.w500,
      ),
      titleSmall: GoogleFonts.outfit(
        fontSize: 12.sp,
        color: TripColors.sand,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
