import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/features/queue/extraction_queue_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _ScriptedLlmBackend implements LocalLlmBackend {
  _ScriptedLlmBackend(this._responses);

  final List<String> _responses;
  final List<String> seenPrompts = [];
  int _index = 0;

  @override
  String get label => 'Scripted Test Backend';

  @override
  bool get isReady => true;

  @override
  Future<void> initialize({required String modelPath}) async {}

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 320}) async {
    seenPrompts.add(prompt);
    if (_index >= _responses.length) {
      return '{"type":"workout","workout":{"exercise_name":"Squat","set_number":1,"weight_kg":80,"reps":6}}';
    }
    return _responses[_index++];
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('autoProcess drains workout and diet logs with Personal Staples injected', () async {
    await db.upsertPersonalStaple(
      triggerPhrase: 'my protein shake',
      canonicalName: 'Whey Protein Shake',
      defaultQuantity: '1 glass',
      kcal: 250,
      proteinG: 30,
      carbsG: 14,
      fatG: 5,
    );

    final backend = _ScriptedLlmBackend([
      '{"type":"workout","workout":{"exercise_name":"Barbell Bench Press","set_number":1,"weight_kg":60,"reps":8}}',
      '{"type":"diet","meal_slot":"breakfast","items":[{"item_name":"Whey Protein Shake","quantity_label":"1 glass","kcal":250,"protein_g":30,"carbs_g":14,"fat_g":5}]}',
    ]);
    final queue = ExtractionQueueService(
      database: db,
      extractionService: GemmaExtractionService(backend: backend),
      enableFastPath: false,
    );
    addTearDown(queue.dispose);

    final date = DateTime(2026, 12, 9, 8, 30);
    await queue.initialize();
    await queue.enqueueTranscript(
      rawTranscript: 'barbell bench press set 1 60 kg 8 reps',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: date,
    );
    await queue.enqueueTranscript(
      rawTranscript: 'breakfast my protein shake',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: date,
    );
    await queue.processPending();

    final sets = await db.getWorkoutSetsForDate('2026-12-09');
    final meals = await db.getDietEntriesForDate('2026-12-09');
    expect(sets.length, 1);
    expect(sets.first.exerciseName, 'Barbell Bench Press');
    expect(meals.length, 1);
    expect(meals.first.itemName, 'Whey Protein Shake');
    expect(backend.seenPrompts.last, contains('my protein shake'));
    expect(await db.getPendingVoiceLogs(), isEmpty);
  });

  test('malformed JSON twice marks needs_review without dropping raw log and supports retry', () async {
    final backend = _ScriptedLlmBackend([
      'NOT JSON AT ALL',
      'STILL NOT JSON',
      '{"type":"workout","workout":{"exercise_name":"Lat Pulldown","set_number":3,"weight_kg":45,"reps":12}}',
    ]);
    final queue = ExtractionQueueService(
      database: db,
      extractionService: GemmaExtractionService(backend: backend),
      enableFastPath: false,
    );
    addTearDown(queue.dispose);

    await queue.setMode(QueueMode.manualBatch);
    final logId = await queue.enqueueTranscript(
      rawTranscript: 'lat pull down set 3 45 kg 12 reps',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: DateTime(2026, 12, 9, 9, 0),
    );

    // Manual batch holds log pending until explicitly triggered
    expect((await db.getPendingVoiceLogs()).length, 1);

    await queue.processPending();

    final needsReview = await db.watchNeedsReviewLogs().first;
    expect(needsReview.length, 1);
    expect(needsReview.first.id, logId);
    expect(needsReview.first.rawTranscript, 'lat pull down set 3 45 kg 12 reps');

    // Retry succeeds on 3rd scripted response
    await queue.retryNeedsReview(logId);
    expect(await db.watchNeedsReviewLogs().first, isEmpty);
    final sets = await db.getWorkoutSetsForDate('2026-12-09');
    expect(sets.length, 1);
    expect(sets.first.exerciseName, 'Lat Pulldown');
  });

  test('initialize recovers logs interrupted in processing state after simulated force-kill', () async {
    final logId = await db.enqueueVoiceLog(
      uuid: 'killed-mid-parse',
      rawTranscript: 'barbell back squat set 1 80 kg 6 reps',
      sttModel: 'Whisper Base EN (int8)',
      capturedAt: DateTime(2026, 12, 9, 10, 0),
    );
    await db.markVoiceLogProcessing(logId);

    final backend = _ScriptedLlmBackend([
      '{"type":"workout","workout":{"exercise_name":"Barbell Back Squat","set_number":1,"weight_kg":80,"reps":6}}',
    ]);
    final queue = ExtractionQueueService(
      database: db,
      extractionService: GemmaExtractionService(backend: backend),
      enableFastPath: false,
    );
    addTearDown(queue.dispose);

    final recovered = await queue.initialize();
    await queue.processPending();

    expect(recovered, 1);
    final sets = await db.getWorkoutSetsForDate('2026-12-09');
    expect(sets.length, 1);
    expect(sets.first.exerciseName, 'Barbell Back Squat');
  });
}
