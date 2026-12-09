import 'package:anjaneya_mobile/ai/benchmark_models.dart';
import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('enqueueVoiceLog deduplicates by uuid and resetProcessingLogsToPending recovers crashed rows', () async {
    final id1 = await db.enqueueVoiceLog(
      uuid: 'log-uuid-1',
      rawTranscript: 'barbell bench press set 1 60 kg 8 reps',
      sttModel: 'Whisper Base EN (int8)',
      sttLatencyMs: 920,
    );
    final idDuplicate = await db.enqueueVoiceLog(
      uuid: 'log-uuid-1',
      rawTranscript: 'barbell bench press set 1 60 kg 8 reps',
      sttModel: 'Whisper Base EN (int8)',
    );
    expect(idDuplicate, id1);

    await db.markVoiceLogProcessing(id1);
    expect(await db.getPendingVoiceLogs(), isEmpty);

    final recovered = await db.resetProcessingLogsToPending();
    expect(recovered, 1);
    final pending = await db.getPendingVoiceLogs();
    expect(pending.length, 1);
    expect(pending.first.id, id1);
  });

  test('commitParsedWorkout and updateWorkoutSet persist edits and compute exact volume', () async {
    final logId = await db.enqueueVoiceLog(
      uuid: 'w-1',
      rawTranscript: 'incline dumbbell press set 1 12.5 kg 10 reps',
      sttModel: 'Whisper Base EN (int8)',
    );

    final setId = await db.commitParsedWorkout(
      logId: logId,
      loggedDate: '2026-12-09',
      workout: const ParsedWorkoutSet(
        exerciseName: 'Incline Dumbbell Press',
        setNumber: 1,
        weightKg: 12.5,
        reps: 10,
      ),
    );

    var sets = await db.getWorkoutSetsForDate('2026-12-09');
    expect(sets.length, 1);
    expect(sets.first.isEdited, isFalse);
    expect(WorkoutDaySummary.fromSets('2026-12-09', sets).totalVolumeKg, 125.0);

    await db.updateWorkoutSet(
      id: setId,
      exerciseName: 'Incline Dumbbell Press',
      setNumber: 1,
      weightKg: 15.0,
      reps: 12,
    );

    sets = await db.getWorkoutSetsForDate('2026-12-09');
    expect(sets.first.isEdited, isTrue);
    expect(WorkoutDaySummary.fromSets('2026-12-09', sets).totalVolumeKg, 180.0);
  });

  test('deterministic macro summation computes exact daily and per-slot totals', () async {
    final logId = await db.enqueueVoiceLog(
      uuid: 'd-1',
      rawTranscript: 'lunch 200g toor dal 150g rice 2 chapati',
      sttModel: 'Whisper Base EN (int8)',
    );

    await db.commitParsedDiet(
      logId: logId,
      loggedDate: '2026-12-09',
      mealSlot: 'lunch',
      items: const [
        ParsedDietItem(
          itemName: 'Toor Dal (cooked)',
          quantityLabel: '200 g',
          kcal: 220.5,
          proteinG: 13.4,
          carbsG: 36.2,
          fatG: 2.1,
        ),
        ParsedDietItem(
          itemName: 'Steamed Rice',
          quantityLabel: '150 g',
          kcal: 195.0,
          proteinG: 4.1,
          carbsG: 42.3,
          fatG: 0.4,
        ),
        ParsedDietItem(
          itemName: 'Home Chapati',
          quantityLabel: '2 pcs',
          kcal: 220.0,
          proteinG: 6.4,
          carbsG: 40.0,
          fatG: 4.0,
        ),
      ],
    );

    final daily = await db.getDailyMacroTotals('2026-12-09');
    expect(daily.itemCount, 3);
    expect(daily.kcal, closeTo(635.5, 0.01));
    expect(daily.proteinG, closeTo(23.9, 0.01));
    expect(daily.carbsG, closeTo(118.5, 0.01));
    expect(daily.fatG, closeTo(6.5, 0.01));

    final slots = await db.getMealSlotMacroTotals('2026-12-09');
    expect(slots['lunch']!.kcal, closeTo(635.5, 0.01));
    expect(slots['breakfast']!.kcal, 0.0);

    final entries = await db.getDietEntriesForDate('2026-12-09');
    await db.updateDietEntry(
      id: entries.first.id,
      mealSlot: 'dinner',
      itemName: 'Toor Dal (cooked)',
      quantityLabel: '250 g',
      kcal: 275.0,
      proteinG: 16.5,
      carbsG: 45.0,
      fatG: 2.5,
    );

    final updatedDaily = await db.getDailyMacroTotals('2026-12-09');
    expect(updatedDaily.kcal, closeTo(690.0, 0.01));
    final updatedSlots = await db.getMealSlotMacroTotals('2026-12-09');
    expect(updatedSlots['dinner']!.kcal, closeTo(275.0, 0.01));
    expect(updatedSlots['lunch']!.kcal, closeTo(415.0, 0.01));
  });

  test('Personal Staples CRUD formats exact prompt injection payload', () async {
    await db.upsertPersonalStaple(
      triggerPhrase: 'My Protein Shake',
      canonicalName: 'Whey + Milk Shake',
      defaultQuantity: '1 scoop + 250 ml milk',
      kcal: 260,
      proteinG: 32.5,
      carbsG: 16.0,
      fatG: 6.5,
    );

    final promptStaples = await db.getPromptStaples();
    expect(promptStaples.length, 1);
    expect(promptStaples.first.triggerPhrase, 'my protein shake');
    expect(promptStaples.first.definitionText, contains('260 kcal'));
    expect(promptStaples.first.definitionText, contains('32.5g P'));
  });
}
