import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';

/// Open-canvas editorial weight progression chart floating directly on obsidian
/// with zero outer box or gridline separators.
class WeightProgressionCard extends StatelessWidget {
  const WeightProgressionCard({
    super.key,
    required this.checkIns,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.onLogWeight,
  });

  final List<BodyCheckIn> checkIns;
  final double currentWeightKg;
  final double targetWeightKg;
  final VoidCallback onLogWeight;

  @override
  Widget build(BuildContext context) {
    final points = checkIns.isEmpty
        ? <double>[currentWeightKg]
        : checkIns.map((e) => e.weightKg).toList(growable: false);
    final startWeight = points.first;
    final latestWeight = points.last;
    final delta = latestWeight - startWeight;
    final deltaText = delta.abs() < 0.05
        ? '0.0 kg'
        : '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'WEIGHT PROGRESSION',
                style: AnjaneyaTypography.microLabel,
              ),
            ),
            InkWell(
              onTap: onLogWeight,
              borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.add_rounded,
                      size: 14,
                      color: AnjaneyaColors.accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Log Weight',
                      style: AnjaneyaTypography.microLabel.copyWith(
                        color: AnjaneyaColors.accent,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 5,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        latestWeight.toStringAsFixed(1),
                        style: AnjaneyaTypography.displayTitle.copyWith(
                          fontSize: 30,
                          letterSpacing: 0.4,
                          color: AnjaneyaColors.textPrimary,
                          fontFeatures: AnjaneyaTypography.tabular,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'kg',
                    style: AnjaneyaTypography.bodyMuted.copyWith(
                      fontSize: 13,
                      color: AnjaneyaColors.accent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Expanded(
              flex: 3,
              child: _SubtleWeightStat(
                label: 'TARGET',
                value: '${targetWeightKg.toStringAsFixed(1)} kg',
              ),
            ),
            const SizedBox(width: AnjaneyaSpace.sm),
            Expanded(
              flex: 3,
              child: _SubtleWeightStat(
                label: 'CHANGE',
                value: deltaText,
                alignEnd: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        SizedBox(
          height: 118,
          width: double.infinity,
          child: CustomPaint(
            painter: _WeightLinePainter(
              values: points,
              targetWeight: targetWeightKg,
            ),
          ),
        ),
        if (checkIns.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _shortDate(checkIns.first.loggedDate),
                style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
              ),
              Text(
                '${checkIns.length} ${checkIns.length == 1 ? 'check-in' : 'check-ins'}',
                style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
              ),
              Text(
                _shortDate(checkIns.last.loggedDate),
                style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _shortDate(String yyyyMmDd) {
    final parts = yyyyMmDd.split('-');
    if (parts.length != 3) return yyyyMmDd;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final m = (int.tryParse(parts[1]) ?? 1).clamp(1, 12);
    final d = int.tryParse(parts[2]) ?? 1;
    return '${months[m - 1]} $d';
  }
}

class _SubtleWeightStat extends StatelessWidget {
  const _SubtleWeightStat({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: AnjaneyaTypography.metricValue.copyWith(
              fontSize: 13.5,
              color: AnjaneyaColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9),
        ),
      ],
    );
  }
}

class _WeightLinePainter extends CustomPainter {
  const _WeightLinePainter({
    required this.values,
    required this.targetWeight,
  });

  final List<double> values;
  final double targetWeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    const padTop = 12.0;
    const padBottom = 10.0;
    const padH = 4.0;
    final usableW = size.width - padH * 2;
    final usableH = size.height - padTop - padBottom;

    var minVal = values.reduce(math.min);
    var maxVal = values.reduce(math.max);
    if (targetWeight > 0) {
      minVal = math.min(minVal, targetWeight);
      maxVal = math.max(maxVal, targetWeight);
    }
    final spread = math.max(2.0, maxVal - minVal);
    minVal -= spread * 0.16;
    maxVal += spread * 0.16;

    double yFor(double v) {
      final norm = ((v - minVal) / (maxVal - minVal)).clamp(0.0, 1.0);
      return padTop + (1.0 - norm) * usableH;
    }

    // Whisper-subtle dashed target weight reference line
    if (targetWeight > 0) {
      final ty = yFor(targetWeight);
      final dashPaint = Paint()
        ..color = AnjaneyaColors.accent.withValues(alpha: 0.28)
        ..strokeWidth = 1;
      const dashW = 5.0;
      const gapW = 5.0;
      var x = padH;
      while (x < size.width - padH) {
        final endX = math.min(x + dashW, size.width - padH);
        canvas.drawLine(Offset(x, ty), Offset(endX, ty), dashPaint);
        x += dashW + gapW;
      }
    }

    final pts = <Offset>[];
    if (values.length == 1) {
      final y = yFor(values.first);
      pts.add(Offset(padH, y));
      pts.add(Offset(size.width - padH, y));
    } else {
      for (var i = 0; i < values.length; i++) {
        final x = padH + (i / (values.length - 1)) * usableW;
        pts.add(Offset(x, yFor(values[i])));
      }
    }

    final linePath = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Atmospheric burnished-gold fade straight into obsidian background
    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height - padBottom)
      ..lineTo(pts.first.dx, size.height - padBottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AnjaneyaColors.accent.withValues(alpha: 0.24),
          AnjaneyaColors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, padTop, size.width, usableH));
    canvas.drawPath(fillPath, fillPaint);

    // Subtle soft glow stroke behind the crisp gold line
    final glowPaint = Paint()
      ..color = AnjaneyaColors.accent.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(linePath, glowPaint);

    final strokePaint = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // Endpoint luminance dot
    final dotPaint = Paint()..color = AnjaneyaColors.accent;
    final haloPaint = Paint()..color = AnjaneyaColors.background;
    if (values.length == 1) {
      final center = Offset(size.width / 2, pts.first.dy);
      canvas.drawCircle(center, 5.5, haloPaint);
      canvas.drawCircle(center, 3.4, dotPaint);
    } else {
      for (var i = 0; i < pts.length; i++) {
        final isLast = i == pts.length - 1;
        canvas.drawCircle(pts[i], isLast ? 5.5 : 3.0, haloPaint);
        canvas.drawCircle(pts[i], isLast ? 3.4 : 1.9, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.targetWeight != targetWeight;
  }
}
