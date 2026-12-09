import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';

/// Opens the locked Figma `History Calendar` modal bottom sheet (`07-history-calendar.png`).
Future<void> showHistoryCalendarSheet(BuildContext context) {
  final controller = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AnjaneyaColors.surface,
    builder: (sheetCtx) => AppScope(
      controller: controller,
      child: _HistoryCalendarSheet(initialDate: controller.selectedDate),
    ),
  );
}

class _HistoryCalendarSheet extends StatefulWidget {
  const _HistoryCalendarSheet({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_HistoryCalendarSheet> createState() => _HistoryCalendarSheetState();
}

class _HistoryCalendarSheetState extends State<_HistoryCalendarSheet> {
  late DateTime _displayedMonth;
  late DateTime _draftDate;

  @override
  void initState() {
    super.initState();
    _draftDate = DateTime(
      widget.initialDate.year,
      widget.initialDate.month,
      widget.initialDate.day,
    );
    _displayedMonth = DateTime(_draftDate.year, _draftDate.month, 1);
  }

  void _stepMonth(int delta) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + delta,
        1,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final monthStart = DateTime(_displayedMonth.year, _displayedMonth.month, 1);
    final monthEnd =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0);
    final startKey = formatLoggedDate(monthStart);
    final endKey = formatLoggedDate(monthEnd);

    // Leading days from previous month so grid always starts on Monday.
    final leadingDays = (monthStart.weekday - 1) % 7;
    final gridStart = monthStart.subtract(Duration(days: leadingDays));
    final totalCells = ((leadingDays + monthEnd.day) <= 35) ? 35 : 42;
    final draftKey = formatLoggedDate(_draftDate);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AnjaneyaSpace.lg,
          AnjaneyaSpace.sm,
          AnjaneyaSpace.lg,
          AnjaneyaSpace.lg,
        ),
        child: StreamBuilder<List<WorkoutSet>>(
          stream: controller.db.watchWorkoutSetsInRange(startKey, endKey),
          builder: (context, workoutSnap) {
            final workouts = workoutSnap.data ?? const <WorkoutSet>[];
            return StreamBuilder<List<DietEntry>>(
              stream: controller.db.watchDietEntriesInRange(startKey, endKey),
              builder: (context, dietSnap) {
                final diets = dietSnap.data ?? const <DietEntry>[];

                final activeDates = <String>{
                  for (final w in workouts) w.loggedDate,
                  for (final d in diets) d.loggedDate,
                };

                final draftSets = workouts
                    .where((w) => w.loggedDate == draftKey)
                    .length;
                final draftKcal = diets
                    .where((d) => d.loggedDate == draftKey)
                    .fold<double>(0, (sum, d) => sum + d.kcal);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SheetDragHandle(),
                    Row(
                      children: [
                        const Text(
                          'HISTORY',
                          style: AnjaneyaTypography.displayTitle,
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Previous month',
                          onPressed: () => _stepMonth(-1),
                          icon: const Icon(
                            Icons.chevron_left,
                            color: AnjaneyaColors.textSecondary,
                          ),
                        ),
                        Text(
                          AnjaneyaFormatters.shortMonthYear(_displayedMonth),
                          style: AnjaneyaTypography.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          onPressed: () => _stepMonth(1),
                          icon: const Icon(
                            Icons.chevron_right,
                            color: AnjaneyaColors.textSecondary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Close history',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close,
                            color: AnjaneyaColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Row(
                      children: [
                        for (var wd = 1; wd <= 7; wd++)
                          Expanded(
                            child: Text(
                              AnjaneyaFormatters.weekdayInitial(wd),
                              textAlign: TextAlign.center,
                              style: AnjaneyaTypography.microLabel,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.sm),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalCells,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 4,
                        childAspectRatio: 0.92,
                      ),
                      itemBuilder: (context, index) {
                        final cellDate = gridStart.add(Duration(days: index));
                        final inMonth = cellDate.month == _displayedMonth.month;
                        final key = formatLoggedDate(cellDate);
                        final isSelected = key == draftKey;
                        final hasActivity = activeDates.contains(key);

                        return InkWell(
                          borderRadius:
                              BorderRadius.circular(AnjaneyaRadius.pill),
                          onTap: () {
                            setState(() {
                              _draftDate = cellDate;
                              if (!inMonth) {
                                _displayedMonth = DateTime(
                                  cellDate.year,
                                  cellDate.month,
                                  1,
                                );
                              }
                            });
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? AnjaneyaColors.accent
                                      : Colors.transparent,
                                ),
                                child: Text(
                                  '${cellDate.day}',
                                  style:
                                      AnjaneyaTypography.metricValue.copyWith(
                                    fontSize: 14,
                                    color: isSelected
                                        ? AnjaneyaColors.onAccent
                                        : inMonth
                                            ? AnjaneyaColors.textPrimary
                                            : AnjaneyaColors.textSubtle,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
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
                        );
                      },
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    const Divider(color: AnjaneyaColors.hairline, height: 1),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${AnjaneyaFormatters.upperWeekdayMonthDay(_draftDate)} '
                            '· $draftSets ${draftSets == 1 ? 'set' : 'sets'} '
                            '· ${AnjaneyaFormatters.wholeWithCommas(draftKcal)} kcal',
                            style: AnjaneyaTypography.body.copyWith(
                              fontSize: 13,
                              fontFeatures: AnjaneyaTypography.tabular,
                            ),
                          ),
                        ),
                        const SizedBox(width: AnjaneyaSpace.sm),
                        AnjaneyaPrimaryPillButton(
                          label: 'Jump to Day',
                          onPressed: () {
                            controller.setSelectedDate(_draftDate);
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
