import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/anjaneya_widgets.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/history_calendar_sheet.dart';

/// Locked Figma `Anjaneya — Home` dashboard (`01-home.png`).
///
/// Features:
/// - Date picker header (`SUN, DEC 6 ⌄`) + `ANJANEYA` display title
/// - Monochrome Sync / Process Queue icon + Settings gear icon (zero yellow dot)
/// - Session Hero Card with `Open Workouts` CTA
/// - Dual-arc readiness/macro ring + Volume / Calories / Protein metrics
/// - `Workout | Diet` segmented toggle with recent logs
/// - Smooth gold `7-DAY RHYTHM` Bezier line chart
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenLogAndRest,
    required this.onOpenWorkouts,
    required this.onOpenNeedsReview,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenLogAndRest;
  final VoidCallback onOpenWorkouts;
  final VoidCallback onOpenNeedsReview;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showDietLogs = false;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final selectedDate = controller.selectedDate;
    final dateKey = controller.selectedDateKey;
    final rhythmStart = selectedDate.subtract(const Duration(days: 6));
    final rhythmStartKey = formatLoggedDate(rhythmStart);
    final targets = controller.targets;

    return SafeArea(
      bottom: false,
      child: StreamBuilder<List<WorkoutSet>>(
        stream: controller.db.watchWorkoutSetsInRange(rhythmStartKey, dateKey),
        builder: (context, workoutRangeSnap) {
          final weekWorkouts = workoutRangeSnap.data ?? const <WorkoutSet>[];
          return StreamBuilder<List<DietEntry>>(
            stream:
                controller.db.watchDietEntriesInRange(rhythmStartKey, dateKey),
            builder: (context, dietRangeSnap) {
              final weekDiets = dietRangeSnap.data ?? const <DietEntry>[];

              final todayWorkouts = weekWorkouts
                  .where((w) => w.loggedDate == dateKey)
                  .toList(growable: false);
              final todayDiets = weekDiets
                  .where((d) => d.loggedDate == dateKey)
                  .toList(growable: false);

              final workoutSummary =
                  WorkoutDaySummary.fromSets(dateKey, todayWorkouts);
              final macroTotals = MacroTotals.fromEntries(todayDiets);

              final proteinRatio = targets.proteinG <= 0
                  ? 0.0
                  : (macroTotals.proteinG / targets.proteinG).clamp(0.0, 1.0);
              final kcalRatio = targets.kcal <= 0
                  ? 0.0
                  : (macroTotals.kcal / targets.kcal).clamp(0.0, 1.0);
              final readinessPct =
                  (((proteinRatio + kcalRatio) / 2.0) * 100).round();

              final rhythmValues = <double>[];
              final rhythmLabels = <String>[];
              for (var i = 0; i < 7; i++) {
                final d = rhythmStart.add(Duration(days: i));
                final key = formatLoggedDate(d);
                final setsCount =
                    weekWorkouts.where((w) => w.loggedDate == key).length;
                final dayKcal = weekDiets
                    .where((e) => e.loggedDate == key)
                    .fold<double>(0, (sum, e) => sum + e.kcal);
                final workoutScore = (setsCount / 12.0).clamp(0.0, 1.0);
                final dietScore = targets.kcal <= 0
                    ? 0.0
                    : (dayKcal / targets.kcal).clamp(0.0, 1.0);
                final combined =
                    (workoutScore * 0.55 + dietScore * 0.45).clamp(0.08, 1.0);
                rhythmValues.add(combined);
                rhythmLabels.add(AnjaneyaFormatters.weekdayInitial(d.weekday));
              }

              final heroTitle = _deriveSessionTitle(todayWorkouts);

              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  AnjaneyaSpace.lg,
                  AnjaneyaSpace.sm,
                  AnjaneyaSpace.lg,
                  124,
                ),
                children: [
                  _HomeHeader(
                    selectedDate: selectedDate,
                    onPickDate: () => showHistoryCalendarSheet(context),
                    onOpenSettings: widget.onOpenSettings,
                  ),
                  const SizedBox(height: AnjaneyaSpace.md),
                  _NeedsReviewInlineBanner(
                    onTap: widget.onOpenNeedsReview,
                  ),
                  AnjaneyaHeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(heroTitle, style: AnjaneyaTypography.heroTitle),
                        const SizedBox(height: 6),
                        Text(
                          '${workoutSummary.totalSets} '
                          '${workoutSummary.totalSets == 1 ? 'set' : 'sets'}  ·  '
                          '${AnjaneyaFormatters.wholeWithCommas(workoutSummary.totalVolumeKg)} kg  ·  '
                          '${AnjaneyaFormatters.wholeWithCommas(macroTotals.kcal)} kcal',
                          style: AnjaneyaTypography.bodyMuted.copyWith(
                            fontFeatures: AnjaneyaTypography.tabular,
                          ),
                        ),
                        const SizedBox(height: AnjaneyaSpace.md),
                        AnjaneyaPrimaryPillButton(
                          label: workoutSummary.totalSets > 0
                              ? 'Open Workouts'
                              : 'Start Logging',
                          onPressed: workoutSummary.totalSets > 0
                              ? widget.onOpenWorkouts
                              : widget.onOpenLogAndRest,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AnjaneyaSpace.xl),
                  Row(
                    children: [
                      DualArcRing(
                        outerProgress: proteinRatio,
                        innerProgress: kcalRatio,
                        centerLabel: '$readinessPct%',
                        size: 112,
                      ),
                      const SizedBox(width: AnjaneyaSpace.lg),
                      Expanded(
                        child: Column(
                          children: [
                            _QuietMetricRow(
                              label: 'Volume',
                              value:
                                  '${AnjaneyaFormatters.wholeWithCommas(workoutSummary.totalVolumeKg)} kg',
                            ),
                            const SizedBox(height: AnjaneyaSpace.sm),
                            _QuietMetricRow(
                              label: 'Calories',
                              value: AnjaneyaFormatters.wholeWithCommas(
                                macroTotals.kcal,
                              ),
                            ),
                            const SizedBox(height: AnjaneyaSpace.sm),
                            _QuietMetricRow(
                              label: 'Protein',
                              value:
                                  '${AnjaneyaFormatters.compactNumber(macroTotals.proteinG)}g  /  ${targets.proteinG.round()}g',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AnjaneyaSpace.xl),
                  _SegmentedLogToggle(
                    showDiet: _showDietLogs,
                    onChanged: (isDiet) =>
                        setState(() => _showDietLogs = isDiet),
                  ),
                  const SizedBox(height: AnjaneyaSpace.md),
                  if (!_showDietLogs)
                    _RecentWorkoutList(
                      sets: todayWorkouts,
                      onOpenLogAndRest: widget.onOpenLogAndRest,
                    )
                  else
                    _RecentDietList(
                      entries: todayDiets,
                      onOpenLogAndRest: widget.onOpenLogAndRest,
                    ),
                  const SizedBox(height: AnjaneyaSpace.xl),
                  const Text('7-DAY RHYTHM', style: AnjaneyaTypography.microLabel),
                  const SizedBox(height: AnjaneyaSpace.sm),
                  RhythmLineChart(
                    values: rhythmValues,
                    dayLabels: rhythmLabels,
                    activeIndex: 6,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _deriveSessionTitle(List<WorkoutSet> sets) {
    if (sets.isEmpty) return "TODAY'S SESSION";
    final names = sets.map((s) => s.exerciseName.toLowerCase()).join(' ');
    if (names.contains('squat') ||
        names.contains('leg') ||
        names.contains('calf') ||
        names.contains('lunge')) {
      return 'LOWER BODY DAY';
    }
    if (names.contains('pulldown') ||
        names.contains('row') ||
        names.contains('pull up') ||
        names.contains('deadlift')) {
      return 'UPPER PULL DAY';
    }
    if (names.contains('bench') ||
        names.contains('press') ||
        names.contains('tricep') ||
        names.contains('lateral')) {
      return 'UPPER PUSH DAY';
    }
    return 'TRAINING SESSION';
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.selectedDate,
    required this.onPickDate,
    required this.onOpenSettings,
  });

  final DateTime selectedDate;
  final VoidCallback onPickDate;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onPickDate,
                borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AnjaneyaFormatters.upperWeekdayMonthDay(selectedDate),
                        style: AnjaneyaTypography.microLabel,
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: 15,
                        color: AnjaneyaColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              const Text('ANJANEYA', style: AnjaneyaTypography.displayTitle),
            ],
          ),
        ),
        StreamBuilder<List<RawVoiceLog>>(
          stream: controller.db.watchPendingVoiceLogs(),
          builder: (context, pendingSnap) {
            final pendingCount = pendingSnap.data?.length ?? 0;
            final isProcessing = controller.queue.isProcessing;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  tooltip: isProcessing
                      ? 'Processing offline queue'
                      : 'Process offline queue',
                  onPressed: isProcessing
                      ? null
                      : () async {
                          await controller.processQueueNow();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  pendingCount == 0
                                      ? 'All offline voice logs are already parsed.'
                                      : 'Offline queue processed.',
                                ),
                              ),
                            );
                          }
                        },
                  icon: isProcessing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AnjaneyaColors.textSecondary,
                          ),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          size: 22,
                          color: AnjaneyaColors.textSecondary,
                        ),
                ),
                if (pendingCount > 0 && !isProcessing)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AnjaneyaColors.surfaceElevated,
                        borderRadius:
                            BorderRadius.circular(AnjaneyaRadius.pill),
                        border: Border.all(color: AnjaneyaColors.border),
                      ),
                      child: Text(
                        '$pendingCount',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: AnjaneyaColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          tooltip: 'Settings and offline models',
          onPressed: onOpenSettings,
          icon: const Icon(
            Icons.settings_outlined,
            size: 22,
            color: AnjaneyaColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _NeedsReviewInlineBanner extends StatelessWidget {
  const _NeedsReviewInlineBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return StreamBuilder<List<RawVoiceLog>>(
      stream: controller.db.watchNeedsReviewLogs(),
      builder: (context, snap) {
        final items = snap.data ?? const <RawVoiceLog>[];
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: AnjaneyaSpace.md),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AnjaneyaSpace.md,
                vertical: AnjaneyaSpace.sm,
              ),
              decoration: BoxDecoration(
                color: AnjaneyaColors.accentTint,
                borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
                border: Border.all(color: AnjaneyaColors.accent),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 18,
                    color: AnjaneyaColors.accent,
                  ),
                  const SizedBox(width: AnjaneyaSpace.sm),
                  Expanded(
                    child: Text(
                      '${items.length} voice ${items.length == 1 ? 'log needs' : 'logs need'} review',
                      style: AnjaneyaTypography.body.copyWith(
                        fontSize: 13,
                        color: AnjaneyaColors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: AnjaneyaColors.accent,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuietMetricRow extends StatelessWidget {
  const _QuietMetricRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AnjaneyaTypography.bodyMuted),
        const SizedBox(width: AnjaneyaSpace.xs),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value, style: AnjaneyaTypography.metricValue),
            ),
          ),
        ),
      ],
    );
  }
}

class _SegmentedLogToggle extends StatelessWidget {
  const _SegmentedLogToggle({
    required this.showDiet,
    required this.onChanged,
  });

  final bool showDiet;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AnjaneyaColors.surface,
          borderRadius: BorderRadius.circular(AnjaneyaRadius.sm),
          border: Border.all(color: AnjaneyaColors.hairline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SegmentButton(
              label: 'Workout',
              selected: !showDiet,
              onTap: () => onChanged(false),
            ),
            _SegmentButton(
              label: 'Diet',
              selected: showDiet,
              onTap: () => onChanged(true),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AnjaneyaColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: AnjaneyaTypography.body.copyWith(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AnjaneyaColors.textPrimary
                : AnjaneyaColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _RecentWorkoutList extends StatelessWidget {
  const _RecentWorkoutList({
    required this.sets,
    required this.onOpenLogAndRest,
  });

  final List<WorkoutSet> sets;
  final VoidCallback onOpenLogAndRest;

  @override
  Widget build(BuildContext context) {
    if (sets.isEmpty) {
      return _EmptyLogNotice(
        message: 'No workout sets logged for this day yet.',
        ctaLabel: 'Dictate Set',
        onTap: onOpenLogAndRest,
      );
    }
    final recent = sets.reversed.take(4).toList(growable: false);
    return Column(
      children: [
        for (var i = 0; i < recent.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${recent[i].exerciseName} · Set ${recent[i].setNumber}',
                    style: AnjaneyaTypography.body,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AnjaneyaSpace.sm),
                Text(
                  '${AnjaneyaFormatters.compactNumber(recent[i].weightKg)} kg  ×  ${recent[i].reps}',
                  style: AnjaneyaTypography.metricValue,
                ),
              ],
            ),
          ),
          if (i < recent.length - 1)
            const Divider(color: AnjaneyaColors.hairline, height: 1),
        ],
      ],
    );
  }
}

class _RecentDietList extends StatelessWidget {
  const _RecentDietList({
    required this.entries,
    required this.onOpenLogAndRest,
  });

  final List<DietEntry> entries;
  final VoidCallback onOpenLogAndRest;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return _EmptyLogNotice(
        message: 'No meals logged for this day yet.',
        ctaLabel: 'Dictate Meal',
        onTap: onOpenLogAndRest,
      );
    }
    final recent = entries.reversed.take(4).toList(growable: false);
    return Column(
      children: [
        for (var i = 0; i < recent.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${recent[i].itemName} · ${recent[i].quantityLabel}',
                    style: AnjaneyaTypography.body,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AnjaneyaSpace.sm),
                Text(
                  '${recent[i].kcal.round()} kcal',
                  style: AnjaneyaTypography.metricValue,
                ),
              ],
            ),
          ),
          if (i < recent.length - 1)
            const Divider(color: AnjaneyaColors.hairline, height: 1),
        ],
      ],
    );
  }
}

class _EmptyLogNotice extends StatelessWidget {
  const _EmptyLogNotice({
    required this.message,
    required this.ctaLabel,
    required this.onTap,
  });

  final String message;
  final String ctaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnjaneyaCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AnjaneyaSpace.md,
        vertical: AnjaneyaSpace.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(message, style: AnjaneyaTypography.bodyMuted),
          ),
          TextButton(
            onPressed: onTap,
            child: Text(
              ctaLabel,
              style: const TextStyle(
                color: AnjaneyaColors.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
