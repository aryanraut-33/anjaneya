import 'dart:typed_data';

import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/core/services/app_controller.dart';
import 'package:anjaneya_mobile/features/profile/user_profile.dart';
import 'package:anjaneya_mobile/features/timer/rest_timer_controller.dart';
import 'package:anjaneya_mobile/main.dart';
import 'package:anjaneya_mobile/stt/local_stt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _NoopSttService implements LocalSttService {
  @override
  bool get isInitialized => false;

  @override
  SttModelConfig? get activeConfig => null;

  @override
  Future<void> initialize(SttModelConfig config) async {}

  @override
  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  }) async {
    return const SttTranscriptionResult(
      text: '',
      latencyMs: 0,
      audioDurationMs: 0,
      modelLabel: 'noop',
    );
  }

  @override
  Future<void> dispose() async {}
}

AppController _createController({DateTime? now}) {
  final fixedNow = now ?? DateTime(2026, 12, 10);
  return AppController(
    database: AppDatabase(NativeDatabase.memory()),
    sttService: _NoopSttService(),
    llmBackend: DryRunCorpusLlmBackend(),
    restAlertSink: const NoopRestAlertSink(),
    initialDate: fixedNow,
    clock: () => fixedNow,
    autoDiscoverModels: false,
  );
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 884);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Future<void> _unmountAndDispose(
  WidgetTester tester,
  AppController controller,
) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
  controller.dispose();
  await tester.pump(const Duration(milliseconds: 20));
}

void main() {
  group('ActivityAnalytics rest-day streak & heatmap logic', () {
    test(
      'Monday rest day skipped across two Tue-Sun weeks produces a 12-day streak',
      () {
        // Week 1: Mon Nov 30 (rest), Tue Dec 1 .. Sun Dec 6 (logged: 6 days)
        // Week 2: Mon Dec 7 (rest, unlogged), Tue Dec 8 .. Sun Dec 13 (logged: 6 days)
        final activeDates = <String>{
          '2026-12-01',
          '2026-12-02',
          '2026-12-03',
          '2026-12-04',
          '2026-12-05',
          '2026-12-06',
          '2026-12-08',
          '2026-12-09',
          '2026-12-10',
          '2026-12-11',
          '2026-12-12',
          '2026-12-13',
        };

        final summary = ActivityAnalytics.computeStreaks(
          today: DateTime(2026, 12, 13),
          activeDateKeys: activeDates,
          restDays: const {DateTime.monday},
        );

        expect(summary.currentStreak, 12);
        expect(summary.longestStreak, 12);
        expect(summary.totalActiveDays, 12);
        expect(summary.restDaysUsed, 1);
      },
    );

    test('Missing a non-rest day breaks the streak cleanly', () {
      final activeDates = <String>{
        '2026-12-01',
        '2026-12-02',
        // Dec 3 (Thu) missed -> breaks streak
        '2026-12-04',
        '2026-12-05',
      };

      final summary = ActivityAnalytics.computeStreaks(
        today: DateTime(2026, 12, 5),
        activeDateKeys: activeDates,
        restDays: const {DateTime.monday},
      );

      expect(summary.currentStreak, 2);
      expect(summary.longestStreak, 2);
    });

    test('Heatmap marks unlogged designated rest days as restDay and combines workout+diet levels', () {
      final today = DateTime(2026, 12, 10); // Thursday
      final cells = ActivityAnalytics.buildHeatmap(
        today: today,
        workoutSetsByDate: const {
          '2026-12-08': 8, // 2 pts
          '2026-12-09': 2, // 1 pt
        },
        dietEntriesByDate: const {
          '2026-12-08': 4, // +2 pts => level4
          '2026-12-10': 1, // 1 pt => level1
        },
        restDays: const {DateTime.monday},
        weeks: 4,
      );

      final mondayRest = cells.firstWhere((c) => c.dateKey == '2026-12-07');
      final fullDay = cells.firstWhere((c) => c.dateKey == '2026-12-08');
      final lightWorkout = cells.firstWhere((c) => c.dateKey == '2026-12-09');
      final lightDiet = cells.firstWhere((c) => c.dateKey == '2026-12-10');
      final emptyDay = cells.firstWhere((c) => c.dateKey == '2026-12-06');

      expect(mondayRest.kind, HeatmapDayKind.restDay);
      expect(fullDay.kind, HeatmapDayKind.level4);
      expect(lightWorkout.kind, HeatmapDayKind.level1);
      expect(lightDiet.kind, HeatmapDayKind.level1);
      expect(emptyDay.kind, HeatmapDayKind.empty);
    });

    test('Weekly check-in reminder triggers exactly 7 days after signup/last check-in', () {
      const profile = UserProfile(
        name: 'Aryan',
        age: 24,
        gender: 'Male',
        heightCm: 176,
        currentWeightKg: 74.0,
        targetWeightKg: 78.0,
        goal: FitnessGoal.muscleGain,
        activityLevel: ActivityLevel.moderate,
        experienceLevel: ExperienceLevel.intermediate,
        trainingSplit: TrainingSplit.ppl,
        restDays: {DateTime.monday},
        signupDate: '2026-12-01',
        lastCheckInDate: '2026-12-01',
      );

      expect(profile.isWeeklyCheckInDue(DateTime(2026, 12, 7)), isFalse);
      expect(profile.daysUntilNextCheckIn(DateTime(2026, 12, 7)), 1);
      expect(profile.isWeeklyCheckInDue(DateTime(2026, 12, 8)), isTrue);
      expect(profile.daysUntilNextCheckIn(DateTime(2026, 12, 8)), 0);
    });
  });

  group('First-launch Profile Setup, Walkthrough & Profile Screen UI', () {
    testWidgets(
      'First launch shows Profile Setup, then launches Walkthrough with Skip step & Skip tour, and opens Profile screen',
      (tester) async {
        _setPhoneViewport(tester);
        final controller = _createController(now: DateTime(2026, 12, 10));

        await tester.pumpWidget(
          AnjaneyaApp(
            controller: controller,
            showSplash: false,
            enforceOnboarding: true,
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Basics
        expect(find.text('YOUR PROFILE'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('profile_name_field')),
          'Aryan',
        );
        await tester.enterText(
          find.byKey(const Key('profile_age_field')),
          '24',
        );
        await tester.enterText(
          find.byKey(const Key('profile_height_field')),
          '176',
        );
        await tester.enterText(
          find.byKey(const Key('profile_weight_field')),
          '74.5',
        );
        await tester.enterText(
          find.byKey(const Key('profile_target_weight_field')),
          '78',
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 2: Training Focus + editable Daily Targets
        expect(find.text('TRAINING FOCUS'), findsOneWidget);
        expect(find.text('DAILY NUTRITION TARGETS'), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('profile_target_kcal_field')),
          '2550',
        );
        await tester.enterText(
          find.byKey(const Key('profile_target_protein_field')),
          '165',
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        // Step 3: Rest Days (toggle Monday on)
        expect(find.text('REST DAYS'), findsOneWidget);
        await tester.tap(find.byKey(const Key('rest_day_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Complete Setup'));
        await tester.pumpAndSettle();

        // Walkthrough launches automatically over Home
        expect(find.text('Your Daily Overview'), findsOneWidget);

        // Skip step moves to step 2 (API Key)
        await tester.tap(find.byKey(const Key('walkthrough_skip_step')));
        await tester.pumpAndSettle();
        expect(find.text('Add Your API Key'), findsOneWidget);

        // Skip tour dismisses walkthrough and opens Settings with API key prompt
        await tester.tap(find.byKey(const Key('walkthrough_skip_tour')));
        await tester.pumpAndSettle();
        expect(find.text('Add Your API Key'), findsNothing);
        expect(controller.hasCompletedWalkthrough, isTrue);

        // User is taken to Settings and prompted to set up API keys
        expect(find.text('SETTINGS'), findsOneWidget);
        expect(find.text('Set Up Your API Keys'), findsOneWidget);
        expect(
          find.textContaining('won’t work until your API keys'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('api_prompt_later_button')));
        await tester.pumpAndSettle();

        // Cleaned-up Settings: Groq primary + Gemini optional, no Sarvam, no Offline Whisper
        expect(controller.aiProviderMode, AiProviderMode.groq);
        expect(find.text('Offline Whisper Fallback'), findsNothing);
        expect(find.text('Sarvam AI Key'), findsNothing);
        expect(find.text('Active Provider'), findsNothing);
        expect(find.text('Groq API Key (BYOK)'), findsNothing);
        expect(find.text('Groq API Key'), findsOneWidget);
        expect(find.text('Gemini API Key (Optional)'), findsOneWidget);
        expect(
          find.text('Whisper v3 Turbo STT + Llama 3.3 Meal LLM'),
          findsNothing,
        );

        // Return to Home
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        // Sync button removed from Home top nav bar
        expect(find.byTooltip('Process offline queue'), findsNothing);

        // Open Profile screen from Home avatar button
        await tester.tap(find.byKey(const Key('home_profile_button')));
        await tester.pumpAndSettle();

        expect(find.text('PROFILE'), findsOneWidget);
        expect(find.text('Aryan'), findsOneWidget);
        // 3-column 75%-centered Streak strip, Activity Heatmap, and Daily Targets visible by default
        expect(find.byKey(const Key('profile_streak_strip')), findsOneWidget);
        expect(find.text('STREAK'), findsOneWidget);
        expect(find.text('BEST'), findsOneWidget);
        expect(find.text('VOLUME'), findsOneWidget);
        expect(find.text('ACTIVITY HEATMAP'), findsOneWidget);
        expect(find.text('DAILY TARGETS'), findsOneWidget);
        expect(find.text('2,550'), findsOneWidget);
        expect(find.text('165'), findsOneWidget);

        // Secondary sections are collapsed drawers by default; tap Athlete Details to expand
        await tester.scrollUntilVisible(
          find.byKey(const Key('drawer_athlete')),
          200,
          scrollable: find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('drawer_athlete')));
        await tester.pumpAndSettle();
        expect(find.text('Intermediate'), findsOneWidget);
        expect(find.text('Moderate (3–4x/wk)'), findsOneWidget);

        await _unmountAndDispose(tester, controller);
      },
    );
  });
}
