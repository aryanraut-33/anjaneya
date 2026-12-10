import 'dart:convert';
import 'dart:math' as math;

import '../../core/database/app_database.dart';

/// Gym-focused fitness goal options for user profile setup.
enum FitnessGoal {
  muscleGain('Muscle Gain'),
  fatLoss('Fat Loss'),
  recomposition('Recomposition'),
  strength('Strength'),
  maintenance('Maintenance');

  const FitnessGoal(this.label);
  final String label;

  static FitnessGoal fromKey(String? raw) {
    return FitnessGoal.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => FitnessGoal.muscleGain,
    );
  }
}

/// Training experience tier.
enum ExperienceLevel {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  const ExperienceLevel(this.label);
  final String label;

  static ExperienceLevel fromKey(String? raw) {
    return ExperienceLevel.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ExperienceLevel.intermediate,
    );
  }
}

/// Weekly activity level for baseline calorie estimation.
enum ActivityLevel {
  sedentary('Sedentary', 1.2),
  light('Light (1–2x/wk)', 1.375),
  moderate('Moderate (3–4x/wk)', 1.55),
  active('Active (5–6x/wk)', 1.725),
  athlete('Athlete (Daily)', 1.9);

  const ActivityLevel(this.label, this.multiplier);
  final String label;
  final double multiplier;

  static ActivityLevel fromKey(String? raw) {
    return ActivityLevel.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

/// Common gym training splits.
enum TrainingSplit {
  ppl('Push / Pull / Legs'),
  upperLower('Upper / Lower'),
  fullBody('Full Body'),
  broSplit('Body Part Split'),
  custom('Custom');

  const TrainingSplit(this.label);
  final String label;

  static TrainingSplit fromKey(String? raw) {
    return TrainingSplit.values.firstWhere(
      (e) => e.name == raw,
      orElse: () => TrainingSplit.ppl,
    );
  }
}

/// Persisted user fitness profile stored in local SQLite [AppPreferences].
class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    this.bodyFatPct,
    required this.goal,
    required this.activityLevel,
    required this.experienceLevel,
    required this.trainingSplit,
    required this.restDays,
    required this.signupDate,
    required this.lastCheckInDate,
  });

  final String name;
  final int age;

  /// `'Male'`, `'Female'`, or `'Other'`.
  final String gender;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final double? bodyFatPct;
  final FitnessGoal goal;
  final ActivityLevel activityLevel;
  final ExperienceLevel experienceLevel;
  final TrainingSplit trainingSplit;

  /// Designated rest weekdays using ISO-8601 values (`1 = Mon .. 7 = Sun`).
  final Set<int> restDays;

  /// `YYYY-MM-DD` date when the user first completed profile setup.
  final String signupDate;

  /// `YYYY-MM-DD` date of the most recent weekly volatile-metric check-in.
  final String lastCheckInDate;

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'A';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  double get bmi {
    if (heightCm <= 0) return 0;
    final meters = heightCm / 100.0;
    return currentWeightKg / (meters * meters);
  }

  String get bmiCategory {
    final value = bmi;
    if (value <= 0) return '—';
    if (value < 18.5) return 'Underweight';
    if (value < 25.0) return 'Healthy';
    if (value < 30.0) return 'Overweight';
    return 'High BMI';
  }

  /// Mifflin-St Jeor TDEE estimate adjusted for [goal].
  int get suggestedDailyKcal {
    if (currentWeightKg <= 0 || heightCm <= 0 || age <= 0) return 2200;
    final genderOffset = switch (gender.toLowerCase()) {
      'female' => -161.0,
      'male' => 5.0,
      _ => -78.0,
    };
    final bmr =
        (10.0 * currentWeightKg) + (6.25 * heightCm) - (5.0 * age) + genderOffset;
    final tdee = bmr * activityLevel.multiplier;
    final adjusted = switch (goal) {
      FitnessGoal.muscleGain => tdee + 250,
      FitnessGoal.fatLoss => tdee - 400,
      FitnessGoal.recomposition => tdee - 150,
      FitnessGoal.strength => tdee + 150,
      FitnessGoal.maintenance => tdee,
    };
    return (adjusted / 50).round() * 50;
  }

  /// Evidence-based protein target (~1.8–2.2 g/kg depending on goal).
  int get suggestedDailyProteinG {
    if (currentWeightKg <= 0) return 150;
    final factor = switch (goal) {
      FitnessGoal.fatLoss => 2.1,
      FitnessGoal.recomposition => 2.0,
      FitnessGoal.muscleGain => 1.9,
      FitnessGoal.strength => 1.9,
      FitnessGoal.maintenance => 1.7,
    };
    return ((currentWeightKg * factor) / 5).round() * 5;
  }

  /// Returns true when at least 7 days have elapsed since [lastCheckInDate]
  /// (anchored to weekly cycles from [signupDate]).
  bool isWeeklyCheckInDue(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final last = _parseDateKey(lastCheckInDate) ?? _parseDateKey(signupDate);
    if (last == null) return false;
    return today.difference(last).inDays >= 7;
  }

  /// Days remaining until the next weekly check-in reminder (`0` if due now).
  int daysUntilNextCheckIn(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final last = _parseDateKey(lastCheckInDate) ?? _parseDateKey(signupDate);
    if (last == null) return 7;
    final elapsed = today.difference(last).inDays;
    return math.max(0, 7 - elapsed);
  }

  UserProfile copyWith({
    String? name,
    int? age,
    String? gender,
    double? heightCm,
    double? currentWeightKg,
    double? targetWeightKg,
    double? bodyFatPct,
    bool clearBodyFat = false,
    FitnessGoal? goal,
    ActivityLevel? activityLevel,
    ExperienceLevel? experienceLevel,
    TrainingSplit? trainingSplit,
    Set<int>? restDays,
    String? signupDate,
    String? lastCheckInDate,
  }) {
    return UserProfile(
      name: name ?? this.name,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      heightCm: heightCm ?? this.heightCm,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      bodyFatPct: clearBodyFat ? null : (bodyFatPct ?? this.bodyFatPct),
      goal: goal ?? this.goal,
      activityLevel: activityLevel ?? this.activityLevel,
      experienceLevel: experienceLevel ?? this.experienceLevel,
      trainingSplit: trainingSplit ?? this.trainingSplit,
      restDays: restDays ?? this.restDays,
      signupDate: signupDate ?? this.signupDate,
      lastCheckInDate: lastCheckInDate ?? this.lastCheckInDate,
    );
  }

  Map<String, Object?> toJson() => {
        'name': name,
        'age': age,
        'gender': gender,
        'heightCm': heightCm,
        'currentWeightKg': currentWeightKg,
        'targetWeightKg': targetWeightKg,
        'bodyFatPct': bodyFatPct,
        'goal': goal.name,
        'activityLevel': activityLevel.name,
        'experienceLevel': experienceLevel.name,
        'trainingSplit': trainingSplit.name,
        'restDays': restDays.toList()..sort(),
        'signupDate': signupDate,
        'lastCheckInDate': lastCheckInDate,
      };

  String toJsonString() => jsonEncode(toJson());

  static UserProfile? tryFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final restRaw = (map['restDays'] as List<dynamic>? ?? const [])
          .whereType<num>()
          .map((e) => e.toInt())
          .where((d) => d >= 1 && d <= 7)
          .toSet();
      final todayKey = formatLoggedDate(DateTime.now());
      return UserProfile(
        name: (map['name'] as String? ?? 'Athlete').trim(),
        age: (map['age'] as num?)?.toInt() ?? 24,
        gender: (map['gender'] as String? ?? 'Male').trim(),
        heightCm: (map['heightCm'] as num?)?.toDouble() ?? 175.0,
        currentWeightKg: (map['currentWeightKg'] as num?)?.toDouble() ?? 72.0,
        targetWeightKg: (map['targetWeightKg'] as num?)?.toDouble() ?? 75.0,
        bodyFatPct: (map['bodyFatPct'] as num?)?.toDouble(),
        goal: FitnessGoal.fromKey(map['goal'] as String?),
        activityLevel: ActivityLevel.fromKey(map['activityLevel'] as String?),
        experienceLevel:
            ExperienceLevel.fromKey(map['experienceLevel'] as String?),
        trainingSplit: TrainingSplit.fromKey(map['trainingSplit'] as String?),
        restDays: restRaw,
        signupDate: (map['signupDate'] as String?) ?? todayKey,
        lastCheckInDate: (map['lastCheckInDate'] as String?) ??
            (map['signupDate'] as String?) ??
            todayKey,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Visual state for a single cell in the GitHub-style activity heatmap.
enum HeatmapDayKind {
  future,
  empty,
  restDay,
  level1,
  level2,
  level3,
  level4,
}

class HeatmapDayCell {
  const HeatmapDayCell({
    required this.date,
    required this.dateKey,
    required this.workoutSets,
    required this.dietEntries,
    required this.isRestDay,
    required this.kind,
  });

  final DateTime date;
  final String dateKey;
  final int workoutSets;
  final int dietEntries;
  final bool isRestDay;
  final HeatmapDayKind kind;

  bool get hasActivity => workoutSets > 0 || dietEntries > 0;
}

class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalActiveDays,
    required this.restDaysUsed,
  });

  static const StreakSummary zero = StreakSummary(
    currentStreak: 0,
    longestStreak: 0,
    totalActiveDays: 0,
    restDaysUsed: 0,
  );

  final int currentStreak;
  final int longestStreak;
  final int totalActiveDays;
  final int restDaysUsed;
}

/// Pure-Dart analytics engine for the combined workout + diet GitHub heatmap
/// and rest-day-aware streak counting.
abstract final class ActivityAnalytics {
  /// Computes daily combined workout + diet cells spanning [weeks] full weeks
  /// (Monday-aligned) ending on the week containing [today].
  static List<HeatmapDayCell> buildHeatmap({
    required DateTime today,
    required Map<String, int> workoutSetsByDate,
    required Map<String, int> dietEntriesByDate,
    required Set<int> restDays,
    int weeks = 16,
  }) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    // Find Sunday of the current week so every column has 7 rows (Mon..Sun).
    final daysUntilSunday = DateTime.sunday - normalizedToday.weekday;
    final gridEnd = normalizedToday.add(Duration(days: daysUntilSunday));
    final totalDays = weeks * 7;
    final gridStart = gridEnd.subtract(Duration(days: totalDays - 1));

    final cells = <HeatmapDayCell>[];
    for (var i = 0; i < totalDays; i++) {
      final day = gridStart.add(Duration(days: i));
      final key = formatLoggedDate(day);
      final isFuture = day.isAfter(normalizedToday);
      final sets = workoutSetsByDate[key] ?? 0;
      final meals = dietEntriesByDate[key] ?? 0;
      final isRest = restDays.contains(day.weekday);

      final kind = _classifyCell(
        isFuture: isFuture,
        workoutSets: sets,
        dietEntries: meals,
        isRestDay: isRest,
      );

      cells.add(
        HeatmapDayCell(
          date: day,
          dateKey: key,
          workoutSets: sets,
          dietEntries: meals,
          isRestDay: isRest,
          kind: kind,
        ),
      );
    }
    return cells;
  }

  static HeatmapDayKind _classifyCell({
    required bool isFuture,
    required int workoutSets,
    required int dietEntries,
    required bool isRestDay,
  }) {
    if (isFuture) return HeatmapDayKind.future;

    final hasWorkout = workoutSets > 0;
    final hasDiet = dietEntries > 0;

    if (!hasWorkout && !hasDiet) {
      return isRestDay ? HeatmapDayKind.restDay : HeatmapDayKind.empty;
    }

    // Combined intensity score (1..4) for GitHub-style green shading.
    final score = (hasWorkout ? (workoutSets >= 6 ? 2 : 1) : 0) +
        (hasDiet ? (dietEntries >= 3 ? 2 : 1) : 0);

    return switch (score) {
      >= 4 => HeatmapDayKind.level4,
      3 => HeatmapDayKind.level3,
      2 => HeatmapDayKind.level2,
      _ => HeatmapDayKind.level1,
    };
  }

  /// Computes rest-day-aware streaks.
  ///
  /// Rules:
  /// - A day is **active** if it has at least 1 workout set OR 1 diet entry.
  /// - A designated **rest day** (weekday in [restDays]) with 0 logs is
  ///   **skipped**: it neither breaks nor increments the streak.
  /// - If the user logs on a designated rest day, that day still counts +1.
  /// - If [today] has no logs yet and is not a rest day, [currentStreak]
  ///   checks starting from yesterday so an ongoing streak stays alive until
  ///   the day ends.
  static StreakSummary computeStreaks({
    required DateTime today,
    required Set<String> activeDateKeys,
    required Set<int> restDays,
  }) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final validDates = <DateTime>[];
    for (final key in activeDateKeys) {
      final parsed = _parseDateKey(key);
      if (parsed != null && !parsed.isAfter(normalizedToday)) {
        validDates.add(parsed);
      }
    }

    if (validDates.isEmpty) return StreakSummary.zero;
    validDates.sort();

    final normalizedKeys = validDates.map(formatLoggedDate).toSet();

    // 1) Longest streak scanning forward from earliest active date to today.
    var longest = 0;
    var running = 0;
    var restSkipped = 0;
    var cursor = validDates.first;
    while (!cursor.isAfter(normalizedToday)) {
      final key = formatLoggedDate(cursor);
      final isActive = normalizedKeys.contains(key);
      final isRest = restDays.contains(cursor.weekday);

      if (isActive) {
        running += 1;
        if (running > longest) longest = running;
      } else if (isRest) {
        if (running > 0) restSkipped += 1;
        // Rest day preserves streak without incrementing.
      } else {
        running = 0;
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    // 2) Current streak walking backwards from today (or yesterday if today
    //    has not been logged yet).
    final todayKey = formatLoggedDate(normalizedToday);
    var walk = normalizedToday;
    if (!normalizedKeys.contains(todayKey) &&
        !restDays.contains(normalizedToday.weekday)) {
      walk = normalizedToday.subtract(const Duration(days: 1));
    }

    var current = 0;
    final earliest = validDates.first;
    while (!walk.isBefore(earliest)) {
      final key = formatLoggedDate(walk);
      final isActive = normalizedKeys.contains(key);
      final isRest = restDays.contains(walk.weekday);

      if (isActive) {
        current += 1;
      } else if (isRest) {
        // Designated rest day — skip without breaking.
      } else {
        break;
      }
      walk = walk.subtract(const Duration(days: 1));
    }

    return StreakSummary(
      currentStreak: current,
      longestStreak: longest,
      totalActiveDays: normalizedKeys.length,
      restDaysUsed: restSkipped,
    );
  }
}

DateTime? _parseDateKey(String raw) {
  final parts = raw.trim().split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}
