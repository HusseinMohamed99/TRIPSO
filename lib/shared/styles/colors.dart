import 'package:flutter/material.dart';

/// Sunset Explorer palette — the single source of truth for TRIPSO colours.
///
/// Warm travel editorial: sunset orange on warm white in the light theme,
/// deep navy night with sand text in the dark theme. Every other file
/// should use [TripColors] (or the [ThemeApp] aliases in theme.dart),
/// never a hardcoded hex.
class TripColors {
  TripColors._();

  // Brand.
  static const Color sunset = Color(0xFFFF6B35);
  static const Color teal = Color(0xFF0F5257);
  static const Color night = Color(0xFF101820);
  static const Color nightDeep = Color(0xFF0B1520);
  static const Color nightCard = Color(0xFF16222E);
  static const Color sand = Color(0xFFF7EDE2);
  static const Color warmWhite = Color(0xFFFFF9F2);
  static const Color gold = Color(0xFFFFB703);
  static const Color coral = Color(0xFFFF8A65);
  static const Color ink = Color(0xFF1A1A1A);

  // Light theme surfaces.
  static const Color lightBackground = warmWhite;
  static const Color lightCard = warmWhite;
  static const Color lightText = ink;
  static const Color lightTextSecondary = Color(0xFF5C6672);
  static const Color lightDivider = Color(0xFFE8DCCB);

  // Dark theme surfaces — genuinely dark, not a copy of light.
  static const Color darkBackground = nightDeep;
  static const Color darkCard = nightCard;
  static const Color darkText = sand;
  static const Color darkTextSecondary = Color(0xFFC9BBA6);
  static const Color darkDivider = Color(0xFF2A3A48);
}
