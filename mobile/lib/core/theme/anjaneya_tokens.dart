import 'package:material_ui/material_ui.dart';

/// Three-layer design token system derived from the locked Figma `anjaneya_final`
/// visual language, refined with Plus Jakarta Sans + Outfit sans-serif typography
/// and subtle obsidian glass surfaces.
abstract final class _Primitives {
  static const Color obsidian950 = Color(0xFF070709);
  static const Color obsidian900 = Color(0xFF0E0F13);
  static const Color obsidian850 = Color(0xFF121318);
  static const Color obsidian700 = Color(0xFF23252E);

  static const Color chalkWhite = Color(0xFFF4F3EE);
  static const Color silver300 = Color(0xFFB4B7C0);
  static const Color silver500 = Color(0xFF838690);
  static const Color silver700 = Color(0xFF4F525C);

  static const Color gold400 = Color(0xFFD4AF7A);
  static const Color gold500 = Color(0xFFC29A62);
  static const Color goldTint = Color(0x1FD4AF7A);

  static const Color danger400 = Color(0xFFE07A68);
  static const Color dangerTint = Color(0x1FE07A68);

  static const Color success400 = Color(0xFF52C482);
}

abstract final class AnjaneyaColors {
  static const Color background = _Primitives.obsidian950;
  static const Color surface = _Primitives.obsidian900;
  static const Color surfaceElevated = _Primitives.obsidian850;
  static const Color dockSurface = Color(0xCC111217);
  static const Color border = _Primitives.obsidian700;
  static const Color hairline = Color(0xFF1A1C23);
  static const Color glassBorder = Color(0x18FFFFFF);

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

  static const Color trackMuted = Color(0xFF1D1F27);
  static const Color trackSecondary = Color(0xFF2E313C);
  static const Color ringSecondary = Color(0xFF8A8D96);

  static const Color danger = _Primitives.danger400;
  static const Color dangerTint = _Primitives.dangerTint;
  static const Color success = _Primitives.success400;

  // GitHub-style combined activity heatmap palette + purple designated rest day
  static const Color heatmapEmpty = Color(0xFF161820);
  static const Color heatmapGreen1 = Color(0xFF163C29);
  static const Color heatmapGreen2 = Color(0xFF1F6B43);
  static const Color heatmapGreen3 = Color(0xFF2EA043);
  static const Color heatmapGreen4 = Color(0xFF39D353);
  static const Color heatmapRestDay = Color(0xFF8B5CF6);
  static const Color heatmapRestDayTint = Color(0x268B5CF6);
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
  static const double sm = 12;
  static const double md = 18;
  static const double lg = 24;
  static const double pill = 999;
}

abstract final class AnjaneyaTypography {
  static const String displayFamily = 'Outfit';
  static const String bodyFamily = 'PlusJakartaSans';
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static const TextStyle displayTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 21,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.5,
    height: 1.15,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle heroTitle = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.1,
    height: 1.15,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle timerDisplay = TextStyle(
    fontFamily: displayFamily,
    fontSize: 50,
    fontWeight: FontWeight.w500,
    letterSpacing: 2.4,
    height: 1.0,
    color: AnjaneyaColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle microLabel = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.3,
    color: AnjaneyaColors.textMuted,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AnjaneyaColors.textPrimary,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AnjaneyaColors.textMuted,
  );

  static const TextStyle metricValue = TextStyle(
    fontFamily: bodyFamily,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.15,
    color: AnjaneyaColors.textPrimary,
    fontFeatures: tabular,
  );

  static const TextStyle metricLarge = TextStyle(
    fontFamily: displayFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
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
      textTheme: base.textTheme.apply(
        fontFamily: AnjaneyaTypography.bodyFamily,
        bodyColor: AnjaneyaColors.textPrimary,
        displayColor: AnjaneyaColors.textPrimary,
      ),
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
          vertical: 13,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          borderSide: const BorderSide(color: AnjaneyaColors.accent, width: 1.1),
        ),
        hintStyle: AnjaneyaTypography.bodyMuted,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AnjaneyaColors.surfaceElevated,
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
          side: const BorderSide(color: AnjaneyaColors.hairline),
        ),
      ),
    );
  }
}
