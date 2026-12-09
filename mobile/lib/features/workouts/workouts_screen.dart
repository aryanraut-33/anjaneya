import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import 'edit_workout_set_sheet.dart';
import 'history_calendar_sheet.dart';

/// Locked Figma `Anjaneya — Workouts` screen (`02-workouts.png`).
///
/// Features:
/// - Date stepper (`< Dec 6 ⌄ >`) + 7-day mini strip with gold activity dots
/// - Dark session hero card showing `SETS`, `REPS`, and gold `VOLUME`
/// - Grouped exercise lists with inline tap-to-edit (`FR-12`)
class WorkoutsScreen extends StatelessWidget {
  const WorkoutsScreen({
    super.key,
    required this.onOpenLogAndRest,
  });

  final VoidCallback onOpenLogAndRest;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final selectedDate = controller.selectedDate;
    final dateKey = controller.selectedDateKey;

    // Week strip anchored to Monday..Sunday of the selected date's week.
    final mondayOffset = (selectedDate.weekday - 1) % 7;
    final weekStart = selectedDate.subtract(Duration(days: mondayOffset));
    final weekEnd = weekStart.add(const Duration(days: 6));

    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<WorkoutSet>>(
        stream: controller.db.watchWorkoutSetsInRange(
          formatLoggedDate(weekStart),
          formatLoggedDate(weekEnd),
        ),
        builder: (context, weekSnap) {
          final weekSets = weekSnap.data ?? const <WorkoutSet>[];
          final activeDates = {for (final s in weekSets) s.loggedDate};
          final daySets = weekSets
              .where((s) => s.loggedDate == dateKey)
              .toList(growable: false);
          final summary = WorkoutDaySummary.fromSets(dateKey, daySets);

          // Group sets by exercise name preserving first-seen order.
          final grouped = <String, List<WorkoutSet>>{};
          for (final set in daySets) {
            grouped.putIfAbsent(set.exerciseName, () => []).add(set);
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AnjaneyaSpace.lg,
              AnjaneyaSpace.sm,
              AnjaneyaSpace.lg,
              124,
            ),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'WORKOUTS',
                      style: AnjaneyaTypography.displayTitle,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _DateStepper(
                    date: selectedDate,
                    onPrevious: () => controller.stepSelectedDate(-1),
                    onNext: () => controller.stepSelectedDate(1),
                    onPickDate: () => showHistoryCalendarSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              _WeekStrip(
                weekStart: weekStart,
                selectedDateKey: dateKey,
                activeDates: activeDates,
                onSelectDate: controller.setSelectedDate,
              ),
              const SizedBox(height: AnjaneyaSpace.md),
              AnjaneyaHeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      daySets.isEmpty ? 'REST DAY' : _sessionHeading(daySets),
                      style: AnjaneyaTypography.heroTitle,
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Row(
                      children: [
                        _HeroStat(
                          value: '${summary.totalSets}',
                          label: 'SETS',
                        ),
                        const SizedBox(width: AnjaneyaSpace.xxl),
                        _HeroStat(
                          value: '${summary.totalReps}',
                          label: 'REPS',
                        ),
                        const Spacer(),
                        _HeroStat(
                          value:
                              '${AnjaneyaFormatters.wholeWithCommas(summary.totalVolumeKg)} kg',
                          label: 'VOLUME',
                          highlight: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AnjaneyaSpace.xl),
              if (grouped.isEmpty)
                AnjaneyaCard(
                  padding: const EdgeInsets.all(AnjaneyaSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'No sets logged for this date',
                        style: AnjaneyaTypography.sectionTitle,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tap the gold LOG button below to dictate your sets completely offline.',
                        style: AnjaneyaTypography.bodyMuted,
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                      AnjaneyaPrimaryPillButton(
                        label: 'Open Log & Rest',
                        onPressed: onOpenLogAndRest,
                      ),
                    ],
                  ),
                )
              else
                for (final entry in grouped.entries) ...[
                  _ExerciseGroupSection(
                    exerciseName: entry.key,
                    sets: entry.value,
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                ],
            ],
          );
        },
      ),
    );
  }

  String _sessionHeading(List<WorkoutSet> sets) {
    final names = sets.map((s) => s.exerciseName.toLowerCase()).join(' ');
    if (names.contains('squat') || names.contains('leg')) {
      return 'LOWER BODY DAY';
    }
    if (names.contains('pulldown') ||
        names.contains('row') ||
        names.contains('deadlift')) {
      return 'UPPER PULL DAY';
    }
    if (names.contains('bench') ||
        names.contains('press') ||
        names.contains('tricep')) {
      return 'UPPER PUSH DAY';
    }
    return 'TRAINING SESSION';
  }
}

class _DateStepper extends StatelessWidget {
  const _DateStepper({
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
          onPressed: onPrevious,
          icon: const Icon(
            Icons.chevron_left,
            size: 20,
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
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: AnjaneyaColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next day',
          onPressed: onNext,
          icon: const Icon(
            Icons.chevron_right,
            size: 20,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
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
                            fontSize: 14,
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

class _HeroStat extends StatelessWidget {
  const _HeroStat({
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AnjaneyaTypography.metricLarge.copyWith(
            color: highlight
                ? AnjaneyaColors.accent
                : AnjaneyaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AnjaneyaTypography.microLabel),
      ],
    );
  }
}

class _ExerciseGroupSection extends StatelessWidget {
  const _ExerciseGroupSection({
    required this.exerciseName,
    required this.sets,
  });

  final String exerciseName;
  final List<WorkoutSet> sets;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                exerciseName,
                style: AnjaneyaTypography.sectionTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${sets.length} ${sets.length == 1 ? 'set' : 'sets'}',
              style: AnjaneyaTypography.bodyMuted,
            ),
          ],
        ),
        const SizedBox(height: AnjaneyaSpace.xs),
        for (var i = 0; i < sets.length; i++) ...[
          InkWell(
            onTap: () => showEditWorkoutSetSheet(context, workoutSet: sets[i]),
            borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Set ${sets[i].setNumber}  ·  '
                      '${AnjaneyaFormatters.compactNumber(sets[i].weightKg)} kg  ·  '
                      '${sets[i].reps} reps',
                      style: AnjaneyaTypography.body.copyWith(
                        color: AnjaneyaColors.textSecondary,
                        fontFeatures: AnjaneyaTypography.tabular,
                      ),
                    ),
                  ),
                  if (sets[i].isEdited)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        'EDITED',
                        style: AnjaneyaTypography.microLabel.copyWith(
                          fontSize: 9,
                          color: AnjaneyaColors.accent,
                        ),
                      ),
                    ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AnjaneyaColors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          if (i < sets.length - 1)
            const Divider(color: AnjaneyaColors.hairline, height: 1),
        ],
      ],
    );
  }
}
