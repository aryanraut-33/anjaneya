import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../../core/theme/anjaneya_tokens.dart';
import '../../core/theme/date_formatters.dart';
import '../workouts/workout_intelligence.dart';
import 'activity_heatmap_card.dart';
import 'pr_wall_section.dart';
import 'profile_setup_screen.dart';
import 'user_profile.dart';
import 'weekly_checkin_sheet.dart';
import 'weekly_coach_brief_section.dart';
import 'weight_progression_card.dart';

/// Editorial, boxless obsidian Profile screen with generous whitespace,
/// ambient luminance, rest-day-aware streak hero, open-canvas GitHub heatmap,
/// weight progression curve, and daily nutrition targets.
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

  Future<void> _openEditor(BuildContext context, UserProfile? profile) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProfileSetupScreen(
          initialProfile: profile,
          isEditing: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final profile = controller.userProfile;

    return Scaffold(
      backgroundColor: AnjaneyaColors.background,
      body: Stack(
        children: [
          // Whisper-soft atmospheric radial spotlight (no hard edges or boxes)
          Positioned(
            top: -110,
            left: -40,
            right: -40,
            height: 320,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.2),
                    radius: 0.9,
                    colors: [
                      AnjaneyaColors.accent.withValues(alpha: 0.11),
                      AnjaneyaColors.background.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Sticky minimal header (zero bottom divider)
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
                        onPressed: () => _openEditor(context, profile),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: AnjaneyaColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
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
                          onEditProfile: () => _openEditor(context, profile),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.profile,
    required this.controller,
    required this.onEditProfile,
  });

  final UserProfile profile;
  final AppController controller;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final targets = controller.targets;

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
                final bodyStatSecondary = profile.bodyFatPct != null
                    ? '${profile.gender} · ${profile.bodyFatPct!.toStringAsFixed(1)}% body fat'
                    : profile.gender;
                final prWall = StrengthAnalytics.computePrWall(
                  workouts,
                  limit: 5,
                );
                final coachBrief = WeeklyCoachBrief.compute(
                  now: now,
                  allWorkouts: workouts,
                  allDiets: diets,
                  checkIns: checkIns,
                  profile: profile,
                  targets: targets,
                );

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.lg,
                    AnjaneyaSpace.xxl + 8,
                  ),
                  children: [
                    // 1. Athlete Identity Hero (boxless)
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                AnjaneyaColors.accent.withValues(alpha: 0.24),
                                AnjaneyaColors.accent.withValues(alpha: 0.06),
                              ],
                            ),
                            border: Border.all(
                              color: AnjaneyaColors.accent
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            profile.initials,
                            style: AnjaneyaTypography.heroTitle.copyWith(
                              color: AnjaneyaColors.accent,
                              fontSize: 19,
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
                                style: AnjaneyaTypography.displayTitle.copyWith(
                                  fontSize: 24,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${profile.goal.label}  ·  ${profile.trainingSplit.label}',
                                style: AnjaneyaTypography.bodyMuted.copyWith(
                                  color: AnjaneyaColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    if (controller.isWeeklyCheckInDue) ...[
                      const SizedBox(height: AnjaneyaSpace.lg),
                      WeeklyCheckInBanner(
                        onLogNow: () => showWeeklyCheckInSheet(context),
                        onSnooze: () => controller.snoozeWeeklyReminderToday(),
                      ),
                    ],

                    // 2. Compact Editorial Streak + Best / Volume Lockup
                    const SizedBox(height: AnjaneyaSpace.xl),
                    IntrinsicHeight(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Hero Streak (left anchor)
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    '${streaks.currentStreak}',
                                    style: AnjaneyaTypography.displayTitle
                                        .copyWith(
                                      fontSize: 44,
                                      height: 1.0,
                                      letterSpacing: -0.6,
                                      color: AnjaneyaColors.heatmapGreen4,
                                      fontFeatures: AnjaneyaTypography.tabular,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    streaks.currentStreak == 1 ? 'day' : 'days',
                                    style: AnjaneyaTypography.bodyMuted
                                        .copyWith(
                                      fontSize: 13.5,
                                      color: AnjaneyaColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              const Text(
                                'CURRENT STREAK',
                                style: AnjaneyaTypography.microLabel,
                              ),
                            ],
                          ),
                          // Feathered vertical gold filament
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Container(
                              width: 1,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    AnjaneyaColors.accent.withValues(alpha: 0.0),
                                    AnjaneyaColors.accent
                                        .withValues(alpha: 0.38),
                                    AnjaneyaColors.accent.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Compact stacked Best & Lifetime Volume
                          Flexible(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _CompactMetricLine(
                                  label: 'BEST',
                                  value: '${streaks.longestStreak}d',
                                  valueColor: AnjaneyaColors.accent,
                                ),
                                const SizedBox(height: 10),
                                _CompactMetricLine(
                                  label: 'LIFETIME',
                                  value:
                                      '${AnjaneyaFormatters.wholeWithCommas(lifetimeVolumeKg)} kg',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const _EditorialHorizonDivider(),

                    // 3. Open-Canvas GitHub Activity Heatmap
                    ActivityHeatmapCard(
                      cells: heatmapCells,
                      streaks: streaks,
                    ),

                    const _EditorialHorizonDivider(),

                    // 4. Open-Canvas Weight Progression Curve
                    WeightProgressionCard(
                      checkIns: checkIns,
                      currentWeightKg: profile.currentWeightKg,
                      targetWeightKg: profile.targetWeightKg,
                      onLogWeight: () => showWeeklyCheckInSheet(context),
                    ),

                    const _EditorialHorizonDivider(),

                    // 4b. Weekly Coach Brief (7-day recap)
                    WeeklyCoachBriefSection(brief: coachBrief),

                    if (prWall.isNotEmpty) ...[
                      const _EditorialHorizonDivider(),
                      PrWallSection(entries: prWall),
                    ],

                    const _EditorialHorizonDivider(),

                    // 5. Daily Targets (part of User Profile, open typographic strip)
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'DAILY TARGETS',
                            style: AnjaneyaTypography.microLabel,
                          ),
                        ),
                        InkWell(
                          onTap: onEditProfile,
                          borderRadius:
                              BorderRadius.circular(AnjaneyaRadius.pill),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Text(
                              'Edit',
                              style: AnjaneyaTypography.microLabel.copyWith(
                                color: AnjaneyaColors.accent,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Row(
                      children: [
                        Expanded(
                          child: _MacroTargetColumn(
                            value: AnjaneyaFormatters.wholeWithCommas(
                              targets.kcal,
                            ),
                            unit: 'kcal',
                            label: 'CALORIES',
                            highlight: true,
                          ),
                        ),
                        Expanded(
                          child: _MacroTargetColumn(
                            value: '${targets.proteinG.round()}',
                            unit: 'g',
                            label: 'PROTEIN',
                          ),
                        ),
                        Expanded(
                          child: _MacroTargetColumn(
                            value: '${targets.carbsG.round()}',
                            unit: 'g',
                            label: 'CARBS',
                          ),
                        ),
                        Expanded(
                          child: _MacroTargetColumn(
                            value: '${targets.fatG.round()}',
                            unit: 'g',
                            label: 'FAT',
                          ),
                        ),
                      ],
                    ),

                    const _EditorialHorizonDivider(),

                    // 6. Athlete Details — 2-Column Editorial Grid (zero divider lines)
                    const Text(
                      'ATHLETE DETAILS',
                      style: AnjaneyaTypography.microLabel,
                    ),
                    const SizedBox(height: AnjaneyaSpace.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _EditorialDetailCell(
                            label: 'EXPERIENCE',
                            primary: profile.experienceLevel.label,
                            secondary: profile.activityLevel.label,
                          ),
                        ),
                        const SizedBox(width: AnjaneyaSpace.lg),
                        Expanded(
                          child: _EditorialDetailCell(
                            label: 'REST DAYS',
                            primary: restDayLabels.isEmpty
                                ? 'None'
                                : restDayLabels.join(', '),
                            primaryColor: restDayLabels.isEmpty
                                ? null
                                : AnjaneyaColors.heatmapRestDay,
                            secondary: restDayLabels.isEmpty
                                ? 'All days tracked'
                                : 'Protected in streak',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _EditorialDetailCell(
                            label: 'BODY STATS',
                            primary:
                                '${profile.heightCm.round()} cm · ${profile.age} yrs',
                            secondary: bodyStatSecondary,
                          ),
                        ),
                        const SizedBox(width: AnjaneyaSpace.lg),
                        Expanded(
                          child: _EditorialDetailCell(
                            label: 'BMI',
                            primary: profile.bmi.toStringAsFixed(1),
                            secondary: profile.bmiCategory,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.lg),
                    _EditorialDetailCell(
                      label: 'NEXT WEEKLY CHECK-IN',
                      primary: daysUntilCheckIn == 0
                          ? 'Due today'
                          : 'In $daysUntilCheckIn ${daysUntilCheckIn == 1 ? 'day' : 'days'}',
                      primaryColor: daysUntilCheckIn == 0
                          ? AnjaneyaColors.accent
                          : null,
                      secondary: 'Every 7 days from ${profile.signupDate}',
                    ),

                    // 7. Recent Weight Check-Ins (dot timeline, zero horizontal lines)
                    if (checkIns.isNotEmpty) ...[
                      const SizedBox(height: 36),
                      const Text(
                        'RECENT CHECK-INS',
                        style: AnjaneyaTypography.microLabel,
                      ),
                      const SizedBox(height: AnjaneyaSpace.md),
                      ...checkIns.reversed.take(5).map((c) {
                        final bfText = c.bodyFatPct != null
                            ? ' · ${c.bodyFatPct!.toStringAsFixed(1)}% BF'
                            : '';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: AnjaneyaColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.loggedDate,
                                      style: AnjaneyaTypography.body.copyWith(
                                        fontFeatures:
                                            AnjaneyaTypography.tabular,
                                      ),
                                    ),
                                    if (c.note != null && c.note!.isNotEmpty)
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

class _EditorialHorizonDivider extends StatelessWidget {
  const _EditorialHorizonDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AnjaneyaColors.accent.withValues(alpha: 0.0),
                    AnjaneyaColors.accent.withValues(alpha: 0.28),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 4.5,
                height: 4.5,
                decoration: BoxDecoration(
                  color: AnjaneyaColors.accent.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              height: 1,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AnjaneyaColors.accent.withValues(alpha: 0.28),
                    AnjaneyaColors.accent.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactMetricLine extends StatelessWidget {
  const _CompactMetricLine({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AnjaneyaTypography.metricValue.copyWith(
                fontSize: 15,
                color: valueColor ?? AnjaneyaColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MacroTargetColumn extends StatelessWidget {
  const _MacroTargetColumn({
    required this.value,
    required this.unit,
    required this.label,
    this.highlight = false,
  });

  final String value;
  final String unit;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AnjaneyaTypography.metricLarge.copyWith(
                  fontSize: 18,
                  color: highlight
                      ? AnjaneyaColors.accent
                      : AnjaneyaColors.textPrimary,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                unit,
                style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9),
        ),
      ],
    );
  }
}

class _EditorialDetailCell extends StatelessWidget {
  const _EditorialDetailCell({
    required this.label,
    required this.primary,
    required this.secondary,
    this.primaryColor,
  });

  final String label;
  final String primary;
  final String secondary;
  final Color? primaryColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AnjaneyaTypography.microLabel.copyWith(fontSize: 9.5),
        ),
        const SizedBox(height: 5),
        Text(
          primary,
          style: AnjaneyaTypography.body.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: primaryColor ?? AnjaneyaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          secondary,
          style: AnjaneyaTypography.bodyMuted.copyWith(
            fontSize: 12.5,
            color: AnjaneyaColors.textMuted,
          ),
        ),
      ],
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
              'Save your gym stats, daily targets, and rest days to track your streak and weight progression.',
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
