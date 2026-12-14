import 'package:flutter/material.dart';

/// Atlas Journal tokens. All colour literals belong here.
class TripColors {
  TripColors._();

  static const paperCream = Color(0xFFFAF5EC);
  static const paperWhite = Color(0xFFFFFDF8);
  static const mapInk = Color(0xFF1B2A41);
  static const slate = Color(0xFF5B6B7F);
  static const airmailRed = Color(0xFFD64541);
  static const mapBlue = Color(0xFF2F5D8A);
  static const brass = Color(0xFFB98A2F); // decoration/stars only (2.87:1)
  // Brass dark enough for text on paperCream: 4.94:1 (WCAG AA normal text).
  static const brassText = Color(0xFF8A6414);
  static const deepInk = Color(0xFF101A2C);
  static const inkCard = Color(0xFF1A2942);
  static const paperText = Color(0xFFF2EAD9);
  static const mutedSand = Color(0xFFA9B4C4);
  static const darkAirmailRed = Color(0xFFE05A54);
  static const darkMapBlue = Color(0xFF6E9CC4);
  static const darkBrass = Color(0xFFD2A94E);
  static const success = Color(0xFF2E7D5B);
  static const error = Color(0xFFC0392B);
  static const white = Color(0xFFFFFFFF);

  static const lightBackground = paperCream;
  static const lightCard = paperWhite;
  static const lightText = mapInk;
  static const lightTextSecondary = slate;
  // 12% ink, rounded to the nearest 8-bit alpha value.
  static const lightDivider = Color(0x1F1B2A41);
  static const darkBackground = deepInk;
  static const darkCard = inkCard;
  static const darkText = paperText;
  static const darkTextSecondary = mutedSand;
  static const darkDivider = Color(0x1FF2EAD9);

  // Deprecated legacy names: sunset and teal remain for source compatibility.
  // New UI must use semantic Atlas tokens or the active ColorScheme.
  static const sunset = airmailRed;
  static const teal = mapBlue;
  static const night = deepInk;
  static const nightDeep = deepInk;
  static const nightCard = inkCard;
  static const sand = paperText;
  static const warmWhite = paperWhite;
  static const gold = brass;
  static const coral = darkAirmailRed;
  static const ink = mapInk;
}
