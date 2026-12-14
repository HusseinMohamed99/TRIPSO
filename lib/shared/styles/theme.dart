import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tripso/shared/styles/colors.dart';

/// Atlas Journal: serif headlines, Outfit reading text, quiet paper surfaces.
class ThemeApp {
  static const primaryColor = TripColors.airmailRed;
  static const secondaryColor = TripColors.paperWhite;
  static const blackPrimary = TripColors.mapInk;
  static const yellowColor = TripColors.brass;
  static const blueColor = TripColors.mapBlue;

  static final ThemeData lightTheme = _theme(Brightness.light);
  static final ThemeData darkTheme = _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final background = dark
        ? TripColors.darkBackground
        : TripColors.lightBackground;
    final surface = dark ? TripColors.darkCard : TripColors.lightCard;
    final ink = dark ? TripColors.darkText : TripColors.lightText;
    final secondary = dark
        ? TripColors.darkTextSecondary
        : TripColors.lightTextSecondary;
    final divider = dark ? TripColors.darkDivider : TripColors.lightDivider;
    final accent = dark ? TripColors.darkAirmailRed : TripColors.airmailRed;
    final blue = dark ? TripColors.darkMapBlue : TripColors.mapBlue;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: accent,
          brightness: brightness,
        ).copyWith(
          primary: accent,
          onPrimary: TripColors.white,
          primaryContainer: surface,
          onPrimaryContainer: ink,
          secondary: blue,
          onSecondary: TripColors.white,
          secondaryContainer: surface,
          onSecondaryContainer: ink,
          tertiary: dark ? TripColors.darkBrass : TripColors.brassText,
          onTertiary: background,
          tertiaryContainer: surface,
          onTertiaryContainer: ink,
          surface: surface,
          onSurface: ink,
          onSurfaceVariant: secondary,
          surfaceDim: background,
          surfaceBright: surface,
          surfaceContainerLowest: background,
          surfaceContainerLow: surface,
          surfaceContainer: surface,
          surfaceContainerHigh: surface,
          surfaceContainerHighest: surface,
          outline: divider,
          outlineVariant: divider,
          error: TripColors.error,
          onError: TripColors.white,
          errorContainer: surface,
          onErrorContainer: TripColors.error,
          inverseSurface: dark ? TripColors.lightCard : TripColors.darkCard,
          onInverseSurface: dark ? TripColors.lightText : TripColors.darkText,
          inversePrimary: dark
              ? TripColors.airmailRed
              : TripColors.darkAirmailRed,
          surfaceTint: Colors.transparent,
        );
    TextStyle body(double size, {Color? color}) =>
        GoogleFonts.outfit(fontSize: size.sp, color: color ?? ink, height: 1.5);
    TextStyle headline(double size) => GoogleFonts.dmSerifDisplay(
      fontSize: size.sp,
      color: ink,
      height: 1.12,
      fontWeight: FontWeight.w400,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      primaryColor: accent,
      scaffoldBackgroundColor: background,
      cardColor: surface,
      dividerColor: divider,
      colorScheme: scheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: headline(22),
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: background,
          systemNavigationBarDividerColor: background,
          statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          statusBarBrightness: brightness,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
          side: BorderSide(color: divider, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: TripColors.white,
          elevation: 0,
          minimumSize: Size(48.w, 48.h),
          textStyle: GoogleFonts.outfit(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: Size(48.w, 48.h),
          side: BorderSide(color: divider, width: 1),
          textStyle: body(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
      ),
      iconTheme: IconThemeData(color: ink),
      textTheme: TextTheme(
        displayLarge: headline(34),
        displayMedium: headline(28),
        // Legacy headline slot; reading copy uses the Outfit slots below.
        bodyLarge: headline(22),
        headlineLarge: headline(34),
        headlineMedium: headline(28),
        headlineSmall: headline(22),
        bodyMedium: body(16),
        bodySmall: body(14, color: secondary),
        displaySmall: body(16),
        titleLarge: body(16),
        titleMedium: body(14),
        titleSmall: body(12),
        labelLarge: body(16),
        labelMedium: body(14),
        labelSmall: body(12, color: secondary),
      ),
    );
  }
}
