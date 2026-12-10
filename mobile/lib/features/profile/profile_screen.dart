import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import 'activity_heatmap_card.dart';
import 'profile_setup_screen.dart';
import 'user_profile.dart';
import 'weekly_checkin_sheet.dart';
import 'weight_progression_card.dart';

/// Minimal obsidian Profile screen showcasing athlete stats, rest-day-aware
/// streaks, GitHub-style combined activity heatmap, and weight progression.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.onReplayWalkthrough,
  });

  final VoidCallback? onReplayWalkthrough;

  static const Map<int, String> _weekdayNames = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final profile = controller.userProfile;

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Sticky minimal header
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AnjaneyaSpace.md,
                AnjaneyaSpace.sm,
                AnjaneyaSpace.md,
                AnjaneyaSpace.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: AnjaneyaColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'PROFILE',
                      style: AnjaneyaTypography.displayTitle,
                    ),
                  ),
                  if (onReplayWalkthrough != null)
                    IconButton(
                      tooltip: 'App walkthrough',
                      onPressed: () {
                        Navigator.of(context).pop();
                        onReplayWalkthrough!();
                      },
                      icon: const Icon(
                        Icons.help_outline_rounded,
                        size: 20,
                        color: AnjaneyaColors.textSecondary,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Edit profile',
                    onPressed: () async {
                      await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => ProfileSetupScreen(
                            initialProfile: profile,
                            isEditing: true,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AnjaneyaColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AnjaneyaColors.hairline),
            Expanded(
              child: profile == null
                  ? _EmptyProfileState(
                      onSetup: () {
                        Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => const ProfileSetupScreen(),
                          ),
                        );
                      },
                    )
                  : _ProfileBody(
                      profile: profile,
                      controller: controller,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.controller,
  });

  final UserProfile profile;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<WorkoutSet>>(
      stream: controller.db.watchAllWorkoutSets(),
      builder: (context, workoutSnap) {
        final workouts = workoutSnap.data ?? const <WorkoutSet>[];
        return StreamBuilder<List<DietEntry>>(
          stream: controller.db.watchAllDietEntries(),
          builder: (context, dietSnap) {
            final diets = dietSnap.data ?? const <DietEntry>[];
            return StreamBuilder<List<BodyCheckIn>>(
              stream: controller.db.watchBodyCheckIns(),
              builder: (context, checkInSnap) {
                final checkIns = checkInSnap.data ?? const <BodyCheckIn>[];

                final workoutSetsByDate = <String, int>{};
                var lifetimeVolumeKg = 0.0;
                for (final w in workouts) {
                  workoutSetsByDate[w.loggedDate] =
                      (workoutSetsByDate[w.loggedDate] ?? 0) + 1;
                  lifetimeVolumeKg += w.weightKg * w.reps;
                }

                final dietEntriesByDate = <String, int>{};
                for (final d in diets) {
                  dietEntriesByDate[d.loggedDate] =
                      (dietEntriesByDate[d.loggedDate] ?? 0) + 1;
                }

                final activeDates = <String>{
                  ...workoutSetsByDate.keys,
                  ...dietEntriesByDate.keys,
                };

                final now = controller.now;
                final streaks = ActivityAnalytics.computeStreaks(
                  today: now,
                  activeDateKeys: activeDates,
                  restDays: profile.restDays,
                );
                final heatmapCells = ActivityAnalytics.buildHeatmap(
                  today: now,
                  workoutSetsByDate: workoutSetsByDate,
                  dietEntriesByDate: dietEntriesByDate,
                  restDays: profile.restDays,
                  weeks: 16,
                );

                final restDayLabels = (profile.restDays.toList()..sort())
                    .map((d) => ProfileScreen._weekdayNames[d] ?? '')
                    .where((s) => s.isNotEmpty)
                    .toList(growable: false);

                final daysUntilCheckIn = profile.daysUntilNextCheckIn(now);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.md,
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.xxl,
                  ),
                  children: [
                    // Athlete identity row
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AnjaneyaColors.accentTint,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AnjaneyaColors.accent
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            profile.initials,
                            style: AnjaneyaTypography.heroTitle.copyWith(
                              color: AnjaneyaColors.accent,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: AnjaneyaSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.name,
                                style: AnjaneyaTypography.heroTitle.copyWith(
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${profile.goal.label}  ·  ${profile.trainingSplit.label}',
                                style: AnjaneyaTypography.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),

                    // Weekly check-in reminder if due
                    if (controller.isWeeklyCheckInDue) ...[
                      WeeklyCheckInBanner(
                        onLogNow: () => showWeeklyCheckInSheet(context),
                        onSnooze: () => controller.snoozeWeeklyReminderToday(),
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                    ],

                    // Streak & Lifetime Growth Row
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AnjaneyaSpace.md,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AnjaneyaColors.surface,
                        borderRadius: BorderRadius.circular(AnjaneyaRadius.md),
                        border: Border.all(color: AnjaneyaColors.hairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _GrowthMetric(
                              label: 'STREAK',
                              value: '${streaks.currentStreak}d',
                              accentColor: AnjaneyaColors.heatmapGreen4,
                            ),
                          ),
                          const _VerticalHairline(),
                          Expanded(
                            child: _GrowthMetric(
                              label: 'BEST',
                              value: '${streaks.longestStreak}d',
                              accentColor: AnjaneyaColors.accent,
                            ),
                          ),
                          const _VerticalHairline(),
                          Expanded(
                            child: _GrowthMetric(
                              label: 'LIFETIME VOL',
                              value:
                                  '${AnjaneyaFormatters.wholeWithCommas(lifetimeVolumeKg)} kg',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),

                    // GitHub-style Combined Activity Heatmap
                    ActivityHeatmapCard(
                      cells: heatmapCells,
                      streaks: streaks,
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),

                    // Weight Progression Line Chart
                    WeightProgressionCard(
                      checkIns: checkIns,
                      currentWeightKg: profile.currentWeightKg,
                      targetWeightKg: profile.targetWeightKg,
                      onLogWeight: () => showWeeklyCheckInSheet(context),
                    ),
                    const SizedBox(height: AnjaneyaSpace.lg),

                    // Minimal hairline-separated Profile Details
                    const Text(
                      'ATHLETE DETAILS',
                      style: AnjaneyaTypography.microLabel,
                    ),
                    const SizedBox(height: AnjaneyaSpace.xs),
                    _DetailRow(
                      label: 'Body Stats',
                      value:
                          '${profile.age} yrs · ${profile.gender} · ${profile.heightCm.round()} cm',
                    ),
                    const Divider(height: 1, color: AnjaneyaColors.hairline),
                    _DetailRow(
                      label: 'BMI',
                      value:
                          '${profile.bmi.toStringAsFixed(1)} · ${profile.bmiCategory}',
                    ),
                    if (profile.bodyFatPct != null) ...[
                      const Divider(height: 1, color: AnjaneyaColors.hairline),
                      _DetailRow(
                        label: 'Body Fat',
                        value: '${profile.bodyFatPct!.toStringAsFixed(1)}%',
                      ),
                    ],
                    const Divider(height: 1, color: AnjaneyaColors.hairline),
                    _DetailRow(
                      label: 'Experience',
                      value:
                          '${profile.experienceLevel.label} · ${profile.activityLevel.label}',
                    ),
                    const Divider(height: 1, color: AnjaneyaColors.hairline),
                    _DetailRow(
                      label: 'Designated Rest Days',
                      value: restDayLabels.isEmpty
                          ? 'None'
                          : restDayLabels.join(', '),
                      valueColor: restDayLabels.isEmpty
                          ? null
                          : AnjaneyaColors.heatmapRestDay,
                    ),
                    const Divider(height: 1, color: AnjaneyaColors.hairline),
                    _DetailRow(
                      label: 'Next Weekly Check-In',
                      value: daysUntilCheckIn == 0
                          ? 'Due today'
                          : 'In $daysUntilCheckIn ${daysUntilCheckIn == 1 ? 'day' : 'days'}',
                      valueColor: daysUntilCheckIn == 0
                          ? AnjaneyaColors.accent
                          : null,
                    ),

                    // Recent Weight Check-Ins (last 5)
                    if (checkIns.isNotEmpty) ...[
                      const SizedBox(height: AnjaneyaSpace.lg),
                      const Text(
                        'RECENT CHECK-INS',
                        style: AnjaneyaTypography.microLabel,
                      ),
                      const SizedBox(height: AnjaneyaSpace.xs),
                      ...checkIns.reversed.take(5).map((c) {
                        final bfText = c.bodyFatPct != null
                            ? ' · ${c.bodyFatPct!.toStringAsFixed(1)}% BF'
                            : '';
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.loggedDate,
                                          style: AnjaneyaTypography.body
                                              .copyWith(
                                            fontFeatures:
                                                AnjaneyaTypography.tabular,
                                          ),
                                        ),
                                        if (c.note != null &&
                                            c.note!.isNotEmpty)
                                          Text(
                                            c.note!,
                                            style: AnjaneyaTypography.bodyMuted
                                                .copyWith(fontSize: 12),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${c.weightKg.toStringAsFixed(1)} kg$bfText',
                                    style: AnjaneyaTypography.metricValue,
                                  ),
                                ],
                              ),
                            ),
                            const Divider(
                              height: 1,
                              color: AnjaneyaColors.hairline,
                            ),
                          ],
                        );
                      }),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _GrowthMetric extends StatelessWidget {
  const _GrowthMetric({
    required this.label,
    required this.value,
    this.accentColor,
  });

  final String label;
  final String value;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AnjaneyaTypography.metricLarge.copyWith(
            fontSize: 18,
            color: accentColor ?? AnjaneyaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
        ),
      ],
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 30,
      color: AnjaneyaColors.hairline,
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AnjaneyaTypography.bodyMuted.copyWith(
                fontSize: 13.5,
                color: AnjaneyaColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AnjaneyaTypography.body.copyWith(
                fontWeight: FontWeight.w500,
                color: valueColor ?? AnjaneyaColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyProfileState extends StatelessWidget {
  const _EmptyProfileState({required this.onSetup});
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AnjaneyaSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_outline_rounded,
              size: 40,
              color: AnjaneyaColors.textMuted,
            ),
            const SizedBox(height: AnjaneyaSpace.md),
            const Text('Set Up Your Profile', style: AnjaneyaTypography.heroTitle),
            const SizedBox(height: 6),
            const Text(
              'Save your gym stats, rest days, and start tracking your streak and weight progression.',
              textAlign: TextAlign.center,
              style: AnjaneyaTypography.bodyMuted,
            ),
            const SizedBox(height: AnjaneyaSpace.lg),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AnjaneyaColors.primaryButtonBg,
                foregroundColor: AnjaneyaColors.primaryButtonFg,
                shape: const StadiumBorder(),
              ),
              onPressed: onSetup,
              child: const Text('Create Profile'),
            ),
          ],
        ),
      ),
    );
  }
}
