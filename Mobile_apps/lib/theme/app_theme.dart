import 'package:flutter/material.dart';

class AppColors {
  // Primary Forest Green (from Reference Image)
  static const Color primary = Color(0xFF075D20);
  static const Color primaryDark = Color(0xFF054919);
  static const Color primaryLight = Color(0xFFE8F5ED);
  static const Color primaryBorder = Color(0xFFBDE3C8);

  // Warm Amber / Apricot Orange Accent (from Reference Image)
  static const Color accent = Color(0xFFF5871F);
  static const Color accentDark = Color(0xFFEA580C);
  static const Color accentLight = Color(0xFFFFF3E6);
  static const Color accentBorder = Color(0xFFFED7AA);

  // Warm Alabaster / Porcelain Canvas (from Reference Image)
  static const Color background = Color(0xFFF9F8F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF4F2EC);
  static const Color cardBorder = Color(0xFFE5E1D8);

  // Typography
  static const Color dark = Color(0xFF17211C);
  static const Color mutedText = Color(0xFF5A655E);
  static const Color lightText = Color(0xFF8A948E);

  // Status
  static const Color alertRed = Color(0xFFE11D48);
  static const Color accentGold = Color(0xFFD97706);
}

class AppTheme {
  static const String fontFamily = 'SF Pro';
  static const List<String> fontFallback = [
    '.SF Pro Display',
    '.SF Pro Text',
    '.SF UI Text',
    '-apple-system',
    'BlinkMacSystemFont',
    'Segoe UI',
    'Roboto',
  ];

  static TextStyle _sfStyle({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.primaryDark,
        surface: AppColors.surface,
        onSurface: AppColors.dark,
      ),
      textTheme: TextTheme(
        displayLarge: _sfStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: AppColors.dark,
          letterSpacing: -0.8,
        ),
        displayMedium: _sfStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.dark,
          letterSpacing: -0.6,
        ),
        titleLarge: _sfStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
          letterSpacing: -0.4,
        ),
        titleMedium: _sfStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
          letterSpacing: -0.2,
        ),
        titleSmall: _sfStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.dark,
        ),
        bodyLarge: _sfStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.dark,
          letterSpacing: -0.2,
        ),
        bodyMedium: _sfStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.mutedText,
          letterSpacing: -0.1,
        ),
        bodySmall: _sfStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.lightText,
        ),
        labelLarge: _sfStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
        ),
        labelMedium: _sfStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.mutedText,
        ),
        labelSmall: _sfStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.dark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _sfStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
          letterSpacing: -0.4,
        ),
        iconTheme: const IconThemeData(color: AppColors.dark),
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: _sfStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        hintStyle: _sfStyle(
          fontSize: 13,
          color: AppColors.lightText,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}
