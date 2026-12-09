import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Three-layer design token system derived strictly from the locked Figma file
/// `anjaneya_final` (`pI4Oby8jDdCZ5EqG5u5WcG`).
///
/// Layer 1: Primitives (`_Primitives`)
/// Layer 2: Semantic colors, spacing, radii (`AnjaneyaColors`, `AnjaneyaSpace`, `AnjaneyaRadius`)
/// Layer 3: Typography & ThemeData (`AnjaneyaTypography`, `AnjaneyaTheme`)
abstract final class _Primitives {
  static const Color obsidian950 = Color(0xFF08080A);
  static const Color obsidian900 = Color(0xFF101115);
  static const Color obsidian850 = Color(0xFF14151A);
  static const Color obsidian800 = Color(0xFF1A1B22);
  static const Color obsidian700 = Color(0xFF262830);

  static const Color chalkWhite = Color(0xFFF5F4F0);
  static const Color silver300 = Color(0xFFB5B8C0);
  static const Color silver500 = Color(0xFF8A8D96);
  static const Color silver700 = Color(0xFF565963);

  static const Color gold400 = Color(0xFFD4AF7A);
  static const Color gold500 = Color(0xFFC49B63);
  static const Color goldTint = Color(0x22D4AF7A);

  static const Color danger400 = Color(0xFFE07A68);
  static const Color dangerTint = Color(0x22E07A68);
}

/// Semantic color tokens used across all Anjaneya screens and components.
abstract final class AnjaneyaColors {
  static const Color background = _Primitives.obsidian950;
  static const Color surface = _Primitives.obsidian850;
  static const Color surfaceElevated = _Primitives.obsidian800;
  static const Color dockSurface = _Primitives.obsidian900;
  static const Color border = _Primitives.obsidian700;
  static const Color hairline = Color(0xFF1E2027);

  static const Color textPrimary = _Primitives.chalkWhite;
  static const Color textSecondary = _Primitives.silver300;
  static const Color textMuted = _Primitives.silver500;
  static const Color textSubtle = _Primitives.silver700;

  static const Color accent = _Primitives.gold400;
  static const Color accentPressed = _Primitives.gold500;
  static const Color accentTint = _Primitives.goldTint;
  static const Color onAccent = _Primitives.obsidian950;

  static const Color primaryButtonBg = _Primitives.chalkWhite;
  static const Color primaryButtonFg = _Primitives.obsidian950;

  static const Color trackMuted = Color(0xFF22242C);
  static const Color trackSecondary = Color(0xFF343742);
  static const Color ringSecondary = Color(0xFF8A8D96);

  static const Color danger = _Primitives.danger400;
  static const Color dangerTint = _Primitives.dangerTint;
}

abstract final class AnjaneyaSpace {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AnjaneyaRadius {
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double pill = 999;
}

abstract final class AnjaneyaTypography {
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle displayTitle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
    height: 1.08,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle heroTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.6,
    height: 1.1,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle timerDisplay = TextStyle(
    fontSize: 52,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.0,
    height: 1.0,
    color: AnjaneyaColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.2,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle microLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.1,
    color: AnjaneyaColors.textMuted,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 1.35,
    color: AnjaneyaColors.textMuted,
  );

  static const TextStyle metricValue = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AnjaneyaColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle metricLarge = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.3,
    color: AnjaneyaColors.textPrimary,
    fontFeatures: tabular,
  );
}

abstract final class AnjaneyaTheme {
  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AnjaneyaColors.background,
      colorScheme: const ColorScheme.dark(
        surface: AnjaneyaColors.surface,
        primary: AnjaneyaColors.textPrimary,
        secondary: AnjaneyaColors.accent,
        onPrimary: AnjaneyaColors.onAccent,
        onSecondary: AnjaneyaColors.onAccent,
        error: AnjaneyaColors.danger,
      ),
      dividerColor: AnjaneyaColors.hairline,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AnjaneyaColors.background,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AnjaneyaSpace.md,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.accent, width: 1.2),
        ),
        hintStyle: AnjaneyaTypography.bodyMuted,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AnjaneyaColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AnjaneyaRadius.lg),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AnjaneyaColors.surfaceElevated,
        contentTextStyle: AnjaneyaTypography.body.copyWith(fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          side: const BorderSide(color: AnjaneyaColors.border),
        ),
      ),
    );
  }
}
