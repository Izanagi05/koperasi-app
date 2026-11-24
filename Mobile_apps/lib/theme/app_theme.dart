import 'package:flutter/material.dart';

class AppColors {
  // Fresh Clean Emerald & Jade Palette (#09A46E as Primary, #31B285 as Secondary)
  static const Color primary = Color(0xFF09A46E);         // Primary Vibrant Emerald
  static const Color secondary = Color(0xFF31B285);       // Secondary Fresh Soft Mint Jade
  static const Color primaryDark = Color(0xFF067A51);     // Deep Elegant Forest (for contrast/borders)
  static const Color primaryMedium = Color(0xFF1E9B71);   // Mid-tone Jade for smooth gradient blends
  static const Color primaryLight = Color(0xFFEFFBF6);    // Super Soft Mint Tint (airy, soothing)
  static const Color primaryBorder = Color(0xFFCCEFE1);   // Light Mint Border (crisp, subtle)

  // Soft Warm Apricot Accent (Gentle, Not Blinding)
  static const Color accent = Color(0xFFF59E0B);
  static const Color accentDark = Color(0xFFD97706);
  static const Color accentLight = Color(0xFFFFFBEB);
  static const Color accentBorder = Color(0xFFFDE68A);

  // Modern Clean Canvas & Whitespace Surfaces (60% Neutral Off-White / Slate)
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color cardBorder = Color(0xFFE2E8F0);

  // Readable Slate & Dark Typography (Gentle contrast, No Harsh Black)
  static const Color dark = Color(0xFF0F172A);
  static const Color textMain = Color(0xFF1E293B);
  static const Color mutedText = Color(0xFF475569);
  static const Color lightText = Color(0xFF94A3B8);

  // Premium Clean Gradients combining #09A46E & #31B285
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [primaryDark, primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Status
  static const Color alertRed = Color(0xFFE11D48);
  static const Color accentGold = Color(0xFFD97706);
}

class iOSTypography {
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

  static TextStyle _base({
    required double fontSize,
    required FontWeight fontWeight,
    required double height,
    required double letterSpacing,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? AppColors.dark,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  // 1. Large Title (26pt, w600, Line Height: 32pt [height: 32/26], Letter Spacing: -0.5)
  // Penggunaan: Saldo utama / hero balance
  static TextStyle largeTitle({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 26, fontWeight: weight, height: 32 / 26, letterSpacing: -0.5, color: color);

  // 2. Title 1 (24pt, w600, Line Height: 30pt [height: 30/24], Letter Spacing: -0.4)
  // Penggunaan: Judul modal / headline utama
  static TextStyle title1({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 24, fontWeight: weight, height: 30 / 24, letterSpacing: -0.4, color: color);

  // 3. Title 2 (20pt, w600, Line Height: 26pt [height: 26/20], Letter Spacing: -0.3)
  // Penggunaan: Nominal kartu metrik
  static TextStyle title2({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 20, fontWeight: weight, height: 26 / 20, letterSpacing: -0.3, color: color);

  // 4. Title 3 (18pt, w600, Line Height: 24pt [height: 24/18], Letter Spacing: -0.2)
  // Penggunaan: Judul seksi kartu
  static TextStyle title3({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 18, fontWeight: weight, height: 24 / 18, letterSpacing: -0.2, color: color);

  // 5. Headline (16pt, w600, Line Height: 22pt [height: 22/16], Letter Spacing: -0.2)
  // Penggunaan: Salam pengguna, judul grup
  static TextStyle headline({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 16, fontWeight: weight, height: 22 / 16, letterSpacing: -0.2, color: color);

  // 6. Body (15pt, w400, Line Height: 21pt [height: 21/15], Letter Spacing: -0.2)
  // Penggunaan: Teks paragraf utama
  static TextStyle body({Color? color, FontWeight weight = FontWeight.w400}) =>
      _base(fontSize: 15, fontWeight: weight, height: 21 / 15, letterSpacing: -0.2, color: color);

  // 7. Callout (14pt, w500, Line Height: 20pt [height: 20/14], Letter Spacing: -0.1)
  // Penggunaan: Angka transaksi, item utama
  static TextStyle callout({Color? color, FontWeight weight = FontWeight.w500}) =>
      _base(fontSize: 14, fontWeight: weight, height: 20 / 14, letterSpacing: -0.1, color: color);

  // 8. Subhead (14pt, w400/w500, Line Height: 19pt [height: 19/14], Letter Spacing: 0.0)
  // Penggunaan: Subjudul kartu, item menu
  static TextStyle subhead({Color? color, FontWeight weight = FontWeight.w400}) =>
      _base(fontSize: 14, fontWeight: weight, height: 19 / 14, letterSpacing: 0.0, color: color);

  // 9. Footnote (12pt, w400/w500, Line Height: 16pt [height: 16/12], Letter Spacing: 0.0)
  // Penggunaan: Deskripsi, tanggal, label seksi
  static TextStyle footnote({Color? color, FontWeight weight = FontWeight.w400}) =>
      _base(fontSize: 12, fontWeight: weight, height: 16 / 12, letterSpacing: 0.0, color: color);

  // 10. Caption 1 (12pt, w400/w500, Line Height: 16pt [height: 16/12], Letter Spacing: 0.0)
  // Penggunaan: Keterangan bantu, tautan kecil
  static TextStyle caption1({Color? color, FontWeight weight = FontWeight.w400}) =>
      _base(fontSize: 12, fontWeight: weight, height: 16 / 12, letterSpacing: 0.0, color: color);

  // 11. Caption 2 (11pt, w600, Line Height: 14pt [height: 14/11], Letter Spacing: 0.1)
  // Penggunaan: Metadata ringkas, label kecil
  static TextStyle caption2({Color? color, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: 11, fontWeight: weight, height: 14 / 11, letterSpacing: 0.1, color: color);

  // ==========================================
  // Special FinTech / Neobank Utility Styles
  // ==========================================

  // Hero Display Balance (26pt, w600, Line Height: 32pt, Letter Spacing: -0.5)
  static TextStyle heroBalance({Color? color, FontWeight weight = FontWeight.w600}) =>
      largeTitle(color: color, weight: weight);

  // Card Metric (20pt, w600, Line Height: 26pt, Letter Spacing: -0.3)
  static TextStyle cardMetric({Color? color, FontWeight weight = FontWeight.w600}) =>
      title2(color: color, weight: weight);

  // Section Header (12pt, w500, Line Height: 16pt, Letter Spacing: 0.0)
  static TextStyle sectionHeader({Color? color, FontWeight weight = FontWeight.w500}) =>
      footnote(color: color ?? AppColors.mutedText, weight: weight);

  // Button Label (15pt, w600, Line Height: 21pt, Letter Spacing: -0.2)
  static TextStyle button({Color? color, double fontSize = 15, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: fontSize, fontWeight: weight, height: 21 / fontSize, letterSpacing: -0.2, color: color ?? Colors.white);

  // Status / Pill Label (11pt, w600, Line Height: 14pt, Letter Spacing: 0.1)
  static TextStyle pill({Color? color, double fontSize = 11, FontWeight weight = FontWeight.w600}) =>
      _base(fontSize: fontSize, fontWeight: weight, height: 14 / fontSize, letterSpacing: 0.1, color: color);
}

class AppTheme {
  static const String fontFamily = iOSTypography.fontFamily;
  static const List<String> fontFallback = iOSTypography.fontFallback;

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
        secondary: AppColors.secondary,
        surface: AppColors.surface,
        onSurface: AppColors.dark,
      ),
      textTheme: TextTheme(
        displayLarge: iOSTypography.largeTitle(),
        displayMedium: iOSTypography.title1(),
        displaySmall: iOSTypography.title2(),
        headlineMedium: iOSTypography.title3(),
        headlineSmall: iOSTypography.headline(),
        titleLarge: iOSTypography.headline(),
        titleMedium: iOSTypography.callout(weight: FontWeight.w600),
        titleSmall: iOSTypography.subhead(weight: FontWeight.w600),
        bodyLarge: iOSTypography.body(),
        bodyMedium: iOSTypography.callout(),
        bodySmall: iOSTypography.subhead(color: AppColors.mutedText),
        labelLarge: iOSTypography.button(),
        labelMedium: iOSTypography.footnote(weight: FontWeight.w600),
        labelSmall: iOSTypography.caption2(),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.dark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: iOSTypography.headline(color: AppColors.dark),
        iconTheme: const IconThemeData(color: AppColors.dark),
      ),
      cardTheme: CardThemeData(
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
          iconColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          minimumSize: const Size(64, 48),
          alignment: Alignment.center,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: iOSTypography.button(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.dark,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          minimumSize: const Size(64, 48),
          alignment: Alignment.center,
          side: const BorderSide(color: AppColors.cardBorder, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: iOSTypography.button(color: AppColors.dark),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          alignment: Alignment.center,
          textStyle: iOSTypography.callout(color: AppColors.primary, weight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        hintStyle: iOSTypography.footnote(color: AppColors.lightText),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
    );
  }
}
