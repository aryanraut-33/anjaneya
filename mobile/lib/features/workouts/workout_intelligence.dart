import 'dart:math' as math;

import '../../core/database/app_database.dart';
import '../../core/services/app_controller.dart';
import '../profile/user_profile.dart';
import 'muscle_sculpt_3d.dart';

/// Recovery tier for a muscle group across a 72-hour rolling window.
enum MuscleRecoveryStatus {
  /// Trained on the reference date (0–24h ago) — bright gold.
  fatigued,

  /// Trained 1 day ago (24–48h ago) — warm amber.
  recovering,

  /// Trained 2 days ago (48–72h ago) — soft bronze.
  almostReady,

  /// Untrained for 3+ days — matte slate (ready).
  ready,
}

class MuscleRecoveryInfo {
  const MuscleRecoveryInfo({
    required this.group,
    required this.status,
    required this.lastTrainedDaysAgo,
    required this.recentSets,
  });

  final MuscleGroup group;
  final MuscleRecoveryStatus status;
  final int? lastTrainedDaysAgo;
  final int recentSets;

  String get statusLabel => switch (status) {
        MuscleRecoveryStatus.fatigued => 'Trained today',
        MuscleRecoveryStatus.recovering => 'Recovering · 24h ago',
        MuscleRecoveryStatus.almostReady => 'Almost ready · 48h ago',
        MuscleRecoveryStatus.ready => 'Ready to train',
      };
}

class MuscleRecoverySnapshot {
  const MuscleRecoverySnapshot({
    required this.todayActivations,
    required this.recoveringActivations,
    required this.muscleInfo,
  });

  /// Bright gold highlights (muscles trained on the reference day).
  final Map<MuscleGroup, double> todayActivations;

  /// Warm amber highlights (muscles trained 1–2 days prior, still recovering).
  final Map<MuscleGroup, double> recoveringActivations;

  final Map<MuscleGroup, MuscleRecoveryInfo> muscleInfo;

  bool get hasAnyActivity =>
      todayActivations.isNotEmpty || recoveringActivations.isNotEmpty;
}

/// Computes a 72-hour rolling muscle recovery map from logged [WorkoutSet]s.
abstract final class MuscleRecoveryAnalyzer {
  static MuscleRecoverySnapshot compute({
    required List<WorkoutSet> allSets,
    required DateTime referenceDate,
  }) {
    final ref = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final day0Key = formatLoggedDate(ref);
    final day1Key = formatLoggedDate(ref.subtract(const Duration(days: 1)));
    final day2Key = formatLoggedDate(ref.subtract(const Duration(days: 2)));

    final day0Sets = <WorkoutSet>[];
    final day1Sets = <WorkoutSet>[];
    final day2Sets = <WorkoutSet>[];

    for (final s in allSets) {
      if (s.loggedDate == day0Key) {
        day0Sets.add(s);
      } else if (s.loggedDate == day1Key) {
        day1Sets.add(s);
      } else if (s.loggedDate == day2Key) {
        day2Sets.add(s);
      }
    }

    final todayAct = MuscleVolumeMapper.fromSets(day0Sets);
    final day1Act = MuscleVolumeMapper.fromSets(day1Sets);
    final day2Act = MuscleVolumeMapper.fromSets(day2Sets);

    final recoveringAct = <MuscleGroup, double>{};
    final info = <MuscleGroup, MuscleRecoveryInfo>{};

    for (final group in MuscleGroup.values) {
      if (group == MuscleGroup.neutral) continue;

      final inDay0 = (todayAct[group] ?? 0) > 0;
      final inDay1 = (day1Act[group] ?? 0) > 0;
      final inDay2 = (day2Act[group] ?? 0) > 0;

      final recentCount = _countSetsForGroup(day0Sets, group) +
          _countSetsForGroup(day1Sets, group) +
          _countSetsForGroup(day2Sets, group);

      if (inDay0) {
        info[group] = MuscleRecoveryInfo(
          group: group,
          status: MuscleRecoveryStatus.fatigued,
          lastTrainedDaysAgo: 0,
          recentSets: recentCount,
        );
      } else if (inDay1) {
        recoveringAct[group] = (day1Act[group]! * 0.85).clamp(0.45, 0.9);
        info[group] = MuscleRecoveryInfo(
          group: group,
          status: MuscleRecoveryStatus.recovering,
          lastTrainedDaysAgo: 1,
          recentSets: recentCount,
        );
      } else if (inDay2) {
        recoveringAct[group] = (day2Act[group]! * 0.45).clamp(0.25, 0.5);
        info[group] = MuscleRecoveryInfo(
          group: group,
          status: MuscleRecoveryStatus.almostReady,
          lastTrainedDaysAgo: 2,
          recentSets: recentCount,
        );
      } else {
        info[group] = MuscleRecoveryInfo(
          group: group,
          status: MuscleRecoveryStatus.ready,
          lastTrainedDaysAgo: null,
          recentSets: 0,
        );
      }
    }

    return MuscleRecoverySnapshot(
      todayActivations: todayAct,
      recoveringActivations: recoveringAct,
      muscleInfo: info,
    );
  }

  static int _countSetsForGroup(List<WorkoutSet> sets, MuscleGroup group) {
    var count = 0;
    for (final s in sets) {
      final mapped = MuscleVolumeMapper.fromSets([s]);
      if ((mapped[group] ?? 0) > 0) count += 1;
    }
    return count;
  }
}

/// Achievement emitted when a newly logged set beats the exercise's prior best.
class PrAchievement {
  const PrAchievement({
    required this.exerciseName,
    required this.newScore,
    required this.previousBest,
    required this.isBodyweight,
  });

  final String exerciseName;
  final double newScore;
  final double previousBest;
  final bool isBodyweight;

  double get delta => newScore - previousBest;

  String get shortBanner {
    if (isBodyweight) {
      return 'NEW PR · +${delta.round()} reps';
    }
    return 'NEW PR · +${delta.toStringAsFixed(1)} kg e1RM';
  }
}

/// Progressive overload whisper derived from the most recent prior session.
class GhostSetTarget {
  const GhostSetTarget({
    required this.lastWeightKg,
    required this.lastReps,
    required this.suggestedWeightKg,
    required this.suggestedReps,
    required this.isBodyweight,
  });

  final double lastWeightKg;
  final int lastReps;
  final double suggestedWeightKg;
  final int suggestedReps;
  final bool isBodyweight;

  String get whisperText {
    if (isBodyweight) {
      return 'Last: BW × $lastReps  →  Try BW × $suggestedReps';
    }
    final wLast = _fmtKg(lastWeightKg);
    final wNext = _fmtKg(suggestedWeightKg);
    return 'Last: $wLast kg × $lastReps  →  Try $wLast kg × $suggestedReps or $wNext kg × $lastReps';
  }

  static String _fmtKg(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}

class PrWallEntry {
  const PrWallEntry({
    required this.exerciseName,
    required this.bestWeightKg,
    required this.bestReps,
    required this.bestE1Rm,
    required this.bestDate,
    required this.isBodyweight,
    required this.historyPoints,
  });

  final String exerciseName;
  final double bestWeightKg;
  final int bestReps;
  final double bestE1Rm;
  final String bestDate;
  final bool isBodyweight;

  /// Chronological `(loggedDate, e1RmOrReps)` progression points.
  final List<({String date, double value})> historyPoints;
}

/// Pure-Dart strength analytics for PR detection, Ghost Sets, and PR Wall.
abstract final class StrengthAnalytics {
  static String normalizeExerciseKey(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Epley estimated 1RM for weighted sets, or raw reps for bodyweight sets.
  static double scoreSet(WorkoutSet set) {
    if (set.weightKg <= 0) return set.reps.toDouble();
    if (set.reps <= 1) return set.weightKg;
    return set.weightKg * (1.0 + set.reps / 30.0);
  }

  /// Returns the set IDs that established a new all-time PR chronologically.
  ///
  /// Requires at least 1 prior session/set before awarding a PR badge so the
  /// very first set ever logged for an exercise isn't trivially flagged.
  static Set<int> findPrSetIds(List<WorkoutSet> allSets) {
    final sorted = [...allSets]..sort((a, b) {
        final dateCmp = a.loggedDate.compareTo(b.loggedDate);
        if (dateCmp != 0) return dateCmp;
        return a.id.compareTo(b.id);
      });

    final bestByExercise = <String, double>{};
    final prIds = <int>{};

    for (final set in sorted) {
      final key = normalizeExerciseKey(set.exerciseName);
      if (key.isEmpty) continue;
      final score = scoreSet(set);
      final prev = bestByExercise[key];
      if (prev == null) {
        bestByExercise[key] = score;
      } else if (score > prev + 0.05) {
        bestByExercise[key] = score;
        prIds.add(set.id);
      }
    }
    return prIds;
  }

  /// Checks whether [candidate] breaks the all-time PR compared to all prior
  /// sets in [allSets] (excluding [candidate.id]).
  static PrAchievement? checkNewPr({
    required WorkoutSet candidate,
    required List<WorkoutSet> allSets,
  }) {
    final key = normalizeExerciseKey(candidate.exerciseName);
    if (key.isEmpty) return null;

    double? priorBest;
    for (final s in allSets) {
      if (s.id == candidate.id) continue;
      if (normalizeExerciseKey(s.exerciseName) != key) continue;
      final score = scoreSet(s);
      if (priorBest == null || score > priorBest) {
        priorBest = score;
      }
    }

    if (priorBest == null) return null;
    final candidateScore = scoreSet(candidate);
    if (candidateScore <= priorBest + 0.05) return null;

    return PrAchievement(
      exerciseName: candidate.exerciseName,
      newScore: candidateScore,
      previousBest: priorBest,
      isBodyweight: candidate.weightKg <= 0,
    );
  }

  /// Computes a quiet progressive overload target from the most recent prior
  /// workout day for [exerciseName].
  static GhostSetTarget? ghostTargetFor({
    required String exerciseName,
    required String currentDateKey,
    required List<WorkoutSet> allSets,
  }) {
    final key = normalizeExerciseKey(exerciseName);
    if (key.isEmpty) return null;

    final priorSets = allSets
        .where(
          (s) =>
              normalizeExerciseKey(s.exerciseName) == key &&
              s.loggedDate.compareTo(currentDateKey) < 0,
        )
        .toList(growable: false);
    if (priorSets.isEmpty) return null;

    var latestDate = priorSets.first.loggedDate;
    for (final s in priorSets) {
      if (s.loggedDate.compareTo(latestDate) > 0) {
        latestDate = s.loggedDate;
      }
    }

    final lastSessionSets =
        priorSets.where((s) => s.loggedDate == latestDate).toList();
    lastSessionSets.sort((a, b) => scoreSet(b).compareTo(scoreSet(a)));
    final top = lastSessionSets.first;

    if (top.weightKg <= 0) {
      return GhostSetTarget(
        lastWeightKg: 0,
        lastReps: top.reps,
        suggestedWeightKg: 0,
        suggestedReps: top.reps + 2,
        isBodyweight: true,
      );
    }

    final increment = top.weightKg >= 40 ? 2.5 : 1.25;
    return GhostSetTarget(
      lastWeightKg: top.weightKg,
      lastReps: top.reps,
      suggestedWeightKg: top.weightKg + increment,
      suggestedReps: top.reps + 1,
      isBodyweight: false,
    );
  }

  /// Builds the PR Wall ranked by best estimated 1RM / activity.
  static List<PrWallEntry> computePrWall(
    List<WorkoutSet> allSets, {
    int limit = 6,
  }) {
    final grouped = <String, List<WorkoutSet>>{};
    for (final s in allSets) {
      final key = normalizeExerciseKey(s.exerciseName);
      if (key.isEmpty) continue;
      grouped.putIfAbsent(key, () => []).add(s);
    }

    final entries = <PrWallEntry>[];
    for (final list in grouped.values) {
      list.sort((a, b) => a.loggedDate.compareTo(b.loggedDate));

      final bestByDay = <String, double>{};
      WorkoutSet bestSet = list.first;
      double bestScore = scoreSet(bestSet);

      for (final s in list) {
        final sc = scoreSet(s);
        if (sc > bestScore) {
          bestScore = sc;
          bestSet = s;
        }
        final dayPrev = bestByDay[s.loggedDate];
        if (dayPrev == null || sc > dayPrev) {
          bestByDay[s.loggedDate] = sc;
        }
      }

      final sortedDates = bestByDay.keys.toList()..sort();
      final points = sortedDates
          .map((d) => (date: d, value: bestByDay[d]!))
          .toList(growable: false);

      entries.add(
        PrWallEntry(
          exerciseName: bestSet.exerciseName,
          bestWeightKg: bestSet.weightKg,
          bestReps: bestSet.reps,
          bestE1Rm: bestScore,
          bestDate: bestSet.loggedDate,
          isBodyweight: bestSet.weightKg <= 0,
          historyPoints: points,
        ),
      );
    }

    entries.sort((a, b) {
      final lenCmp = b.historyPoints.length.compareTo(a.historyPoints.length);
      if (lenCmp != 0) return lenCmp;
      return b.bestE1Rm.compareTo(a.bestE1Rm);
    });

    return entries.take(limit).toList(growable: false);
  }
}

/// Deterministic 7-day End-of-Week Coach Brief comparing this week vs last week.
class WeeklyCoachBrief {
  const WeeklyCoachBrief({
    required this.workoutDays,
    required this.plannedWorkoutDays,
    required this.totalVolumeKg,
    required this.volumeDeltaPct,
    required this.avgProteinG,
    required this.avgKcal,
    required this.weightDeltaKg,
    required this.prsHit,
    required this.insight,
  });

  final int workoutDays;
  final int plannedWorkoutDays;
  final double totalVolumeKg;
  final double? volumeDeltaPct;
  final double avgProteinG;
  final double avgKcal;
  final double? weightDeltaKg;
  final int prsHit;
  final String insight;

  static WeeklyCoachBrief compute({
    required DateTime now,
    required List<WorkoutSet> allWorkouts,
    required List<DietEntry> allDiets,
    required List<BodyCheckIn> checkIns,
    required UserProfile? profile,
    required NutritionTargets targets,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final thisWeekStart = today.subtract(const Duration(days: 6));
    final prevWeekStart = today.subtract(const Duration(days: 13));
    final prevWeekEnd = today.subtract(const Duration(days: 7));

    final thisStartKey = formatLoggedDate(thisWeekStart);
    final todayKey = formatLoggedDate(today);
    final prevStartKey = formatLoggedDate(prevWeekStart);
    final prevEndKey = formatLoggedDate(prevWeekEnd);

    final thisWorkouts = allWorkouts.where(
      (w) =>
          w.loggedDate.compareTo(thisStartKey) >= 0 &&
          w.loggedDate.compareTo(todayKey) <= 0,
    );
    final prevWorkouts = allWorkouts.where(
      (w) =>
          w.loggedDate.compareTo(prevStartKey) >= 0 &&
          w.loggedDate.compareTo(prevEndKey) <= 0,
    );

    final workoutDates = <String>{};
    var thisVolume = 0.0;
    for (final w in thisWorkouts) {
      workoutDates.add(w.loggedDate);
      thisVolume += w.weightKg * w.reps;
    }

    var prevVolume = 0.0;
    for (final w in prevWorkouts) {
      prevVolume += w.weightKg * w.reps;
    }

    final double? volDeltaPct = prevVolume > 0
        ? ((thisVolume - prevVolume) / prevVolume) * 100.0
        : null;

    // PRs hit in the last 7 days
    final allPrIds = StrengthAnalytics.findPrSetIds(allWorkouts);
    final prsThisWeek =
        thisWorkouts.where((w) => allPrIds.contains(w.id)).length;

    // Diet averages across logged days in the last 7 days
    final thisDiets = allDiets.where(
      (d) =>
          d.loggedDate.compareTo(thisStartKey) >= 0 &&
          d.loggedDate.compareTo(todayKey) <= 0,
    );
    final proteinByDay = <String, double>{};
    final kcalByDay = <String, double>{};
    for (final d in thisDiets) {
      proteinByDay[d.loggedDate] = (proteinByDay[d.loggedDate] ?? 0) + d.proteinG;
      kcalByDay[d.loggedDate] = (kcalByDay[d.loggedDate] ?? 0) + d.kcal;
    }
    final dietDayCount = math.max(1, proteinByDay.length);
    final avgProtein = proteinByDay.isEmpty
        ? 0.0
        : proteinByDay.values.fold<double>(0, (a, b) => a + b) / dietDayCount;
    final avgKcal = kcalByDay.isEmpty
        ? 0.0
        : kcalByDay.values.fold<double>(0, (a, b) => a + b) / dietDayCount;

    // Weight delta across recent check-ins
    double? weightDelta;
    if (checkIns.length >= 2) {
      final sorted = [...checkIns]
        ..sort((a, b) => a.loggedDate.compareTo(b.loggedDate));
      weightDelta = sorted.last.weightKg - sorted[sorted.length - 2].weightKg;
    }

    final restCount = profile?.restDays.length ?? 1;
    final plannedDays = (7 - restCount).clamp(1, 7);

    final insight = _buildInsight(
      workoutDays: workoutDates.length,
      plannedDays: plannedDays,
      volDeltaPct: volDeltaPct,
      avgProtein: avgProtein,
      targetProtein: targets.proteinG,
      prsHit: prsThisWeek,
      hasDietLogs: proteinByDay.isNotEmpty,
    );

    return WeeklyCoachBrief(
      workoutDays: workoutDates.length,
      plannedWorkoutDays: plannedDays,
      totalVolumeKg: thisVolume,
      volumeDeltaPct: volDeltaPct,
      avgProteinG: avgProtein,
      avgKcal: avgKcal,
      weightDeltaKg: weightDelta,
      prsHit: prsThisWeek,
      insight: insight,
    );
  }

  static String _buildInsight({
    required int workoutDays,
    required int plannedDays,
    required double? volDeltaPct,
    required double avgProtein,
    required double targetProtein,
    required int prsHit,
    required bool hasDietLogs,
  }) {
    if (workoutDays == 0 && !hasDietLogs) {
      return 'Log your first workout or meal this week to unlock your personalized Coach Brief.';
    }
    if (prsHit > 0 && (volDeltaPct == null || volDeltaPct >= 0)) {
      return 'Strong week — you hit $prsHit ${prsHit == 1 ? 'new PR' : 'new PRs'} with solid training momentum. Keep prioritizing recovery.';
    }
    if (hasDietLogs && targetProtein > 0 && avgProtein < targetProtein * 0.85) {
      final gap = (targetProtein - avgProtein).round();
      return 'Protein averaged ~${gap}g below your daily target — adding one high-protein staple will close the gap.';
    }
    if (volDeltaPct != null && volDeltaPct >= 5) {
      return 'Training volume climbed +${volDeltaPct.round()}% vs last week. Stay consistent and protect your rest days.';
    }
    if (volDeltaPct != null && volDeltaPct <= -12) {
      return 'Volume dipped ${volDeltaPct.round()}% vs last week — great if deloading, otherwise aim to match last week’s top sets.';
    }
    if (workoutDays >= plannedDays) {
      return 'You hit all $plannedDays planned training days this week. Consistency like this compounds fast.';
    }
    return 'Steady rhythm across $workoutDays/$plannedDays training days. Aim for one small rep or weight bump on your next session.';
  }
}
