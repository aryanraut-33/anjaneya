import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/anjaneya_tokens.dart';

/// Minimal obsidian & burnished-gold weight progression line chart card.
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

    return Container(
      padding: const EdgeInsets.all(AnjaneyaSpace.md),
      decoration: BoxDecoration(
        color: AnjaneyaColors.surface,
        borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
        border: Border.all(color: AnjaneyaColors.hairline),
      ),
      child: Column(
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
                    horizontal: 10,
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
            children: [
              Expanded(
                child: _WeightStat(
                  label: 'CURRENT',
                  value: '${latestWeight.toStringAsFixed(1)} kg',
                  highlight: true,
                ),
              ),
              const SizedBox(width: AnjaneyaSpace.sm),
              Expanded(
                child: _WeightStat(
                  label: 'TARGET',
                  value: '${targetWeightKg.toStringAsFixed(1)} kg',
                ),
              ),
              const SizedBox(width: AnjaneyaSpace.sm),
              Expanded(
                child: _WeightStat(
                  label: 'CHANGE',
                  value: deltaText,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AnjaneyaSpace.md),
          SizedBox(
            height: 112,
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
      ),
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

class _WeightStat extends StatelessWidget {
  const _WeightStat({
    required this.label,
    required this.value,
    this.highlight = false,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool highlight;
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
              fontSize: highlight ? 17 : 14.5,
              color: highlight
                  ? AnjaneyaColors.accent
                  : AnjaneyaColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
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

    const padTop = 10.0;
    const padBottom = 10.0;
    const padH = 6.0;
    final usableW = size.width - padH * 2;
    final usableH = size.height - padTop - padBottom;

    var minVal = values.reduce(math.min);
    var maxVal = values.reduce(math.max);
    if (targetWeight > 0) {
      minVal = math.min(minVal, targetWeight);
      maxVal = math.max(maxVal, targetWeight);
    }
    final spread = math.max(2.0, maxVal - minVal);
    minVal -= spread * 0.15;
    maxVal += spread * 0.15;

    double yFor(double v) {
      final norm = ((v - minVal) / (maxVal - minVal)).clamp(0.0, 1.0);
      return padTop + (1.0 - norm) * usableH;
    }

    // Subtle horizontal gridlines
    final gridPaint = Paint()
      ..color = AnjaneyaColors.hairline
      ..strokeWidth = 1;
    for (final frac in const [0.0, 0.5, 1.0]) {
      final y = padTop + frac * usableH;
      canvas.drawLine(Offset(padH, y), Offset(size.width - padH, y), gridPaint);
    }

    // Target weight dashed reference line
    if (targetWeight > 0) {
      final ty = yFor(targetWeight);
      final dashPaint = Paint()
        ..color = AnjaneyaColors.accent.withValues(alpha: 0.35)
        ..strokeWidth = 1;
      const dashW = 5.0;
      const gapW = 4.0;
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

    // Soft gold gradient fill under curve
    final fillPath = Path.from(linePath)
      ..lineTo(pts.last.dx, size.height - padBottom)
      ..lineTo(pts.first.dx, size.height - padBottom)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AnjaneyaColors.accent.withValues(alpha: 0.22),
          AnjaneyaColors.accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, padTop, size.width, usableH));
    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = AnjaneyaColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // Subtle node markers
    final dotPaint = Paint()..color = AnjaneyaColors.accent;
    final haloPaint = Paint()..color = AnjaneyaColors.background;
    if (values.length == 1) {
      final center = Offset(size.width / 2, pts.first.dy);
      canvas.drawCircle(center, 5, haloPaint);
      canvas.drawCircle(center, 3.2, dotPaint);
    } else {
      for (var i = 0; i < pts.length; i++) {
        final isLast = i == pts.length - 1;
        canvas.drawCircle(pts[i], isLast ? 5 : 3.2, haloPaint);
        canvas.drawCircle(pts[i], isLast ? 3.2 : 2.0, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeightLinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.targetWeight != targetWeight;
  }
}
