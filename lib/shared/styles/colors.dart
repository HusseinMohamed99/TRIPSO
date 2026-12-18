import 'package:flutter/material.dart';

/// «المسار» (The Route) tokens from DESIGN.md §3 — binding identity.
/// Legacy Atlas names are kept as aliases so existing call sites keep
/// compiling, but every value is the approved Route palette: mist
/// background (never cream), cobalt primary, coral signal, sunny
/// highlights, teal success. No serif, no paper/ink Atlas look.
class TripColors {
  TripColors._();

  // DESIGN.md light tokens.
  static const mist = Color(0xFFEEF3FF);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0B1E3A);
  static const inkSoft = Color(0xFF43597A);
  static const cobalt = Color(0xFF2456E6);
  static const cobaltDeep = Color(0xFF173A9E);
  static const coral = Color(0xFFFF5A3C);
  static const sunny = Color(0xFFFFB020);
  // Sunny dark enough for text on mist/white (WCAG AA normal text).
  static const sunnyText = Color(0xFF8A5A00);
  static const teal = Color(0xFF00A896);
  static const line = Color(0xFFD8E2F5);
  static const chipBg = Color(0xFFE3EBFF);

  // DESIGN.md dark tokens.
  static const night = Color(0xFF071426);
  static const nightSurface = Color(0xFF0E2242);
  static const nightLine = Color(0xFF1E3A66);
  static const paperText = Color(0xFFEDF3FF);
  static const paperSoft = Color(0xFF9FB4D8);

  static const error = Color(0xFFC0392B);
  static const white = Color(0xFFFFFFFF);

  // Semantic slots used by ThemeApp.
  static const lightBackground = mist;
  static const lightCard = surface;
  static const lightText = ink;
  static const lightTextSecondary = inkSoft;
  static const lightDivider = line;
  static const darkBackground = night;
  static const darkCard = nightSurface;
  static const darkText = paperText;
  static const darkTextSecondary = paperSoft;
  static const darkDivider = nightLine;

  // Legacy Atlas names -> Route values (source compatibility only).
  static const paperCream = mist;
  static const paperWhite = surface;
  static const mapInk = ink;
  static const slate = inkSoft;
  static const airmailRed = cobalt;
  static const mapBlue = cobaltDeep;
  static const brass = sunny;
  static const brassText = sunnyText;
  static const deepInk = night;
  static const inkCard = nightSurface;
  static const mutedSand = paperSoft;
  static const darkAirmailRed = Color(0xFF5B82F2);
  static const darkMapBlue = Color(0xFF8FB0FF);
  static const darkBrass = sunny;
  static const success = teal;
  static const sunset = coral;
  static const nightDeep = night;
  static const nightCard = nightSurface;
  static const sand = paperText;
  static const warmWhite = surface;
  static const gold = sunny;
}
