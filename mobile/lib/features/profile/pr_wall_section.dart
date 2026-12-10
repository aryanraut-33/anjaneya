import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/workout_intelligence.dart';

/// Open-canvas editorial PR Wall showcasing top exercises, estimated 1RM, and
/// miniature burnished-gold strength progression sparklines.
class PrWallSection extends StatelessWidget {
  const PrWallSection({
    super.key,
    required this.entries,
  });

  final List<PrWallEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'PR WALL',
                style: AnjaneyaTypography.microLabel,
              ),
            ),
            Text(
              'Best estimated 1RM',
              style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 11.5),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        for (var i = 0; i < entries.length; i++) ...[
          _PrRow(entry: entries[i]),
          if (i < entries.length - 1) const SizedBox(height: 16),
        ],
      ],
    );
  }
}

class _PrRow extends StatelessWidget {
  const _PrRow({required this.entry});

  final PrWallEntry entry;

  @override
  Widget build(BuildContext context) {
    final bestLabel = entry.isBodyweight
        ? 'BW × ${entry.bestReps} reps'
        : '${AnjaneyaFormatters.compactNumber(entry.bestWeightKg)} kg × ${entry.bestReps}';
    final scoreLabel = entry.isBodyweight
        ? '${entry.bestReps} reps'
        : '${entry.bestE1Rm.toStringAsFixed(0)} kg';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.exerciseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AnjaneyaTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$bestLabel  ·  ${entry.bestDate}',
                style: AnjaneyaTypography.bodyMuted.copyWith(
                  fontSize: 11.5,
                  fontFeatures: AnjaneyaTypography.tabular,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (entry.historyPoints.length >= 2)
          SizedBox(
            width: 48,
            height: 20,
            child: CustomPaint(
              painter: _SparklinePainter(
                values: entry.historyPoints.map((e) => e.value).toList(),
              ),
            ),
          ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              scoreLabel,
              style: AnjaneyaTypography.metricValue.copyWith(
                color: AnjaneyaColors.accent,
                fontSize: 15,
              ),
            ),
            Text(
              entry.isBodyweight ? 'MAX' : 'e1RM',
              style: AnjaneyaTypography.microLabel.copyWith(fontSize: 8.5),
            ),
          ],
        ),
      ],
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minV = values.reduce(math.min);
    final maxV = values.reduce(math.max);
    final range = math.max(1.0, maxV - minV);

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * size.width;
      final norm = (values[i] - minV) / range;
      final y = size.height - 2 - norm * (size.height - 4);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..color = AnjaneyaColors.accent.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);

    // Highlight final point
    final lastNorm = (values.last - minV) / range;
    final lastY = size.height - 2 - lastNorm * (size.height - 4);
    canvas.drawCircle(
      Offset(size.width, lastY),
      2.3,
      Paint()..color = AnjaneyaColors.accent,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values;
}
