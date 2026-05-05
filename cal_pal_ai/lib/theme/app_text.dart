import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppText {
  // Display headings (Sora)
  static TextStyle display({
    double size = 30,
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.ink,
    double letterSpacing = -0.8,
    double? height,
  }) =>
      GoogleFonts.sora(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  // Numeric (Sora tabular)
  static TextStyle num({
    double size = 22,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.ink,
    double letterSpacing = -0.5,
    double? height,
  }) =>
      GoogleFonts.sora(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // Body (DM Sans)
  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.ink,
    double letterSpacing = 0,
    double? height,
  }) =>
      GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  // Caption (DM Sans uppercase)
  static TextStyle caption({
    double size = 11,
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.ink3,
    double letterSpacing = 1,
  }) =>
      GoogleFonts.dmSans(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );
}
