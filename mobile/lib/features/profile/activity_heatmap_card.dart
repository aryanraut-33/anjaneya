import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import 'user_profile.dart';

/// GitHub-style combined workout + diet activity heatmap.
///
/// - Green intensity levels (1–4) reflect combined daily workout + diet logging.
/// - Designated rest days appear in purple (`AnjaneyaColors.heatmapRestDay`)
///   and are skipped in streak calculation.
class ActivityHeatmapCard extends StatefulWidget {
  const ActivityHeatmapCard({
    super.key,
    required this.cells,
    required this.streaks,
  });

  final List<HeatmapDayCell> cells;
  final StreakSummary streaks;

  @override
  State<ActivityHeatmapCard> createState() => _ActivityHeatmapCardState();
}

class _ActivityHeatmapCardState extends State<ActivityHeatmapCard> {
  HeatmapDayCell? _selectedCell;

  Color _colorForKind(HeatmapDayKind kind) {
    return switch (kind) {
      HeatmapDayKind.future => Colors.transparent,
      HeatmapDayKind.empty => AnjaneyaColors.heatmapEmpty,
      HeatmapDayKind.restDay => AnjaneyaColors.heatmapRestDay,
      HeatmapDayKind.level1 => AnjaneyaColors.heatmapGreen1,
      HeatmapDayKind.level2 => AnjaneyaColors.heatmapGreen2,
      HeatmapDayKind.level3 => AnjaneyaColors.heatmapGreen3,
      HeatmapDayKind.level4 => AnjaneyaColors.heatmapGreen4,
    };
  }

  String _describeCell(HeatmapDayCell cell) {
    final dateLabel = AnjaneyaFormatters.shortMonthDay(cell.date);
    if (cell.kind == HeatmapDayKind.restDay) {
      return '$dateLabel · Rest day (streak protected)';
    }
    if (!cell.hasActivity) {
      return '$dateLabel · No logs';
    }
    final parts = <String>[];
    if (cell.workoutSets > 0) {
      parts.add('${cell.workoutSets} ${cell.workoutSets == 1 ? 'set' : 'sets'}');
    }
    if (cell.dietEntries > 0) {
      parts.add(
        '${cell.dietEntries} ${cell.dietEntries == 1 ? 'meal' : 'meals'}',
      );
    }
    final restTag = cell.isRestDay ? ' · Rest day' : '';
    return '$dateLabel · ${parts.join(' · ')}$restTag';
  }

  @override
  Widget build(BuildContext context) {
    final totalWeeks = widget.cells.length ~/ 7;
    const double cellSize = 13;
    const double cellGap = 4;

    // Build month labels aligned to the first week a month appears.
    final monthHeaders = <int, String>{};
    int? lastMonth;
    for (var w = 0; w < totalWeeks; w++) {
      final firstOfCol = widget.cells[w * 7].date;
      if (firstOfCol.month != lastMonth) {
        monthHeaders[w] = _shortMonth(firstOfCol.month);
        lastMonth = firstOfCol.month;
      }
    }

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
                  'ACTIVITY HEATMAP',
                  style: AnjaneyaTypography.microLabel,
                ),
              ),
              Text(
                '${widget.streaks.totalActiveDays} active days',
                style: AnjaneyaTypography.bodyMuted.copyWith(
                  fontSize: 11.5,
                  fontFeatures: AnjaneyaTypography.tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _selectedCell != null
                ? _describeCell(_selectedCell!)
                : 'Combined workout & diet consistency · tap any square to inspect',
            style: AnjaneyaTypography.bodyMuted.copyWith(
              fontSize: 12,
              color: _selectedCell != null
                  ? AnjaneyaColors.textSecondary
                  : AnjaneyaColors.textMuted,
            ),
          ),
          const SizedBox(height: AnjaneyaSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Day-of-week column labels (Mon / Wed / Fri)
              Padding(
                padding: const EdgeInsets.only(top: 18, right: 8),
                child: Column(
                  children: List.generate(7, (row) {
                    final label = switch (row) {
                      0 => 'M',
                      2 => 'W',
                      4 => 'F',
                      6 => 'S',
                      _ => '',
                    };
                    return SizedBox(
                      height: cellSize + cellGap,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          label,
                          style: AnjaneyaTypography.microLabel.copyWith(
                            fontSize: 9,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Month headers row
                      SizedBox(
                        height: 16,
                        child: Row(
                          children: List.generate(totalWeeks, (w) {
                            final label = monthHeaders[w] ?? '';
                            return SizedBox(
                              width: cellSize + cellGap,
                              child: label.isEmpty
                                  ? null
                                  : OverflowBox(
                                      maxWidth: 32,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        label,
                                        style: AnjaneyaTypography.microLabel
                                            .copyWith(
                                          fontSize: 9.5,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 2),
                      // 7 x N grid
                      Row(
                        children: List.generate(totalWeeks, (w) {
                          return Padding(
                            padding: const EdgeInsets.only(right: cellGap),
                            child: Column(
                              children: List.generate(7, (row) {
                                final cell = widget.cells[w * 7 + row];
                                final isSelected =
                                    _selectedCell?.dateKey == cell.dateKey;
                                if (cell.kind == HeatmapDayKind.future) {
                                  return const SizedBox(
                                    width: cellSize,
                                    height: cellSize + cellGap,
                                  );
                                }
                                return Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: cellGap),
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _selectedCell = cell),
                                    child: Container(
                                      width: cellSize,
                                      height: cellSize,
                                      decoration: BoxDecoration(
                                        color: _colorForKind(cell.kind),
                                        borderRadius: BorderRadius.circular(3),
                                        border: Border.all(
                                          color: isSelected
                                              ? AnjaneyaColors.textPrimary
                                              : (cell.kind ==
                                                      HeatmapDayKind.empty
                                                  ? AnjaneyaColors.hairline
                                                  : Colors.transparent),
                                          width: isSelected ? 1.2 : 0.6,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          );
                        }),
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
              const _LegendDot(
                color: AnjaneyaColors.heatmapRestDay,
                label: 'Rest Day',
              ),
              const Spacer(),
              Text(
                'Less',
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(width: 6),
              for (final c in const [
                AnjaneyaColors.heatmapEmpty,
                AnjaneyaColors.heatmapGreen1,
                AnjaneyaColors.heatmapGreen2,
                AnjaneyaColors.heatmapGreen3,
                AnjaneyaColors.heatmapGreen4,
              ])
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: c,
                    borderRadius: BorderRadius.circular(2.5),
                    border: c == AnjaneyaColors.heatmapEmpty
                        ? Border.all(
                            color: AnjaneyaColors.hairline,
                            width: 0.6,
                          )
                        : null,
                  ),
                ),
              const SizedBox(width: 3),
              Text(
                'More',
                style: AnjaneyaTypography.microLabel.copyWith(
                  fontSize: 9.5,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _shortMonth(int month) {
    const names = [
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
    return names[(month - 1).clamp(0, 11)];
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(
            fontSize: 9.5,
            letterSpacing: 0.3,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
