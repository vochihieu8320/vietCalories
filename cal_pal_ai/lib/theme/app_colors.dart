import 'package:flutter/material.dart';

class AppColors {
  // Cream / warm surfaces
  static const bg = Color(0xFFFAF6EF);
  static const bgSoft = Color(0xFFF3ECDF);
  static const card = Color(0xFFFFFFFF);
  static const cardTint = Color(0xFFFFFBF3);
  static const hover = Color(0xFFF0E9DA);

  // Ink (warm near-black)
  static const ink = Color(0xFF1B1A17);
  static const ink2 = Color(0xFF4A4741);
  static const ink3 = Color(0xFF8A857A);
  static const ink4 = Color(0xFFBDB7A8);

  // Brand green
  static const green = Color(0xFF2F9E44);
  static const greenDeep = Color(0xFF1F7A31);
  static const greenSoft = Color(0xFFE7F4E8);
  static const greenHair = Color(0xFFB8DCBC);

  // Macros
  static const protein = Color(0xFF3B6FB4);
  static const proteinSoft = Color(0xFFE6EEF8);
  static const carbs = Color(0xFFE8841A);
  static const carbsSoft = Color(0xFFFDEFD9);
  static const fat = Color(0xFFB04AAD);
  static const fatSoft = Color(0xFFF6E6F5);
  static const water = Color(0xFF3AA8C9);
  static const waterSoft = Color(0xFFE0F2F7);

  // Feedback
  static const warning = Color(0xFFC78A1E);
  static const warningSoft = Color(0xFFFBF1DB);
  static const danger = Color(0xFFC44141);
  static const dangerSoft = Color(0xFFFBE8E6);

  // Streak / fire
  static const fire = Color(0xFFE8541A);
  static const fire2 = Color(0xFFF5A524);
  static const gold = Color(0xFFD4A017);

  // Borders
  static const line = Color(0xFFEADFC8);
  static const lineStrong = Color(0xFFD9CBAE);
  static const lineSoft = Color(0x0F1B1A17);
}

class AppRadius {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 22.0;
  static const xl = 28.0;
  static const pill = 999.0;
}

class AppShadows {
  static const xs = [
    BoxShadow(color: Color(0x0D4E3F19), offset: Offset(0, 1), blurRadius: 2),
  ];
  static const sm = [
    BoxShadow(color: Color(0x0F4E3F19), offset: Offset(0, 2), blurRadius: 6),
    BoxShadow(color: Color(0x0A4E3F19), offset: Offset(0, 1), blurRadius: 2),
  ];
  static const md = [
    BoxShadow(color: Color(0x144E3F19), offset: Offset(0, 8), blurRadius: 24),
    BoxShadow(color: Color(0x0D4E3F19), offset: Offset(0, 2), blurRadius: 6),
  ];
  static const lg = [
    BoxShadow(color: Color(0x244E3F19), offset: Offset(0, 20), blurRadius: 48),
    BoxShadow(color: Color(0x0F4E3F19), offset: Offset(0, 4), blurRadius: 12),
  ];
  static const pop = [
    BoxShadow(color: Color(0x472F9E44), offset: Offset(0, 14), blurRadius: 30),
  ];
}
