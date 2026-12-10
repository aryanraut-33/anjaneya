import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../database/app_database.dart' show formatLoggedDate;
import 'anjaneya_tokens.dart';
import 'date_formatters.dart';

/// Subtle obsidian surface with a razor-thin hairline border.
class AnjaneyaCard extends StatelessWidget {
  const AnjaneyaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AnjaneyaSpace.md),
    this.borderColor = AnjaneyaColors.hairline,
    this.backgroundColor = AnjaneyaColors.surface,
    this.radius = AnjaneyaRadius.md,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color borderColor;
  final Color backgroundColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: borderColor, width: 0.9),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Moody editorial hero card matching the locked Figma `UPPER PUSH DAY` surface,
/// with optional full-bleed background photography darkened by a luxury obsidian scrim.
class AnjaneyaHeroCard extends StatelessWidget {
  const AnjaneyaHeroCard({
    super.key,
    required this.child,
    this.imageAsset = 'assets/images/hero-barbell.jpg',
    this.padding = const EdgeInsets.all(AnjaneyaSpace.lg),
  });

  final Widget child;
  final String? imageAsset;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AnjaneyaColors.surface,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
          border: Border.all(color: AnjaneyaColors.glassBorder, width: 0.8),
        ),
        child: Stack(
          children: [
            if (imageAsset != null)
              Positioned.fill(
                child: ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    0.22, 0.55, 0.08, 0, -10,
                    0.20, 0.52, 0.08, 0, -12,
                    0.18, 0.45, 0.08, 0, -16,
                    0, 0, 0, 0.42, 0,
                  ]),
                  child: Image.asset(
                    imageAsset!,
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xF00B0C10),
                      const Color(0xCC0D0E12),
                      const Color(0x8815120E),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Editorial meal-slot banner with subtle food photography peeking from the right
/// beneath a dark obsidian scrim, matching `03-meals-macros.png`.
class AnjaneyaImageBanner extends StatelessWidget {
  const AnjaneyaImageBanner({
    super.key,
    required this.imageAsset,
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AnjaneyaSpace.md,
      vertical: 14,
    ),
  });

  final String imageAsset;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
      child: Container(
        decoration: BoxDecoration(
          color: AnjaneyaColors.surface,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
          border: Border.all(color: AnjaneyaColors.glassBorder, width: 0.8),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: 0.34,
                child: Image.asset(
                  imageAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xF50C0D11),
                      const Color(0xCC0F1014),
                      const Color(0x88141210),
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}

/// Dual concentric progress ring (outer burnished-gold arc + inner silver arc)
/// matching both the Home readiness ring and Meals macro ring.
class DualArcRing extends StatelessWidget {
  const DualArcRing({
    super.key,
    required this.outerProgress,
    required this.innerProgress,
    required this.centerLabel,
    this.size = 104,
  });

  final double outerProgress;
  final double innerProgress;
  final String centerLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DualArcRingPainter(
          outerProgress: outerProgress.clamp(0.0, 1.0),
          innerProgress: innerProgress.clamp(0.0, 1.0),
        ),
        child: Center(
          child: Text(
            centerLabel,
            style: AnjaneyaTypography.metricLarge.copyWith(fontSize: 19),
          ),
        ),
      ),
    );
  }
}

class _DualArcRingPainter extends CustomPainter {
  const _DualArcRingPainter({
    required this.outerProgress,
    required this.innerProgress,
  });

  final double outerProgress;
  final double innerProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const outerStroke = 6.0;
    const innerStroke = 4.0;
    final outerRadius = (size.width / 2) - outerStroke;
    final innerRadius = outerRadius - 10;
    const startAngle = -math.pi / 2;

    final outerTrack = Paint()
      ..color = AnjaneyaColors.trackMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerStroke
      ..strokeCap = StrokeCap.round;

    final outerArc = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = outerStroke
      ..strokeCap = StrokeCap.round;

    final innerTrack = Paint()
      ..color = AnjaneyaColors.trackSecondary.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = innerStroke
      ..strokeCap = StrokeCap.round;

    final innerArc = Paint()
      ..color = AnjaneyaColors.ringSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = innerStroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, outerRadius, outerTrack);
    if (outerProgress > 0.005) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: outerRadius),
        startAngle,
        2 * math.pi * outerProgress,
        false,
        outerArc,
      );
    }

    canvas.drawCircle(center, innerRadius, innerTrack);
    if (innerProgress > 0.005) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: innerRadius),
        startAngle,
        2 * math.pi * innerProgress,
        false,
        innerArc,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DualArcRingPainter oldDelegate) {
    return oldDelegate.outerProgress != outerProgress ||
        oldDelegate.innerProgress != innerProgress;
  }
}

/// Smooth gold Bezier 7-day rhythm line chart matching the locked Home screen.
class RhythmLineChart extends StatelessWidget {
  const RhythmLineChart({
    super.key,
    required this.values,
    required this.dayLabels,
    required this.activeIndex,
  });

  final List<double> values;
  final List<String> dayLabels;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 76,
          child: CustomPaint(
            painter: _RhythmLinePainter(
              values: values,
              activeIndex: activeIndex,
            ),
          ),
        ),
        const SizedBox(height: AnjaneyaSpace.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < dayLabels.length; i++)
              SizedBox(
                width: 24,
                child: Text(
                  dayLabels[i],
                  textAlign: TextAlign.center,
                  style: AnjaneyaTypography.microLabel.copyWith(
                    color: i == activeIndex
                        ? AnjaneyaColors.accent
                        : AnjaneyaColors.textMuted,
                    fontWeight:
                        i == activeIndex ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _RhythmLinePainter extends CustomPainter {
  const _RhythmLinePainter({
    required this.values,
    required this.activeIndex,
  });

  final List<double> values;
  final int activeIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final count = values.length;
    const padX = 12.0;
    const padTop = 12.0;
    const padBottom = 10.0;
    final usableW = math.max(1.0, size.width - padX * 2);
    final usableH = math.max(1.0, size.height - padTop - padBottom);

    final points = <Offset>[];
    for (var i = 0; i < count; i++) {
      final t = count == 1 ? 0.5 : i / (count - 1);
      final x = padX + usableW * t;
      final normalized = values[i].clamp(0.05, 1.0);
      final y = padTop + usableH * (1.0 - normalized);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AnjaneyaColors.accent.withValues(alpha: 0.24),
          AnjaneyaColors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);

    final idx = activeIndex.clamp(0, points.length - 1);
    final activePoint = points[idx];
    canvas.drawCircle(
      activePoint,
      7.5,
      Paint()..color = AnjaneyaColors.accent.withValues(alpha: 0.24),
    );
    canvas.drawCircle(
      activePoint,
      3.8,
      Paint()..color = AnjaneyaColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _RhythmLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.activeIndex != activeIndex;
  }
}

/// Horizontal macro progress bar used on the Meals & Macros screen.
class MacroProgressBar extends StatelessWidget {
  const MacroProgressBar({
    super.key,
    required this.label,
    required this.currentGrams,
    required this.targetGrams,
    required this.barColor,
  });

  final String label;
  final double currentGrams;
  final double targetGrams;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final ratio = targetGrams <= 0
        ? 0.0
        : (currentGrams / targetGrams).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(label, style: AnjaneyaTypography.microLabel),
            const SizedBox(width: AnjaneyaSpace.xs),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_fmtGram(currentGrams)}g  /  ${targetGrams.round()}g',
                    style:
                        AnjaneyaTypography.metricValue.copyWith(fontSize: 12.5),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
          child: SizedBox(
            height: 3.5,
            child: Stack(
              children: [
                Container(color: AnjaneyaColors.trackMuted),
                FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(color: barColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _fmtGram(double value) {
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }
}

class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 3.5,
        margin: const EdgeInsets.only(bottom: AnjaneyaSpace.md),
        decoration: BoxDecoration(
          color: AnjaneyaColors.textSubtle,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
        ),
      ),
    );
  }
}

class AnjaneyaPrimaryPillButton extends StatelessWidget {
  const AnjaneyaPrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
  });

  final String label;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AnjaneyaColors.primaryButtonBg,
        foregroundColor: AnjaneyaColors.primaryButtonFg,
        disabledBackgroundColor: AnjaneyaColors.border,
        disabledForegroundColor: AnjaneyaColors.textMuted,
        elevation: 0,
        padding: padding,
        minimumSize: const Size(44, 42),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AnjaneyaTypography.bodyFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      child: Text(label),
    );
  }
}

class AnjaneyaSecondaryPillButton extends StatelessWidget {
  const AnjaneyaSecondaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
  });

  final String label;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AnjaneyaColors.textPrimary,
        side: const BorderSide(color: AnjaneyaColors.border),
        padding: padding,
        minimumSize: const Size(44, 42),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: AnjaneyaTypography.bodyFamily,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.2,
        ),
      ),
      child: Text(label),
    );
  }
}

/// Compact `< Dec 10 v >` date stepper shared by Workouts and Meals & Macros.
class AnjaneyaDateStepper extends StatelessWidget {
  const AnjaneyaDateStepper({
    super.key,
    required this.date,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
  });

  final DateTime date;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous day',
          visualDensity: VisualDensity.compact,
          onPressed: onPrevious,
          icon: const Icon(
            Icons.chevron_left,
            size: 19,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
        InkWell(
          onTap: onPickDate,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AnjaneyaFormatters.shortMonthDay(date),
                  style: AnjaneyaTypography.body.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 15,
                  color: AnjaneyaColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next day',
          visualDensity: VisualDensity.compact,
          onPressed: onNext,
          icon: const Icon(
            Icons.chevron_right,
            size: 19,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Interactive 7-day calendar strip (`M T W T F S S`) with gold activity dots.
class AnjaneyaWeekStrip extends StatelessWidget {
  const AnjaneyaWeekStrip({
    super.key,
    required this.weekStart,
    required this.selectedDateKey,
    required this.activeDates,
    required this.onSelectDate,
  });

  final DateTime weekStart;
  final String selectedDateKey;
  final Set<String> activeDates;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (context) {
                final day = weekStart.add(Duration(days: i));
                final key = formatLoggedDate(day);
                final isSelected = key == selectedDateKey;
                final hasActivity = activeDates.contains(key);
                return InkWell(
                  borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                  onTap: () => onSelectDate(day),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      children: [
                        Text(
                          AnjaneyaFormatters.weekdayInitial(day.weekday),
                          style: AnjaneyaTypography.microLabel.copyWith(
                            color: isSelected
                                ? AnjaneyaColors.accent
                                : AnjaneyaColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${day.day}',
                          style: AnjaneyaTypography.metricValue.copyWith(
                            fontSize: 13.5,
                            color: isSelected
                                ? AnjaneyaColors.accent
                                : AnjaneyaColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: hasActivity
                                ? AnjaneyaColors.accent
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
