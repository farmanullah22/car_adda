import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Official Mardan Adda SaaS Palette (Emerald Green & Gold)
  static const Color emeraldPrimary = Color(0xFF176B45);
  static const Color forestSecondary = Color(0xFF104B35);
  static const Color goldAccent = Color(0xFFD6A84F);

  // Preserved theme aliases mapped to the unified Emerald/Forest/Gold design system
  static const Color primaryNavy = forestSecondary;
  static const Color royalBlue = emeraldPrimary;
  static const Color goldenAccent = goldAccent;

  static const Color lightBackground = Color(0xFFF7F9F8);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFDFE6E2);
  static const Color textPrimary = Color(0xFF202923);
  static const Color textSecondary = Color(0xFF758078);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF0B1612);
  static const Color darkSurface = Color(0xFF12211B);
  static const Color darkCard = Color(0xFF162A22);
  static const Color darkBorder = Color(0xFF243D32);
  static const Color darkTextPrimary = Color(0xFFF1F5F3);
  static const Color darkTextSecondary = Color(0xFF9AA79F);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  static const LinearGradient navyHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF104B35), Color(0xFF145C3E), Color(0xFF176B45)],
  );

  static const LinearGradient goldBadgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD6A84F), Color(0xFFC08E32)],
  );
}
