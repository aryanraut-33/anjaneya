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

const Color _ironSurface = Color(0xFF0E1014);
const Color _ironBorder = Color(0xFF252730);
const Color _ironDivider = Color(0xFF1E2028);

/// Rugged obsidian-and-iron Profile screen showing only core metrics by default
/// (3-column 75%-centered Streak strip, Activity Heatmap, and Daily Targets)
/// with secondary sections tucked into crisp collapsible drawers.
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
      body: SafeArea(
        child: Column(
          children: [
            // Sticky rugged header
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
            const Divider(height: 1, thickness: 1, color: _ironDivider),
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

  String _formatCompactVolume(double kg) {
    if (kg >= 10000) {
      return '${(kg / 1000).toStringAsFixed(1)}t';
    }
    return '${AnjaneyaFormatters.wholeWithCommas(kg)} kg';
  }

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
                    // 1. Rugged Athlete Identity Strip
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _ironSurface,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AnjaneyaColors.accent.withValues(alpha: 0.65),
                              width: 1.4,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            profile.initials,
                            style: AnjaneyaTypography.heroTitle.copyWith(
                              color: AnjaneyaColors.accent,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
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
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${profile.goal.label.toUpperCase()}  //  ${profile.trainingSplit.label.toUpperCase()}',
                                style: AnjaneyaTypography.microLabel.copyWith(
                                  fontSize: 10,
                                  letterSpacing: 0.9,
                                  color: AnjaneyaColors.textMuted,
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

                    // 2. Centered 75%-Width 3-Column Rugged Streak Strip
                    const SizedBox(height: AnjaneyaSpace.xl),
                    Center(
                      child: FractionallySizedBox(
                        widthFactor: 0.75,
                        child: Container(
                          key: const Key('profile_streak_strip'),
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _ironSurface,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: _ironBorder, width: 1.1),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                Expanded(
                                  child: _RuggedStreakCell(
                                    label: 'STREAK',
                                    value: '${streaks.currentStreak}d',
                                    valueColor: AnjaneyaColors.heatmapGreen4,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  color: _ironBorder,
                                ),
                                Expanded(
                                  child: _RuggedStreakCell(
                                    label: 'BEST',
                                    value: '${streaks.longestStreak}d',
                                    valueColor: AnjaneyaColors.accent,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  margin: const EdgeInsets.symmetric(vertical: 4),
                                  color: _ironBorder,
                                ),
                                Expanded(
                                  child: _RuggedStreakCell(
                                    label: 'VOLUME',
                                    value: _formatCompactVolume(lifetimeVolumeKg),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const _RuggedDivider(),

                    // 3. Activity Heatmap (always visible)
                    ActivityHeatmapCard(
                      cells: heatmapCells,
                      streaks: streaks,
                    ),

                    const _RuggedDivider(),

                    // 4. Daily Targets (always visible, rugged iron strip)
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
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: _ironBorder),
                            ),
                            child: Text(
                              'EDIT',
                              style: AnjaneyaTypography.microLabel.copyWith(
                                fontSize: 9.5,
                                color: AnjaneyaColors.accent,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AnjaneyaSpace.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _ironSurface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: _ironBorder, width: 1.1),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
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
                            Container(width: 1, color: _ironDivider),
                            Expanded(
                              child: _MacroTargetColumn(
                                value: '${targets.proteinG.round()}',
                                unit: 'g',
                                label: 'PROTEIN',
                              ),
                            ),
                            Container(width: 1, color: _ironDivider),
                            Expanded(
                              child: _MacroTargetColumn(
                                value: '${targets.carbsG.round()}',
                                unit: 'g',
                                label: 'CARBS',
                              ),
                            ),
                            Container(width: 1, color: _ironDivider),
                            Expanded(
                              child: _MacroTargetColumn(
                                value: '${targets.fatG.round()}',
                                unit: 'g',
                                label: 'FAT',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const _RuggedDivider(),

                    // 5. Collapsible Drawers (collapsed by default)
                    _RuggedDrawer(
                      key: const Key('drawer_weight'),
                      title: 'WEIGHT PROGRESSION',
                      preview:
                          '${profile.currentWeightKg.toStringAsFixed(1)} → ${profile.targetWeightKg.toStringAsFixed(1)} kg',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WeightProgressionCard(
                            checkIns: checkIns,
                            currentWeightKg: profile.currentWeightKg,
                            targetWeightKg: profile.targetWeightKg,
                            onLogWeight: () => showWeeklyCheckInSheet(context),
                          ),
                          if (checkIns.isNotEmpty) ...[
                            const SizedBox(height: AnjaneyaSpace.lg),
                            const Text(
                              'RECENT CHECK-INS',
                              style: AnjaneyaTypography.microLabel,
                            ),
                            const SizedBox(height: AnjaneyaSpace.sm),
                            ...checkIns.reversed.take(5).map((c) {
                              final bfText = c.bodyFatPct != null
                                  ? ' · ${c.bodyFatPct!.toStringAsFixed(1)}% BF'
                                  : '';
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: AnjaneyaColors.accent,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        c.loggedDate,
                                        style: AnjaneyaTypography.body.copyWith(
                                          fontSize: 13,
                                          fontFeatures:
                                              AnjaneyaTypography.tabular,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${c.weightKg.toStringAsFixed(1)} kg$bfText',
                                      style: AnjaneyaTypography.metricValue
                                          .copyWith(fontSize: 13),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: AnjaneyaSpace.sm),

                    _RuggedDrawer(
                      key: const Key('drawer_brief'),
                      title: 'WEEKLY BRIEF',
                      preview:
                          '${coachBrief.workoutDays}/${coachBrief.plannedWorkoutDays} DAYS',
                      child: WeeklyCoachBriefSection(brief: coachBrief),
                    ),

                    if (prWall.isNotEmpty) ...[
                      const SizedBox(height: AnjaneyaSpace.sm),
                      _RuggedDrawer(
                        key: const Key('drawer_pr_wall'),
                        title: 'PR WALL',
                        preview:
                            '${prWall.length} ${prWall.length == 1 ? 'LIFT' : 'LIFTS'}',
                        child: PrWallSection(entries: prWall),
                      ),
                    ],

                    const SizedBox(height: AnjaneyaSpace.sm),

                    _RuggedDrawer(
                      key: const Key('drawer_athlete'),
                      title: 'ATHLETE DETAILS',
                      preview: profile.experienceLevel.label.toUpperCase(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _RuggedDetailCell(
                                  label: 'EXPERIENCE',
                                  primary: profile.experienceLevel.label,
                                  secondary: profile.activityLevel.label,
                                ),
                              ),
                              const SizedBox(width: AnjaneyaSpace.lg),
                              Expanded(
                                child: _RuggedDetailCell(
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
                          const SizedBox(height: AnjaneyaSpace.md),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _RuggedDetailCell(
                                  label: 'BODY STATS',
                                  primary:
                                      '${profile.heightCm.round()} cm · ${profile.age} yrs',
                                  secondary: bodyStatSecondary,
                                ),
                              ),
                              const SizedBox(width: AnjaneyaSpace.lg),
                              Expanded(
                                child: _RuggedDetailCell(
                                  label: 'BMI',
                                  primary: profile.bmi.toStringAsFixed(1),
                                  secondary: profile.bmiCategory,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AnjaneyaSpace.md),
                          _RuggedDetailCell(
                            label: 'NEXT WEEKLY CHECK-IN',
                            primary: daysUntilCheckIn == 0
                                ? 'Due today'
                                : 'In $daysUntilCheckIn ${daysUntilCheckIn == 1 ? 'day' : 'days'}',
                            primaryColor: daysUntilCheckIn == 0
                                ? AnjaneyaColors.accent
                                : null,
                            secondary: 'Every 7 days from ${profile.signupDate}',
                          ),
                        ],
                      ),
                    ),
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

class _RuggedDivider extends StatelessWidget {
  const _RuggedDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Divider(
        height: 1,
        thickness: 1,
        color: _ironDivider,
      ),
    );
  }
}

class _RuggedStreakCell extends StatelessWidget {
  const _RuggedStreakCell({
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
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: AnjaneyaTypography.metricLarge.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: valueColor ?? AnjaneyaColors.textPrimary,
                fontFeatures: AnjaneyaTypography.tabular,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            style: AnjaneyaTypography.microLabel.copyWith(
              fontSize: 8.5,
              letterSpacing: 1.0,
              color: AnjaneyaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuggedDrawer extends StatefulWidget {
  const _RuggedDrawer({
    super.key,
    required this.title,
    required this.preview,
    required this.child,
  });

  final String title;
  final String preview;
  final Widget child;

  @override
  State<_RuggedDrawer> createState() => _RuggedDrawerState();
}

class _RuggedDrawerState extends State<_RuggedDrawer> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _ironSurface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: _expanded
              ? AnjaneyaColors.accent.withValues(alpha: 0.45)
              : _ironBorder,
          width: 1.1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AnjaneyaSpace.md,
                vertical: 13,
              ),
              child: Row(
                children: [
                  Container(
                    width: 3,
                    height: 14,
                    margin: const EdgeInsets.only(right: 10),
                    decoration: BoxDecoration(
                      color: _expanded
                          ? AnjaneyaColors.accent
                          : AnjaneyaColors.textSubtle,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AnjaneyaTypography.microLabel.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 1.0,
                        color: _expanded
                            ? AnjaneyaColors.textPrimary
                            : AnjaneyaColors.textSecondary,
                      ),
                    ),
                  ),
                  if (!_expanded) ...[
                    Text(
                      widget.preview,
                      style: AnjaneyaTypography.bodyMuted.copyWith(
                        fontSize: 11.5,
                        color: AnjaneyaColors.textMuted,
                        fontFeatures: AnjaneyaTypography.tabular,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: _expanded
                          ? AnjaneyaColors.accent
                          : AnjaneyaColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: _ironDivider,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AnjaneyaSpace.md),
                        child: widget.child,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: AnjaneyaTypography.metricLarge.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: highlight
                        ? AnjaneyaColors.accent
                        : AnjaneyaColors.textPrimary,
                    fontFeatures: AnjaneyaTypography.tabular,
                  ),
                ),
                const SizedBox(width: 2),
                Text(
                  unit,
                  style: AnjaneyaTypography.bodyMuted.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: AnjaneyaTypography.microLabel.copyWith(
              fontSize: 8.5,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _RuggedDetailCell extends StatelessWidget {
  const _RuggedDetailCell({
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
        const SizedBox(height: 4),
        Text(
          primary,
          style: AnjaneyaTypography.body.copyWith(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: primaryColor ?? AnjaneyaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          secondary,
          style: AnjaneyaTypography.bodyMuted.copyWith(
            fontSize: 12,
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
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
