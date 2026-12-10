import 'package:material_ui/material_ui.dart';

import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import 'user_profile.dart';

/// Open-canvas GitHub-style combined workout + diet activity heatmap.
///
/// Floats directly on the obsidian canvas with zero outer box or dividers:
/// - Green intensity levels (1–4) reflect combined daily workout + diet logging.
/// - Designated rest days appear in luminous purple (`AnjaneyaColors.heatmapRestDay`)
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

  List<BoxShadow>? _glowForKind(HeatmapDayKind kind) {
    return switch (kind) {
      HeatmapDayKind.level4 => [
          BoxShadow(
            color: AnjaneyaColors.heatmapGreen4.withValues(alpha: 0.34),
            blurRadius: 6,
          ),
        ],
      HeatmapDayKind.level3 => [
          BoxShadow(
            color: AnjaneyaColors.heatmapGreen3.withValues(alpha: 0.22),
            blurRadius: 4,
          ),
        ],
      HeatmapDayKind.restDay => [
          BoxShadow(
            color: AnjaneyaColors.heatmapRestDay.withValues(alpha: 0.30),
            blurRadius: 5,
          ),
        ],
      _ => null,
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
      parts.add(
        '${cell.workoutSets} ${cell.workoutSets == 1 ? 'set' : 'sets'}',
      );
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
    const double cellSize = 13.5;
    const double cellGap = 4.5;

    final monthHeaders = <int, String>{};
    int? lastMonth;
    for (var w = 0; w < totalWeeks; w++) {
      final firstOfCol = widget.cells[w * 7].date;
      if (firstOfCol.month != lastMonth) {
        monthHeaders[w] = _shortMonth(firstOfCol.month);
        lastMonth = firstOfCol.month;
      }
    }

    return Column(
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
        const SizedBox(height: 5),
        Text(
          _selectedCell != null
              ? _describeCell(_selectedCell!)
              : 'Workout & diet consistency · tap any square',
          style: AnjaneyaTypography.bodyMuted.copyWith(
            fontSize: 12,
            color: _selectedCell != null
                ? AnjaneyaColors.textSecondary
                : AnjaneyaColors.textMuted,
          ),
        ),
        const SizedBox(height: AnjaneyaSpace.md),
        Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                    const SizedBox(height: 3),
                    Row(
                      children: List.generate(totalWeeks, (w) {
                        return Padding(
                          padding: EdgeInsets.only(
                            right: w < totalWeeks - 1 ? cellGap : 0,
                          ),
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
                                padding: const EdgeInsets.only(bottom: cellGap),
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedCell = cell),
                                  child: Container(
                                    width: cellSize,
                                    height: cellSize,
                                    decoration: BoxDecoration(
                                      color: _colorForKind(cell.kind),
                                      borderRadius: BorderRadius.circular(3.5),
                                      boxShadow: _glowForKind(cell.kind),
                                      border: isSelected
                                          ? Border.all(
                                              color: AnjaneyaColors.textPrimary,
                                              width: 1.2,
                                            )
                                          : null,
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
              ],
            ),
          ),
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
