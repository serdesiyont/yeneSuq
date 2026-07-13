import 'package:flutter/material.dart';

/// Theme-aware palette. Every UI colour resolves through [isDark], which the
/// app sets from the persisted theme mode before building. Light values are the
/// original design; dark values are hand-tuned complements (not a system
/// invert). Brand/status names stay stable; the c-prefixed getters cover the
/// accent hexes the screens use directly.
class AppColors {
  static Brightness _brightness = Brightness.light;
  static bool get isDark => _brightness == Brightness.dark;
  static set brightness(Brightness b) => _brightness = b;

  // ── Explicit light/dark constants (used by ThemeData, which must be stable
  //    regardless of the current global brightness) ──
  static const lightBackground = Color(0xFFF6F8F6);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurface2 = Color(0xFFEEF2EE);
  static const lightBorder = Color(0xFFE1E6E1);
  static const lightTextStrong = Color(0xFF16201A);
  static const lightTextBody = Color(0xFF2E3A32);
  static const lightTextMuted = Color(0xFF647067);
  static const lightPrimary = Color(0xFF1B7A43);

  static const darkBackground = Color(0xFF0E1411);
  static const darkSurface = Color(0xFF16201A);
  static const darkSurface2 = Color(0xFF1E2A22);
  static const darkBorder = Color(0xFF2A382F);
  static const darkTextStrong = Color(0xFFEAF1EC);
  static const darkTextBody = Color(0xFFD2DCD6);
  static const darkTextMuted = Color(0xFF9DABA1);
  static const darkPrimary = Color(0xFF3FB570);
  static const darkAccent = Color(0xFFEEBE5E);

  // ── Neutrals (dynamic) ──
  static Color get background => isDark ? darkBackground : lightBackground;
  static Color get surface => isDark ? darkSurface : lightSurface;
  static Color get surface2 => isDark ? darkSurface2 : lightSurface2;
  static Color get border => isDark ? darkBorder : lightBorder;
  static Color get textStrong => isDark ? darkTextStrong : lightTextStrong;
  static Color get textBody => isDark ? darkTextBody : lightTextBody;
  static Color get textMuted => isDark ? darkTextMuted : lightTextMuted;
  static Color get textFaint => isDark ? const Color(0xFF6E7C72) : const Color(0xFF97A29A);

  // ── Brand (dynamic — brightens in dark) ──
  static Color get primary => isDark ? darkPrimary : lightPrimary;
  static Color get primaryDark => isDark ? const Color(0xFF2A9D58) : const Color(0xFF115E33);
  static Color get primaryBright => isDark ? const Color(0xFF4ADE80) : const Color(0xFF2A9D58);
  static Color get primaryContainer => isDark ? const Color(0xFF1C3A2A) : const Color(0xFFD7F0E1);
  static Color get primaryTint => isDark ? const Color(0xFF14231B) : const Color(0xFFEFF8F2);
  static Color get accent => isDark ? darkAccent : const Color(0xFFE0A02E);
  static Color get accentContainer => isDark ? const Color(0xFF33301A) : const Color(0xFFFBEFD3);

  // ── Status (dynamic) ──
  static Color get success => isDark ? const Color(0xFF3FB570) : const Color(0xFF1E8E5A);
  static Color get warning => isDark ? const Color(0xFFEEBE5E) : const Color(0xFFE0A02E);
  static Color get danger => isDark ? const Color(0xFFE86D6D) : const Color(0xFFD14343);
  static Color get info => isDark ? const Color(0xFF5B9BD5) : const Color(0xFF2F77C2);
  static Color get successBg => isDark ? const Color(0xFF163024) : const Color(0xFFE2F3EA);
  static Color get warningBg => isDark ? const Color(0xFF33301A) : const Color(0xFFFBEFD3);
  static Color get dangerBg => isDark ? const Color(0xFF321A1A) : const Color(0xFFFBE4E4);

  // ── Gradient hero card — colour in both themes, kept constant ──
  static const heroStart = Color(0xFF14532D);
  static const heroMid = Color(0xFF15803D);
  static const heroEnd = Color(0xFF16A34A);
  static const heroPos = Color(0xFFB9F8CF);
  static const heroNeg = Color(0xFFFFC9C9);
  static const heroAccent = Color(0xFFFFF085);

  // ── Accent hexes used directly by screens (light = original, dark = tuned) ──
  static Color get c111827 => isDark ? const Color(0xFFEAF1EC) : const Color(0xFF111827);
  static Color get c14532D => isDark ? const Color(0xFF86EFAC) : const Color(0xFF14532D);
  static Color get c15803D => isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D);
  static Color get c166534 => isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534);
  static Color get c16A34A => isDark ? const Color(0xFF34D399) : const Color(0xFF16A34A);
  static Color get c1D4ED8 => isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
  static Color get c22C55E => isDark ? const Color(0xFF4ADE80) : const Color(0xFF22C55E);
  static Color get c3B82F6 => isDark ? const Color(0xFF60A5FA) : const Color(0xFF3B82F6);
  static Color get c4ADE80 => isDark ? const Color(0xFF4ADE80) : const Color(0xFF4ADE80);
  static Color get c6B7280 => isDark ? const Color(0xFF9AA3AE) : const Color(0xFF6B7280);
  static Color get c78350F => isDark ? const Color(0xFFFCD34D) : const Color(0xFF78350F);
  static Color get c86EFAC => isDark ? const Color(0xFF2F7D51) : const Color(0xFF86EFAC);
  static Color get c92400E => isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
  static Color get c9A3412 => isDark ? const Color(0xFFFDBA74) : const Color(0xFF9A3412);
  static Color get c9CA3AF => isDark ? const Color(0xFF8A94A0) : const Color(0xFF9CA3AF);
  static Color get cA16207 => isDark ? const Color(0xFFFDE047) : const Color(0xFFA16207);
  static Color get cB45309 => isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
  static Color get cB91C1C => isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
  static Color get cBBF7D0 => isDark ? const Color(0xFF265239) : const Color(0xFFBBF7D0);
  static Color get cBFDBFE => isDark ? const Color(0xFF2A4A6E) : const Color(0xFFBFDBFE);
  static Color get cC2410C => isDark ? const Color(0xFFFDBA74) : const Color(0xFFC2410C);
  static Color get cD1D5DB => isDark ? const Color(0xFF3A4048) : const Color(0xFFD1D5DB);
  static Color get cD1FAE5 => isDark ? const Color(0xFF15352A) : const Color(0xFFD1FAE5);
  static Color get cD97706 => isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
  static Color get cDC2626 => isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
  static Color get cDCFCE7 => isDark ? const Color(0xFF16321F) : const Color(0xFFDCFCE7);
  static Color get cE5E7EB => isDark ? const Color(0xFF2E343B) : const Color(0xFFE5E7EB);
  static Color get cEF4444 => isDark ? const Color(0xFFF87171) : const Color(0xFFEF4444);
  static Color get cEFF6FF => isDark ? const Color(0xFF16243A) : const Color(0xFFEFF6FF);
  static Color get cF0FDF4 => isDark ? const Color(0xFF0F2016) : const Color(0xFFF0FDF4);
  static Color get cF3F4F6 => isDark ? const Color(0xFF23272C) : const Color(0xFFF3F4F6);
  static Color get cF87171 => isDark ? const Color(0xFFF87171) : const Color(0xFFF87171);
  static Color get cF9FAFB => isDark ? const Color(0xFF1B1F23) : const Color(0xFFF9FAFB);
  static Color get cFBBF24 => isDark ? const Color(0xFFFBBF24) : const Color(0xFFFBBF24);
  static Color get cFCA5A5 => isDark ? const Color(0xFF7F3B3B) : const Color(0xFFFCA5A5);
  static Color get cFDE68A => isDark ? const Color(0xFF4A421F) : const Color(0xFFFDE68A);
  static Color get cFECACA => isDark ? const Color(0xFF4A2020) : const Color(0xFFFECACA);
  static Color get cFED7AA => isDark ? const Color(0xFF4A371F) : const Color(0xFFFED7AA);
  static Color get cFEE2E2 => isDark ? const Color(0xFF3A1E1E) : const Color(0xFFFEE2E2);
  static Color get cFEF08A => isDark ? const Color(0xFF4A421F) : const Color(0xFFFEF08A);
  static Color get cFEF2F2 => isDark ? const Color(0xFF2A1616) : const Color(0xFFFEF2F2);
  static Color get cFEF3C7 => isDark ? const Color(0xFF3A3218) : const Color(0xFFFEF3C7);
  static Color get cFEF9C3 => isDark ? const Color(0xFF3A3416) : const Color(0xFFFEF9C3);
  static Color get cFEFCE8 => isDark ? const Color(0xFF33301A) : const Color(0xFFFEFCE8);
  static Color get cFFF7ED => isDark ? const Color(0xFF2E2416) : const Color(0xFFFFF7ED);
}
