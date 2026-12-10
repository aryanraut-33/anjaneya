import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../profile/user_profile.dart';
import '../share/anjaneya_share_card.dart';
import 'edit_workout_set_sheet.dart';
import 'history_calendar_sheet.dart';
import 'muscle_sculpt_3d.dart';
import 'workout_intelligence.dart';

/// Locked Figma `Anjaneya — Workouts` screen (`02-workouts.png`) with
/// manual exercise/set logging alongside voice dictation.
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

    final mondayOffset = (selectedDate.weekday - 1) % 7;
    final weekStart = selectedDate.subtract(Duration(days: mondayOffset));
    final weekEnd = weekStart.add(const Duration(days: 6));

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AnjaneyaSpace.lg,
              AnjaneyaSpace.sm,
              AnjaneyaSpace.lg,
              AnjaneyaSpace.xs,
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'WORKOUTS',
                    style: AnjaneyaTypography.displayTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AnjaneyaDateStepper(
                  date: selectedDate,
                  onPrevious: () => controller.stepSelectedDate(-1),
                  onNext: () => controller.stepSelectedDate(1),
                  onPickDate: () => showHistoryCalendarSheet(context),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<WorkoutSet>>(
              stream: controller.db.watchAllWorkoutSets(),
              builder: (context, allSnap) {
                final allSets = allSnap.data ?? const <WorkoutSet>[];
                final weekStartKey = formatLoggedDate(weekStart);
                final weekEndKey = formatLoggedDate(weekEnd);
                final weekSets = allSets
                    .where(
                      (s) =>
                          s.loggedDate.compareTo(weekStartKey) >= 0 &&
                          s.loggedDate.compareTo(weekEndKey) <= 0,
                    )
                    .toList(growable: false);
                final activeDates = {for (final s in weekSets) s.loggedDate};
                final daySets = weekSets
                    .where((s) => s.loggedDate == dateKey)
                    .toList(growable: false);
                final summary = WorkoutDaySummary.fromSets(dateKey, daySets);
                final prSetIds = StrengthAnalytics.findPrSetIds(allSets);

                final grouped = <String, List<WorkoutSet>>{};
                for (final set in daySets) {
                  grouped.putIfAbsent(set.exerciseName, () => []).add(set);
                }

                return Stack(
                  children: [
                    ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AnjaneyaSpace.lg,
                        AnjaneyaSpace.sm,
                        AnjaneyaSpace.lg,
                        96,
                      ),
                      children: [
                        AnjaneyaWeekStrip(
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            daySets.isEmpty ? 'REST DAY' : "TODAY'S WORKOUT",
                            style: AnjaneyaTypography.heroTitle,
                          ),
                        ),
                        if (daySets.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'Share session card',
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              final dayPrs = daySets
                                  .where((s) => prSetIds.contains(s.id))
                                  .length;
                              final activeDates = {
                                for (final s in allSets) s.loggedDate,
                              };
                              final streaks = ActivityAnalytics.computeStreaks(
                                today: controller.now,
                                activeDateKeys: activeDates,
                                restDays:
                                    controller.userProfile?.restDays ?? const {},
                              );
                              showAnjaneyaShareSheet(
                                context,
                                date: selectedDate,
                                daySets: daySets,
                                prsHit: dayPrs,
                                currentStreak: streaks.currentStreak,
                                athleteName: controller.userProfile?.name,
                              );
                            },
                            icon: const Icon(
                              Icons.ios_share_rounded,
                              size: 18,
                              color: AnjaneyaColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        InkWell(
                          onTap: () => showAddWorkoutSetSheet(context),
                          borderRadius:
                              BorderRadius.circular(AnjaneyaRadius.pill),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AnjaneyaColors.surfaceElevated
                                  .withValues(alpha: 0.85),
                              borderRadius:
                                  BorderRadius.circular(AnjaneyaRadius.pill),
                              border: Border.all(
                                color: AnjaneyaColors.glassBorder,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.add,
                                  size: 14,
                                  color: AnjaneyaColors.textPrimary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Add Set',
                                  style: AnjaneyaTypography.microLabel.copyWith(
                                    color: AnjaneyaColors.textPrimary,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'No sets logged yet.',
                      style: AnjaneyaTypography.bodyMuted,
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Wrap(
                      spacing: AnjaneyaSpace.sm,
                      runSpacing: AnjaneyaSpace.sm,
                      children: [
                        AnjaneyaPrimaryPillButton(
                          label: '+ Add Exercise',
                          onPressed: () => showAddWorkoutSetSheet(context),
                        ),
                        AnjaneyaSecondaryPillButton(
                          label: 'Dictate',
                          onPressed: onOpenLogAndRest,
                        ),
                      ],
                    ),
                  ],
                )
              else
                for (final entry in grouped.entries) ...[
                  _ExerciseGroupSection(
                    exerciseName: entry.key,
                    sets: entry.value,
                    prSetIds: prSetIds,
                    ghostTarget: StrengthAnalytics.ghostTargetFor(
                      exerciseName: entry.key,
                      currentDateKey: dateKey,
                      allSets: allSets,
                    ),
                  ),
                  const SizedBox(height: AnjaneyaSpace.lg),
                ],
                ],
              ),
              Positioned(
                right: AnjaneyaSpace.lg,
                bottom: 20,
                child: MuscleSculptFloatingButton(
                  sets: daySets,
                  allSets: allSets,
                  referenceDate: selectedDate,
                ),
              ),
            ],
          );
              },
            ),
          ),
        ],
      ),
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
    required this.prSetIds,
    this.ghostTarget,
  });

  final String exerciseName;
  final List<WorkoutSet> sets;
  final Set<int> prSetIds;
  final GhostSetTarget? ghostTarget;

  @override
  Widget build(BuildContext context) {
    final last = sets.last;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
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
            const SizedBox(width: AnjaneyaSpace.sm),
            InkWell(
              onTap: () => showAddWorkoutSetSheet(
                context,
                prefillExercise: exerciseName,
                initialSetNumber: sets.length + 1,
                prefillWeightKg: last.weightKg,
                prefillReps: last.reps,
              ),
              borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  '+ Set',
                  style: AnjaneyaTypography.microLabel.copyWith(
                    color: AnjaneyaColors.accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (ghostTarget != null) ...[
          const SizedBox(height: 3),
          Text(
            ghostTarget!.whisperText,
            style: AnjaneyaTypography.bodyMuted.copyWith(
              fontSize: 11.5,
              color: AnjaneyaColors.textMuted,
              fontFeatures: AnjaneyaTypography.tabular,
            ),
          ),
        ],
        const SizedBox(height: 4),
        for (var i = 0; i < sets.length; i++) ...[
          InkWell(
            onTap: () => showEditWorkoutSetSheet(context, workoutSet: sets[i]),
            borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Set ${sets[i].setNumber}  ·  '
                      '${sets[i].weightKg == 0 ? 'Bodyweight' : '${AnjaneyaFormatters.compactNumber(sets[i].weightKg)} kg'}  ·  '
                      '${sets[i].reps} reps',
                      style: AnjaneyaTypography.body.copyWith(
                        color: AnjaneyaColors.textSecondary,
                        fontFeatures: AnjaneyaTypography.tabular,
                      ),
                    ),
                  ),
                  if (prSetIds.contains(sets[i].id)) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AnjaneyaColors.accentTint,
                        borderRadius: BorderRadius.circular(AnjaneyaRadius.pill),
                        border: Border.all(
                          color: AnjaneyaColors.accent.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'PR',
                        style: AnjaneyaTypography.microLabel.copyWith(
                          fontSize: 9.5,
                          letterSpacing: 0.8,
                          color: AnjaneyaColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  const Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: AnjaneyaColors.textSubtle,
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
