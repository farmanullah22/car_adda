import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData? _lightUr;
  static ThemeData? _lightEn;
  static ThemeData? _darkUr;
  static ThemeData? _darkEn;

  static TextTheme _buildTextTheme(TextTheme base, {required bool isUrdu, required Color primaryColor}) {
    final raw = isUrdu
        ? GoogleFonts.notoSansArabicTextTheme(base)
        : GoogleFonts.plusJakartaSansTextTheme(base);

    // Tune line-height and zero out letterSpacing for Urdu so Nastaliq/Naskh ligatures stay crisp
    final ls = isUrdu ? 0.0 : null;
    final lh = isUrdu ? 1.42 : 1.3;

    return raw
        .copyWith(
          displaySmall: raw.displaySmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: ls, height: lh),
          headlineMedium: raw.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: ls, height: lh),
          headlineSmall: raw.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: ls, height: lh),
          titleLarge: raw.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: ls, height: lh),
          titleMedium: raw.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: ls, height: lh),
          titleSmall: raw.titleSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: ls, height: lh),
          bodyLarge: raw.bodyLarge?.copyWith(letterSpacing: ls, height: lh),
          bodyMedium: raw.bodyMedium?.copyWith(letterSpacing: ls, height: lh),
          bodySmall: raw.bodySmall?.copyWith(letterSpacing: ls, height: lh),
          labelLarge: raw.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: ls),
        )
        .apply(
          bodyColor: primaryColor,
          displayColor: primaryColor,
        );
  }

  static InputDecorationTheme _buildInputTheme({required bool isDark, required TextTheme textTheme}) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.borderLight;
    final fillColor = isDark ? AppColors.darkSurface : const Color(0xFFF8FAFC);
    final focusColor = isDark ? AppColors.goldenAccent : AppColors.royalBlue;
    final hintColor = isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

    OutlineInputBorder border(Color color, [double width = 1.1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      floatingLabelBehavior: FloatingLabelBehavior.auto,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(borderColor),
      enabledBorder: border(borderColor),
      focusedBorder: border(focusColor, 1.8),
      errorBorder: border(AppColors.error, 1.2),
      focusedErrorBorder: border(AppColors.error, 1.8),
      hintStyle: textTheme.bodyMedium?.copyWith(color: hintColor, fontSize: 13.5),
      labelStyle: textTheme.bodyMedium?.copyWith(color: hintColor, fontWeight: FontWeight.w600),
      floatingLabelStyle: textTheme.bodySmall?.copyWith(color: focusColor, fontWeight: FontWeight.w800),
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
    final textTheme = _buildTextTheme(base.textTheme, isUrdu: isUrdu, primaryColor: AppColors.textPrimary);

    final theme = base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryNavy,
        secondary: AppColors.royalBlue,
        tertiary: AppColors.goldenAccent,
        surface: AppColors.cardWhite,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cardWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: _buildInputTheme(isDark: false, textTheme: textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryNavy,
          side: const BorderSide(color: AppColors.borderLight, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: textTheme.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primaryNavy,
        side: const BorderSide(color: AppColors.borderLight),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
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
    final textTheme = _buildTextTheme(base.textTheme, isUrdu: isUrdu, primaryColor: AppColors.darkTextPrimary);

    final theme = base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.royalBlue,
        secondary: AppColors.goldenAccent,
        tertiary: AppColors.goldenAccent,
        surface: AppColors.darkCard,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: AppColors.primaryNavy,
        onSurface: AppColors.darkTextPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkTextPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          color: AppColors.darkTextPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: _buildInputTheme(isDark: true, textTheme: textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkTextPrimary,
          side: const BorderSide(color: AppColors.darkBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: textTheme.labelLarge,
        ),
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
