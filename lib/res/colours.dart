import 'package:flutter/material.dart';

/// Project colors: the "candy bead" palette. Each one has `.X` / `.borderX` /
/// `.textX` getters in tailwind_ext.g.dart — add all three when adding a color here.
class Colours {
  /// Primary buttons and selected states; white text on it reads at 4.5:1.
  static const Color brand = Color(0xFFD63B62);

  /// The thickness under a primary button, and its pressed color.
  static const Color brandDeep = Color(0xFFA82A4B);

  /// Candy pink, for decoration only, never under text.
  static const Color brandSoft = Color(0xFFFF7A93);

  /// Pink text on white or cream.
  static const Color brandText = Color(0xFFC9305A);

  /// Cream page background and the pegboard dots on it.
  static const Color bg = Color(0xFFFFF6EC);
  static const Color dot = Color(0xFFF1DCC6);

  static const Color card = Color(0xFFFFFFFF);

  /// The thickness under cards and secondary buttons.
  static const Color cardEdge = Color(0xFFF0D9C6);

  static const Color ink = Color(0xFF4A2F2A);
  static const Color inkSub = Color(0xFF8C6557);
  static const Color divider = Color(0xFFF3E4D6);
  static const Color danger = Color(0xFFD9363E);

  static const Color candyYellow = Color(0xFFFFC857);
  static const Color candyYellowDeep = Color(0xFFE0A93A);
  static const Color candyMint = Color(0xFF6CC5A0);
  static const Color candyMintDeep = Color(0xFF4FA583);
  static const Color candySky = Color(0xFF7AA7FF);
  static const Color candySkyDeep = Color(0xFF5B86E0);
}
