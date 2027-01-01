import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData? _lightUr;
  static ThemeData? _lightEn;
  static ThemeData? _darkUr;
  static ThemeData? _darkEn;

  static TextTheme _buildTextTheme(
    TextTheme base, {
    required bool isUrdu,
    required Color primaryColor,
    required Color mutedColor,
  }) {
    final raw = isUrdu
        ? GoogleFonts.notoSansArabicTextTheme(base)
        : GoogleFonts.interTextTheme(base);

    final ls = isUrdu ? 0.0 : null;
    final lh = isUrdu ? 1.45 : 1.35;

    return raw
        .copyWith(
          displaySmall: raw.displaySmall?.copyWith(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: ls, height: lh),
          headlineMedium: raw.headlineMedium?.copyWith(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: ls, height: lh),
          headlineSmall: raw.headlineSmall?.copyWith(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: ls, height: lh),
          titleLarge: raw.titleLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: ls, height: lh),
          titleMedium: raw.titleMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: ls, height: lh),
          titleSmall: raw.titleSmall?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: ls, height: lh),
          bodyLarge: raw.bodyLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w400, letterSpacing: ls, height: lh),
          bodyMedium: raw.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w400, letterSpacing: ls, height: lh),
          bodySmall: raw.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: mutedColor, letterSpacing: ls, height: lh),
          labelLarge: raw.labelLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: ls),
          labelMedium: raw.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: ls),
        )
        .apply(bodyColor: primaryColor);
  }

  static InputDecorationTheme _buildInputTheme({required bool isDark, required TextTheme textTheme}) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.borderLight;
    final fillColor = isDark ? AppColors.darkSurface : AppColors.cardWhite;
    final focusColor = isDark ? AppColors.goldAccent : AppColors.emeraldPrimary;
    final hintColor = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    OutlineInputBorder border(Color color, [double width = 1.1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(borderColor),
      enabledBorder: border(borderColor),
      focusedBorder: border(focusColor, 1.7),
      errorBorder: border(AppColors.error, 1.2),
      focusedErrorBorder: border(AppColors.error, 1.7),
      hintStyle: textTheme.bodyMedium?.copyWith(color: hintColor, fontSize: 13.5),
      labelStyle: textTheme.bodyMedium?.copyWith(color: hintColor, fontSize: 13.5, fontWeight: FontWeight.w500),
      floatingLabelStyle: textTheme.bodySmall?.copyWith(color: focusColor, fontWeight: FontWeight.w600),
      prefixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.error)) return AppColors.error;
        if (states.contains(WidgetState.focused)) return focusColor;
        return hintColor;
      }),
      suffixIconColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.focused)) return focusColor;
        return hintColor;
      }),
    );
  }

  static ThemeData light({bool isUrdu = true}) {
    if (isUrdu && _lightUr != null) return _lightUr!;
    if (!isUrdu && _lightEn != null) return _lightEn!;

    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(
      base.textTheme,
      isUrdu: isUrdu,
      primaryColor: AppColors.textPrimary,
      mutedColor: AppColors.textSecondary,
    );

    final theme = base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: const ColorScheme.light(
        primary: AppColors.emeraldPrimary,
        secondary: AppColors.forestSecondary,
        tertiary: AppColors.goldAccent,
        surface: AppColors.cardWhite,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cardWhite,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: _buildInputTheme(isDark: false, textTheme: textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.emeraldPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.emeraldPrimary,
          side: const BorderSide(color: AppColors.borderLight, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.cardWhite,
        selectedColor: AppColors.emeraldPrimary,
        side: const BorderSide(color: AppColors.borderLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.borderLight, thickness: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );

    if (isUrdu) {
      _lightUr = theme;
    } else {
      _lightEn = theme;
    }
    return theme;
  }

  static ThemeData dark({bool isUrdu = true}) {
    if (isUrdu && _darkUr != null) return _darkUr!;
    if (!isUrdu && _darkEn != null) return _darkEn!;

    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildTextTheme(
      base.textTheme,
      isUrdu: isUrdu,
      primaryColor: AppColors.darkTextPrimary,
      mutedColor: AppColors.darkTextSecondary,
    );

    final theme = base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.emeraldPrimary,
        secondary: AppColors.goldAccent,
        tertiary: AppColors.goldAccent,
        surface: AppColors.darkCard,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: AppColors.forestSecondary,
        onSurface: AppColors.darkTextPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: _buildInputTheme(isDark: true, textTheme: textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.emeraldPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 14.5, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.goldAccent,
          side: const BorderSide(color: AppColors.darkBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: AppColors.emeraldPrimary,
        side: const BorderSide(color: AppColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 12.5),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.darkBorder, thickness: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );

    if (isUrdu) {
      _darkUr = theme;
    } else {
      _darkEn = theme;
    }
    return theme;
  }
}
