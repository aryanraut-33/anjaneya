import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'anjaneya_tokens.dart';

/// Standard obsidian surface card with a crisp 1px hairline border.
class AnjaneyaCard extends StatelessWidget {
  const AnjaneyaCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AnjaneyaSpace.md),
    this.borderColor = AnjaneyaColors.border,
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
        side: BorderSide(color: borderColor, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

/// Subtle moody hero card matching the locked Figma `UPPER PUSH DAY` surface.
class AnjaneyaHeroCard extends StatelessWidget {
  const AnjaneyaHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AnjaneyaSpace.lg),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AnjaneyaRadius.lg),
        border: Border.all(color: AnjaneyaColors.hairline, width: 1),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF17181E),
            Color(0xFF111216),
            Color(0xFF1A1713),
          ],
          stops: [0.0, 0.55, 1.0],
        ),
      ),
      child: child,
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
    this.size = 110,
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
            style: AnjaneyaTypography.metricLarge.copyWith(fontSize: 22),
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
    const outerStroke = 7.0;
    const innerStroke = 4.5;
    final outerRadius = (size.width / 2) - outerStroke;
    final innerRadius = outerRadius - 11;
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

  /// Normalized `[0.0, 1.0]` activity scores for 7 days.
  final List<double> values;
  final List<String> dayLabels;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 82,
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
          AnjaneyaColors.accent.withValues(alpha: 0.28),
          AnjaneyaColors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(linePath, strokePaint);

    final idx = activeIndex.clamp(0, points.length - 1);
    final activePoint = points[idx];
    canvas.drawCircle(
      activePoint,
      8,
      Paint()..color = AnjaneyaColors.accent.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      activePoint,
      4,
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
                        AnjaneyaTypography.metricValue.copyWith(fontSize: 13),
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
            height: 4,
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

/// Standard modal sheet drag handle matching locked Figma sheets.
class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: AnjaneyaSpace.md),
        decoration: BoxDecoration(
          color: AnjaneyaColors.textSubtle,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
        ),
      ),
    );
  }
}

/// High-contrast chalk-white primary pill CTA button.
class AnjaneyaPrimaryPillButton extends StatelessWidget {
  const AnjaneyaPrimaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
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
        minimumSize: const Size(44, 44),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      child: Text(label),
    );
  }
}

/// Outlined secondary pill button matching locked Cancel / secondary actions.
class AnjaneyaSecondaryPillButton extends StatelessWidget {
  const AnjaneyaSecondaryPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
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
        minimumSize: const Size(44, 44),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      child: Text(label),
    );
  }
}
