import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primaryNavy = Color(0xFF10243A);
  static const Color royalBlue = Color(0xFF2563EB);
  static const Color goldenAccent = Color(0xFFF5B544);
  static const Color lightBackground = Color(0xFFF7F9FC);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF10243A);
  static const Color textSecondary = Color(0xFF64748B);

  // Dark Mode Palette
  static const Color darkBackground = Color(0xFF0B1623);
  static const Color darkSurface = Color(0xFF132337);
  static const Color darkCard = Color(0xFF182C44);
  static const Color darkBorder = Color(0xFF27405E);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Semantic
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  static const LinearGradient navyHeroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10243A), Color(0xFF1A3A5C), Color(0xFF2563EB)],
  );

  static const LinearGradient goldBadgeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF5B544), Color(0xFFE59A1A)],
  );
}
