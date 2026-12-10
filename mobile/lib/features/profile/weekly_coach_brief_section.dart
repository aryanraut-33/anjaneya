import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/workout_intelligence.dart';

/// Minimal, boxless End-of-Week Coach Brief displaying a 7-day training &
/// nutrition recap with a deterministic 1-sentence coaching insight.
class WeeklyCoachBriefSection extends StatelessWidget {
  const WeeklyCoachBriefSection({
    super.key,
    required this.brief,
  });

  final WeeklyCoachBrief brief;

  @override
  Widget build(BuildContext context) {
    final volDelta = brief.volumeDeltaPct;
    final volSuffix = volDelta == null
        ? ''
        : ' (${volDelta >= 0 ? '+' : ''}${volDelta.round()}%)';
    final wtDelta = brief.weightDeltaKg;
    final wtText = wtDelta == null
        ? '—'
        : '${wtDelta > 0 ? '+' : ''}${wtDelta.toStringAsFixed(1)} kg';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'WEEKLY COACH BRIEF',
                style: AnjaneyaTypography.microLabel,
              ),
            ),
            Text(
              'Last 7 days',
              style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 11.5),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        Row(
          children: [
            Expanded(
              child: _BriefStat(
                label: 'SESSIONS',
                value: '${brief.workoutDays}/${brief.plannedWorkoutDays}',
              ),
            ),
            Expanded(
              child: _BriefStat(
                label: 'VOLUME',
                value:
                    '${AnjaneyaFormatters.wholeWithCommas(brief.totalVolumeKg)} kg$volSuffix',
              ),
            ),
            Expanded(
              child: _BriefStat(
                label: 'AVG PROTEIN',
                value: '${brief.avgProteinG.round()} g',
                highlight: true,
              ),
            ),
            Expanded(
              child: _BriefStat(
                label: 'WEIGHT',
                value: wtText,
                alignEnd: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        // Quiet editorial quote rail (no full box)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 2,
                decoration: BoxDecoration(
                  color: AnjaneyaColors.accent.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  brief.insight,
                  style: AnjaneyaTypography.bodyMuted.copyWith(
                    fontSize: 13,
                    color: AnjaneyaColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BriefStat extends StatelessWidget {
  const _BriefStat({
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
              fontSize: 13.5,
              color: highlight
                  ? AnjaneyaColors.accent
                  : AnjaneyaColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 8.5),
        ),
      ],
    );
  }
}
