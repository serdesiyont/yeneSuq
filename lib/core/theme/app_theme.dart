import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';

class AppType {
  static const _f = 'PlusJakartaSans';
  // Amharic/Ethiopic glyphs fall back here since _f has no Ethiopic coverage.
  static const _fallback = ['NotoSerifEthiopic'];
  static const tabular = [FontFeature.tabularFigures()];

  // Colour-bearing styles are getters so they resolve against the active
  // brightness each build; colourless ones stay const.
  static TextStyle get balance => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    fontFeatures: tabular,
  ).copyWith(color: AppColors.textStrong);

  static TextStyle get h1 => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 24,
    fontWeight: FontWeight.w700,
  ).copyWith(color: AppColors.textStrong);

  static TextStyle get h2 => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 20,
    fontWeight: FontWeight.w600,
  ).copyWith(color: AppColors.textStrong);

  static TextStyle get title => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 17,
    fontWeight: FontWeight.w600,
  ).copyWith(color: AppColors.textStrong);

  static TextStyle get body => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 15,
    height: 1.45,
  ).copyWith(color: AppColors.textBody);

  static TextStyle get bodyStrong => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  ).copyWith(color: AppColors.textStrong);

  static const label = TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  static TextStyle get caption => const TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 13,
  ).copyWith(color: AppColors.textMuted);

  static const micro = TextStyle(
    fontFamily: _f,
    fontFamilyFallback: _fallback,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.6,
  );

  static TextTheme get textTheme => TextTheme(
    displaySmall: balance,
    headlineMedium: h1,
    titleLarge: h2,
    titleMedium: title,
    bodyMedium: body,
    labelLarge: label,
    bodySmall: caption,
  );
}

/// Shared corner radii — rounded, card-forward language (Figma Samples).
class AppRadii {
  static const hero = 24.0;
  static const card = 20.0;
  static const control = 14.0; // buttons, inputs, chips-as-tiles
  static const pill = 999.0;
}

class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0F14281E), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const raised = [
    BoxShadow(color: Color(0x1A14281E), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.lightPrimary,
      primary: AppColors.lightPrimary,
      surface: AppColors.lightSurface,
      error: const Color(0xFFD14343),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lightBackground,
      fontFamily: 'PlusJakartaSans',
      fontFamilyFallback: const ['NotoSerifEthiopic'],
      textTheme: AppType.textTheme,
      cardTheme: const CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.card)),
          side: BorderSide(color: AppColors.lightBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightSurface,
        foregroundColor: AppColors.lightTextStrong,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(
            color: AppColors.lightPrimary,
            width: 1.6,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.darkPrimary,
      primary: AppColors.darkPrimary,
      surface: AppColors.darkSurface,
      error: AppColors.danger,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      fontFamily: 'PlusJakartaSans',
      fontFamilyFallback: const ['NotoSerifEthiopic'],
      textTheme: AppType.textTheme.apply(
        bodyColor: AppColors.darkTextBody,
        displayColor: AppColors.darkTextStrong,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadii.card)),
          side: BorderSide(color: AppColors.darkBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkSurface,
        foregroundColor: AppColors.darkTextStrong,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(
            color: AppColors.darkPrimary,
            width: 1.6,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
