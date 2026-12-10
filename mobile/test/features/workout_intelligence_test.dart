import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/core/services/app_controller.dart';
import 'package:anjaneya_mobile/core/theme/anjaneya_tokens.dart';
import 'package:anjaneya_mobile/features/profile/user_profile.dart';
import 'package:anjaneya_mobile/features/share/anjaneya_share_card.dart';
import 'package:anjaneya_mobile/features/workouts/muscle_sculpt_3d.dart';
import 'package:anjaneya_mobile/features/workouts/workout_intelligence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

WorkoutSet _set({
  required int id,
  required String date,
  required String exercise,
  required double weightKg,
  required int reps,
  int setNumber = 1,
}) {
  return WorkoutSet(
    id: id,
    logId: null,
    loggedDate: date,
    exerciseName: exercise,
    setNumber: setNumber,
    weightKg: weightKg,
    reps: reps,
    isEdited: false,
    createdAt: DateTime(2026, 12, 10),
  );
}

void main() {
  group('MuscleRecoveryAnalyzer (72h rolling map)', () {
    test('classifies today as fatigued, yesterday as recovering, 2d ago as almostReady, and older as ready', () {
      final sets = [
        _set(id: 1, date: '2026-12-10', exercise: 'Barbell Bench Press', weightKg: 60, reps: 8),
        _set(id: 2, date: '2026-12-09', exercise: 'Barbell Back Squat', weightKg: 80, reps: 6),
        _set(id: 3, date: '2026-12-08', exercise: 'Lat Pulldown', weightKg: 45, reps: 12),
        _set(id: 4, date: '2026-12-05', exercise: 'Calf Raises', weightKg: 40, reps: 15),
      ];

      final snap = MuscleRecoveryAnalyzer.compute(
        allSets: sets,
        referenceDate: DateTime(2026, 12, 10),
      );

      expect(snap.muscleInfo[MuscleGroup.chest]?.status, MuscleRecoveryStatus.fatigued);
      expect(snap.muscleInfo[MuscleGroup.quads]?.status, MuscleRecoveryStatus.recovering);
      expect(snap.muscleInfo[MuscleGroup.back]?.status, MuscleRecoveryStatus.almostReady);
      expect(snap.muscleInfo[MuscleGroup.calves]?.status, MuscleRecoveryStatus.ready);
      expect(snap.todayActivations.containsKey(MuscleGroup.chest), isTrue);
      expect(snap.recoveringActivations.containsKey(MuscleGroup.quads), isTrue);
    });
  });

  group('StrengthAnalytics (PRs, Ghost Set, PR Wall)', () {
    test('detects PRs chronologically without flagging initial baseline set', () {
      final sets = [
        _set(id: 1, date: '2026-12-01', exercise: 'Bench Press', weightKg: 60, reps: 8),
        _set(id: 2, date: '2026-12-04', exercise: 'Bench Press', weightKg: 60, reps: 8),
        _set(id: 3, date: '2026-12-08', exercise: 'Bench Press', weightKg: 62.5, reps: 8),
      ];

      final prIds = StrengthAnalytics.findPrSetIds(sets);
      expect(prIds, {3});

      final achievement = StrengthAnalytics.checkNewPr(
        candidate: sets[2],
        allSets: sets,
      );
      expect(achievement, isNotNull);
      expect(achievement!.delta, greaterThan(2.5));
      expect(achievement.shortBanner, contains('NEW PR'));
    });

    test('computes Ghost Set progressive overload whisper from prior session', () {
      final sets = [
        _set(id: 1, date: '2026-12-05', exercise: 'Barbell Bench Press', weightKg: 60, reps: 8),
        _set(id: 2, date: '2026-12-10', exercise: 'Barbell Bench Press', weightKg: 60, reps: 9),
      ];

      final ghost = StrengthAnalytics.ghostTargetFor(
        exerciseName: 'Barbell Bench Press',
        currentDateKey: '2026-12-10',
        allSets: sets,
      );

      expect(ghost, isNotNull);
      expect(ghost!.lastWeightKg, 60);
      expect(ghost.lastReps, 8);
      expect(ghost.suggestedReps, 9);
      expect(ghost.suggestedWeightKg, 62.5);
      expect(ghost.whisperText, 'Last: 60 kg × 8  →  Try 60 kg × 9 or 62.5 kg × 8');
    });

    test('computes PR Wall entries with chronological progression points', () {
      final sets = [
        _set(id: 1, date: '2026-12-01', exercise: 'Back Squat', weightKg: 80, reps: 5),
        _set(id: 2, date: '2026-12-08', exercise: 'Back Squat', weightKg: 85, reps: 5),
      ];
      final wall = StrengthAnalytics.computePrWall(sets);
      expect(wall.length, 1);
      expect(wall.first.bestWeightKg, 85);
      expect(wall.first.historyPoints.length, 2);
    });
  });

  group('WeeklyCoachBrief', () {
    test('compares current 7d volume against prior 7d and computes averages', () {
      final workouts = [
        _set(id: 1, date: '2026-12-01', exercise: 'Bench Press', weightKg: 50, reps: 10), // 500 kg
        _set(id: 2, date: '2026-12-08', exercise: 'Bench Press', weightKg: 60, reps: 10), // 600 kg (+20%, PR!)
      ];
      final diets = [
        DietEntry(
          id: 1,
          logId: null,
          loggedDate: '2026-12-08',
          mealSlot: 'lunch',
          itemName: 'Chicken',
          quantityLabel: '200 g',
          kcal: 2100,
          proteinG: 155,
          carbsG: 200,
          fatG: 65,
          isEdited: false,
          createdAt: DateTime(2026, 12, 8),
        ),
      ];
      final checkIns = [
        BodyCheckIn(
          id: 1,
          loggedDate: '2026-12-01',
          weightKg: 75.0,
          bodyFatPct: null,
          note: null,
          createdAt: DateTime(2026, 12, 1),
        ),
        BodyCheckIn(
          id: 2,
          loggedDate: '2026-12-08',
          weightKg: 74.6,
          bodyFatPct: null,
          note: null,
          createdAt: DateTime(2026, 12, 8),
        ),
      ];

      final brief = WeeklyCoachBrief.compute(
        now: DateTime(2026, 12, 10),
        allWorkouts: workouts,
        allDiets: diets,
        checkIns: checkIns,
        profile: const UserProfile(
          name: 'Aryan',
          age: 24,
          gender: 'Male',
          heightCm: 176,
          currentWeightKg: 74.6,
          targetWeightKg: 78,
          goal: FitnessGoal.muscleGain,
          activityLevel: ActivityLevel.moderate,
          experienceLevel: ExperienceLevel.intermediate,
          trainingSplit: TrainingSplit.ppl,
          restDays: {DateTime.monday},
          signupDate: '2026-12-01',
          lastCheckInDate: '2026-12-08',
        ),
        targets: const NutritionTargets(proteinG: 150),
      );

      expect(brief.workoutDays, 1);
      expect(brief.plannedWorkoutDays, 6);
      expect(brief.totalVolumeKg, 600);
      expect(brief.volumeDeltaPct, closeTo(20.0, 0.1));
      expect(brief.avgProteinG, 155);
      expect(brief.weightDeltaKg, closeTo(-0.4, 0.01));
      expect(brief.prsHit, 1);
      expect(brief.insight, contains('PR'));
    });
  });

  testWidgets('Anjaneya Share Sheet renders 9:16 obsidian-gold poster cleanly', (tester) async {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AnjaneyaTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAnjaneyaShareSheet(
                context,
                date: DateTime(2026, 12, 10),
                daySets: [
                  _set(
                    id: 1,
                    date: '2026-12-10',
                    exercise: 'Barbell Bench Press',
                    weightKg: 60,
                    reps: 8,
                  ),
                ],
                prsHit: 1,
                currentStreak: 12,
                athleteName: 'Aryan',
              ),
              child: const Text('Open Share'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Share'));
    await tester.pumpAndSettle();

    expect(find.text('SHARE SESSION'), findsOneWidget);
    expect(find.text('ANJANEYA'), findsOneWidget);
    expect(find.text('480 kg'), findsOneWidget);
    expect(find.text('12D STREAK'), findsOneWidget);
    expect(find.text('Share Card'), findsOneWidget);
    // Chest/shoulders/triceps? Wait: Bench press hits triceps lightly, so let's verify
    // front+back is shown when triceps/back is targeted, and front-only for quads-only/biceps.
  });

  testWidgets('Share Card shows Front-only for biceps/core and Front+Back when back muscles are targeted', (tester) async {
    tester.view.physicalSize = const Size(390, 884);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // 1. Front-only exercise (Bicep Curl)
    await tester.pumpWidget(
      MaterialApp(
        theme: AnjaneyaTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAnjaneyaShareSheet(
                context,
                date: DateTime(2026, 12, 10),
                daySets: [
                  _set(id: 1, date: '2026-12-10', exercise: 'Bicep Curl', weightKg: 15, reps: 12),
                ],
                prsHit: 0,
                currentStreak: 3,
              ),
              child: const Text('Front Only'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Front Only'));
    await tester.pumpAndSettle();
    expect(find.image(const AssetImage('assets/images/sculpt_front_base.png')), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/sculpt_back_base.png')), findsNothing);

    // Close and open back-targeted session (Lat Pulldown)
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        theme: AnjaneyaTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAnjaneyaShareSheet(
                context,
                date: DateTime(2026, 12, 10),
                daySets: [
                  _set(id: 2, date: '2026-12-10', exercise: 'Lat Pulldown', weightKg: 50, reps: 10),
                ],
                prsHit: 0,
                currentStreak: 3,
              ),
              child: const Text('With Back'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('With Back'));
    await tester.pumpAndSettle();
    expect(find.image(const AssetImage('assets/images/sculpt_front_base.png')), findsOneWidget);
    expect(find.image(const AssetImage('assets/images/sculpt_back_base.png')), findsOneWidget);
    expect(find.text('FRONT'), findsNothing);
    expect(find.text('BACK'), findsNothing);
  });
}
