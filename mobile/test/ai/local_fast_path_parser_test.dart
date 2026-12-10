import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/ai/local_fast_path_parser.dart';
import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/features/queue/extraction_queue_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _SpyLlmBackend implements LocalLlmBackend {
  int callCount = 0;
  String? lastPrompt;

  @override
  String get label => 'Spy LLM';

  @override
  bool get isReady => true;

  @override
  Future<void> initialize({required String modelPath}) async {}

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 256}) async {
    callCount += 1;
    lastPrompt = prompt;
    return '{"type":"diet","meal_slot":"lunch","items":[{"item_name":"Paneer Bhurji","quantity_label":"150 g","kcal":340,"protein_g":22,"carbs_g":8,"fat_g":24}]}';
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('parses workout templates with spoken numbers, typos, and punctuation in Dart', () {
    final r1 = LocalFastPathParser.parse(
      'incline dumbell press, set one, ten kg, twelve reps.',
    );
    expect(r1.decision, FastPathDecision.matched);
    expect(r1.entry?.type, 'workout');
    expect(r1.entry?.workout?.exerciseName, 'Incline Dumbbell Press');
    expect(r1.entry?.workout?.setNumber, 1);
    expect(r1.entry?.workout?.weightKg, 10.0);
    expect(r1.entry?.workout?.reps, 12);

    final r2 = LocalFastPathParser.parse(
      'lat pull down set 3 45.5 kg 12 reps',
    );
    expect(r2.decision, FastPathDecision.matched);
    expect(r2.entry?.workout?.exerciseName, 'Lat Pulldown');
    expect(r2.entry?.workout?.setNumber, 3);
    expect(r2.entry?.workout?.weightKg, 45.5);
    expect(r2.entry?.workout?.reps, 12);

    final r3 = LocalFastPathParser.parse(
      'pull ups set two ten reps',
    );
    expect(r3.decision, FastPathDecision.matched);
    expect(r3.entry?.workout?.exerciseName, 'Pull Ups');
    expect(r3.entry?.workout?.setNumber, 2);
    expect(r3.entry?.workout?.weightKg, 0.0);
    expect(r3.entry?.workout?.reps, 10);

    final r4 = LocalFastPathParser.parse(
      'barbel bench press set one sixty kg eight reps',
    );
    expect(r4.decision, FastPathDecision.matched);
    expect(r4.entry?.workout?.exerciseName, 'Barbell Bench Press');
    expect(r4.entry?.workout?.weightKg, 60.0);
    expect(r4.entry?.workout?.reps, 8);

    // Whisper homophones: "set to" -> set 2, "set too" -> set 2, "set won" -> set 1,
    // "to reps" -> 2 reps, "one hundred twenty kg" -> 120 kg
    final r5 = LocalFastPathParser.parse(
      'bench press set to sixty kg twelve reps',
    );
    expect(r5.decision, FastPathDecision.matched);
    expect(r5.entry?.workout?.setNumber, 2);
    expect(r5.entry?.workout?.weightKg, 60.0);
    expect(r5.entry?.workout?.reps, 12);

    final r6 = LocalFastPathParser.parse(
      'barbell squat set won one hundred twenty kg ate reps',
    );
    expect(r6.decision, FastPathDecision.matched);
    expect(r6.entry?.workout?.setNumber, 1);
    expect(r6.entry?.workout?.weightKg, 120.0);
    expect(r6.entry?.workout?.reps, 8);

    final r7 = LocalFastPathParser.parse(
      'overhead press set for 40 kg to reps',
    );
    expect(r7.decision, FastPathDecision.matched);
    expect(r7.entry?.workout?.setNumber, 4);
    expect(r7.entry?.workout?.weightKg, 40.0);
    expect(r7.entry?.workout?.reps, 2);

    // Bodyweight phrases ("body weight", "bodyweight", "bw", with/without set)
    final r8 = LocalFastPathParser.parse(
      'squat set 1, body weight 25 reps,',
    );
    expect(r8.decision, FastPathDecision.matched);
    expect(r8.entry?.workout?.exerciseName, 'Squat');
    expect(r8.entry?.workout?.setNumber, 1);
    expect(r8.entry?.workout?.weightKg, 0.0);
    expect(r8.entry?.workout?.reps, 25);

    final r9 = LocalFastPathParser.parse(
      'push ups bw 20 reps',
    );
    expect(r9.decision, FastPathDecision.matched);
    expect(r9.entry?.workout?.exerciseName, 'Push Ups');
    expect(r9.entry?.workout?.setNumber, 1);
    expect(r9.entry?.workout?.weightKg, 0.0);
    expect(r9.entry?.workout?.reps, 20);
  });

  test('malformed workout routes to workoutNeedsReview and never delegates to LLM', () {
    final res = LocalFastPathParser.parse('bench press sixty kg');
    expect(res.decision, FastPathDecision.workoutNeedsReview);
  });

  test('saved Personal Staples match deterministically with multiplier support', () {
    final staples = [
      PersonalStapleRecord(
        id: 1,
        triggerPhrase: 'my protein shake',
        canonicalName: 'My Protein Shake',
        defaultQuantity: '1 serving',
        kcal: 759,
        proteinG: 55.3,
        carbsG: 60.2,
        fatG: 34.4,
        updatedAt: DateTime(2026, 12, 9),
      ),
      PersonalStapleRecord(
        id: 2,
        triggerPhrase: 'home chapati',
        canonicalName: 'Home Chapati',
        defaultQuantity: '1 pc',
        kcal: 110,
        proteinG: 3.2,
        carbsG: 20,
        fatG: 2,
        updatedAt: DateTime(2026, 12, 9),
      ),
    ];

    final r1 = LocalFastPathParser.parse(
      'breakfast my protein shake',
      staples: staples,
    );
    expect(r1.decision, FastPathDecision.matched);
    expect(r1.entry?.mealSlot, 'breakfast');
    expect(r1.entry?.items.single.kcal, 759);

    final r2 = LocalFastPathParser.parse(
      'dinner two home chapati',
      staples: staples,
    );
    expect(r2.decision, FastPathDecision.matched);
    expect(r2.entry?.mealSlot, 'dinner');
    expect(r2.entry?.items.single.kcal, 220);
    expect(r2.entry?.items.single.proteinG, 6.4);
  });

  test('complex non-staple meals delegate to Meal LLM', () {
    final res = LocalFastPathParser.parse(
      'lunch 150 gram grilled chicken breast 150 gram curd 1 chapati',
    );
    expect(res.decision, FastPathDecision.delegateToMealLlm);
  });

  test('ExtractionQueueService commits workouts with 0 LLM calls and routes complex meals to LLM', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final spy = _SpyLlmBackend();
    final queue = ExtractionQueueService(
      database: db,
      extractionService: GemmaExtractionService(backend: spy),
    );
    addTearDown(queue.dispose);

    final now = DateTime(2026, 12, 9, 10, 0);
    await queue.enqueueTranscript(
      rawTranscript: 'Incline dumbbell press set 1 12.5 kg 10 reps',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: now,
    );
    await queue.processPending();

    // Workout must NEVER call any LLM
    expect(spy.callCount, 0);
    final sets = await db.getWorkoutSetsForDate('2026-12-09');
    expect(sets.length, 1);
    expect(sets.single.exerciseName, 'Incline Dumbbell Press');
    expect(sets.single.weightKg, 12.5);
    expect(sets.single.reps, 10);

    // Complex non-staple meal invokes the Meal LLM with the compact diet-only prompt
    await queue.enqueueTranscript(
      rawTranscript: 'lunch 150 gram paneer bhurji',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: now,
    );
    await queue.processPending();

    expect(spy.callCount, 1);
    expect(spy.lastPrompt, contains('Extract voice meal text'));
    final meals = await db.getDietEntriesForDate('2026-12-09');
    expect(meals.length, 1);
    expect(meals.single.itemName, 'Paneer Bhurji');
  });

  test('normalizeDietSpeechHomophones fixes STT number homophones across arbitrary foods without corrupting natural phrases', () {
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones('lunch to chapati'),
      'lunch 2 chapati',
    );
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones(
        'breakfast, too boiled eggs and won banana',
      ),
      'breakfast, 2 boiled eggs and 1 banana',
    );
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones(
        'dinner dal with to roti and for almonds',
      ),
      'dinner dal with 2 roti and 4 almonds',
    );
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones(
        'lunch to hundred grams steamed rice',
      ),
      'lunch 2 hundred grams steamed rice',
    );
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones(
        'snacks ate egg whites',
      ),
      'snacks 8 egg whites',
    );
    // Natural phrases must stay untouched
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones('2 eggs for lunch'),
      '2 eggs for lunch',
    );
    expect(
      LocalFastPathParser.normalizeDietSpeechHomophones('I ate 2 apples'),
      'I ate 2 apples',
    );
  });
}
