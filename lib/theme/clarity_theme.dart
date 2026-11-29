import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Warm-paper aesthetic matching Nahom's PC Clarity Plan and Ge'ez Wordle.
/// Strict rule: ONE signal color ([signal]) that ONLY ever means interactive/tappable.
class ClarityColors {
  ClarityColors._();

  // Warm paper surfaces
  static const Color paperBg = Color(0xFFF7F1E5);
  static const Color card = Color(0xFFFCFAF6);
  static const Color cardRecessed = Color(0xFFF1E9DA);
  static const Color cardPressed = Color(0xFFEBE1CE);

  // Espresso ink hierarchy (non-interactive text & completed neutrals)
  static const Color ink = Color(0xFF1C1917);
  static const Color inkSecondary = Color(0xFF4A443C);
  static const Color inkMuted = Color(0xFF7E766B);
  static const Color inkFaint = Color(0xFFA69E92);

  // Hairline paper borders
  static const Color border = Color(0xFFE5DCCE);
  static const Color borderStrong = Color(0xFFD1C6B4);

  // ONE SIGNAL COLOR — strictly means interactive / tappable
  static const Color signal = Color(0xFFC2410C);
  static const Color signalPressed = Color(0xFF9A3412);
  static const Color signalTint = Color(0xFFFCEFE9);
  static const Color signalBorder = Color(0xFFE8B9A6);

  // Non-interactive quiet status tones (for read-only badges / done states)
  static const Color doneBg = Color(0xFFECE6D9);
  static const Color doneInk = Color(0xFF575049);
  static const Color flameInk = Color(0xFF292524);
}

class ClarityTypography {
  ClarityTypography._();

  static const List<String> ethiopicFallback = [
    '.SF UI Text',
    'Noto Sans Ethiopic',
    'Kefa',
    'sans-serif',
  ];

  static TextStyle largeTitle({Color color = ClarityColors.ink}) => TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: -0.7,
        height: 1.12,
        fontFamilyFallback: ethiopicFallback,
      );

  /// Big editorial type reserved exclusively for The One Thing.
  static TextStyle oneThingHero({
    Color color = ClarityColors.ink,
    bool completed = false,
  }) =>
      TextStyle(
        fontSize: 25,
        fontWeight: FontWeight.w700,
        color: completed ? ClarityColors.inkMuted : color,
        letterSpacing: -0.4,
        height: 1.24,
        decoration: completed ? TextDecoration.lineThrough : TextDecoration.none,
        decorationColor: ClarityColors.inkMuted,
        fontFamilyFallback: ethiopicFallback,
      );

  static TextStyle sectionTitle({Color color = ClarityColors.ink}) => TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: -0.2,
        height: 1.25,
        fontFamilyFallback: ethiopicFallback,
      );

  static TextStyle body({
    Color color = ClarityColors.ink,
    FontWeight fontWeight = FontWeight.w400,
    double fontSize = 14.5,
  }) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        height: 1.38,
        fontFamilyFallback: ethiopicFallback,
      );

  static TextStyle small({
    Color color = ClarityColors.inkMuted,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      TextStyle(
        fontSize: 12.5,
        fontWeight: fontWeight,
        color: color,
        height: 1.32,
        fontFamilyFallback: ethiopicFallback,
      );

  static TextStyle micro({
    Color color = ClarityColors.inkMuted,
    FontWeight fontWeight = FontWeight.w700,
  }) =>
      TextStyle(
        fontSize: 11,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: 0.6,
        height: 1.2,
        fontFamilyFallback: ethiopicFallback,
      );
}

class ClarityHaptics {
  ClarityHaptics._();

  static void tap() {
    HapticFeedback.selectionClick();
  }

  static void checkOff() {
    HapticFeedback.mediumImpact();
  }

  static void light() {
    HapticFeedback.lightImpact();
  }

  static void success() {
    HapticFeedback.heavyImpact();
  }
}

ThemeData buildClarityTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: ClarityColors.paperBg,
    colorScheme: const ColorScheme.light(
      primary: ClarityColors.signal,
      onPrimary: Colors.white,
      surface: ClarityColors.card,
      onSurface: ClarityColors.ink,
      outline: ClarityColors.border,
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: ClarityColors.signal,
      scaffoldBackgroundColor: ClarityColors.paperBg,
      barBackgroundColor: ClarityColors.paperBg,
    ),
    dividerColor: ClarityColors.border,
    splashColor: ClarityColors.signalTint,
    highlightColor: Colors.transparent,
  );
}
