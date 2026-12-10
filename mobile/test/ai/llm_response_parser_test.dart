import 'dart:io';

import 'package:anjaneya_mobile/ai/benchmark_models.dart';
import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/ai/gemma_prompt_builder.dart';
import 'package:anjaneya_mobile/ai/llm_response_parser.dart';
import 'package:flutter_test/flutter_test.dart';

class _SequenceBackend implements LocalLlmBackend {
  _SequenceBackend(this._responses);
  final List<String> _responses;
  final List<String> prompts = [];
  int _idx = 0;

  @override
  String get label => 'FakeSequence';

  @override
  bool get isReady => true;

  @override
  Future<void> initialize({required String modelPath}) async {}

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 384}) async {
    prompts.add(prompt);
    final out = _responses[_idx < _responses.length ? _idx : _responses.length - 1];
    _idx++;
    return out;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('prompt builder injects Personal Staples verbatim', () {
    final prompt = GemmaPromptBuilder.buildExtractionPrompt(
      rawSttText: 'breakfast my protein shake',
      staples: const [
        PersonalStaple(
          triggerPhrase: 'my protein shake',
          definitionText: '759 kcal, 55.3g protein, 60.2g carbs, 34.4g fat',
        ),
      ],
    );
    expect(prompt, contains('my protein shake'));
    expect(prompt, contains('759 kcal, 55.3g protein'));
    expect(prompt, contains('breakfast my protein shake'));
  });

  test('parser strips markdown fences and rejects invalid schema', () {
    const fenced = '''
Sure, here is the JSON:
```json
{"type":"workout","workout":{"exercise_name":"Barbell Bench Press","set_number":1,"weight_kg":60,"reps":8}}
```
''';
    final parsed = LlmResponseParser.parse(fenced, rawText: 'barbel bench press');
    expect(parsed.type, 'workout');
    expect(parsed.workout?.exerciseName, 'Barbell Bench Press');
    expect(parsed.workout?.weightKg, 60.0);

    expect(
      () => LlmResponseParser.parse('{"type":"diet","meal_slot":"brunch","items":[]}', rawText: 'x'),
      throwsA(isA<LlmParseException>()),
    );
  });

  test('extraction service retries once on malformed JSON then falls back to Needs Review', () async {
    final backendOkOnRetry = _SequenceBackend([
      'not valid json at all',
      '{"type":"diet","meal_slot":"snacks","items":[{"item_name":"Paneer Bhurji","quantity_label":"100 g","kcal":285,"protein_g":18,"carbs_g":4.5,"fat_g":21.5}]}',
    ]);
    final svc1 = GemmaExtractionService(backend: backendOkOnRetry);
    final res1 = await svc1.extractSingle(rawSttText: 'snacks 100 gram panir burji', staples: const []);
    expect(res1.retried, isTrue);
    expect(res1.entry.needsReview, isFalse);
    expect(res1.entry.items.first.itemName, 'Paneer Bhurji');

    final backendDoubleFail = _SequenceBackend(['{broken', 'still broken']);
    final svc2 = GemmaExtractionService(backend: backendDoubleFail);
    final res2 = await svc2.extractSingle(rawSttText: 'unclear voice log', staples: const []);
    expect(res2.retried, isTrue);
    expect(res2.entry.needsReview, isTrue);
    expect(res2.entry.rawText, 'unclear voice log');

    // Disjoint words & phonetic Indian variants pass per user tolerance rule
    final w04 = CorpusEvaluator.evaluate(
      const BenchmarkPhrase(
        id: 'W04',
        spokenIntent: 'Lat pulldown, set 3: 45 kg, 12 reps',
        simulatedStt: 'lat pull down set 3 45 kg 12 reps',
        expectedType: 'workout',
        expectedWorkout: ExpectedWorkout(exerciseName: 'Lat Pulldown', setNumber: 3, weightKg: 45, reps: 12),
      ),
      const ParsedLogEntry(
        type: 'workout',
        rawText: 'lat pull down set 3 45 kg 12 reps',
        workout: ParsedWorkoutSet(exerciseName: 'lat pull down', setNumber: 3, weightKg: 45, reps: 12),
      ),
    );
    expect(w04, isNull);

    final d02 = CorpusEvaluator.evaluate(
      const BenchmarkPhrase(
        id: 'D02',
        spokenIntent: 'Lunch: 200gm cooked turdal, 150gm rice, 2 chapati',
        simulatedStt: 'lunch 200 gram cooked turdal 150 gram rice 2 chapati',
        expectedType: 'diet',
        expectedDiet: ExpectedDiet(mealSlot: 'lunch', expectedItems: ['Toor Dal (cooked)', 'Cooked White Rice', 'Home Chapati']),
      ),
      const ParsedLogEntry(
        type: 'diet',
        rawText: 'lunch 200 gram cooked turdal 150 gram rice 2 chapati',
        mealSlot: 'lunch',
        items: [
          ParsedDietItem(itemName: 'cooked turdal', quantityLabel: '200 g', kcal: 230, proteinG: 14, carbsG: 38, fatG: 2),
          ParsedDietItem(itemName: 'rice', quantityLabel: '150 g', kcal: 195, proteinG: 4, carbsG: 42, fatG: 0.5),
          ParsedDietItem(itemName: 'chapati', quantityLabel: '2 pcs', kcal: 220, proteinG: 6.4, carbsG: 40, fatG: 4),
        ],
      ),
    );
    expect(d02, isNull);
  });

  test('full 20-phrase corpus passes 20/20 via simulated Gemma adapter', () async {
    final corpusFile = File('../shared/corpus/benchmark_20_phrases.json');
    final corpus = BenchmarkCorpus.fromJsonString(await corpusFile.readAsString());
    expect(corpus.phrases.length, 20);

    final backend = DryRunCorpusLlmBackend();
    await backend.initialize(modelPath: 'dry-run');
    final service = GemmaExtractionService(backend: backend);
    final results = await service.runCorpusBenchmark(corpus);

    final passed = results.where((r) => r.passed).length;
    expect(passed, 20, reason: results.where((r) => !r.passed).map((r) => '${r.phrase.id}: ${r.failureReason}').join('; '));

    final batched = await service.runCorpusBenchmark(corpus, useBatching: true, batchSize: 5);
    expect(batched.where((r) => r.passed).length, 20);
  });

  test('parses flat workout JSON and triggers completeness retry for truncated diet items', () {
    final flat = LlmResponseParser.parse(
      '{"type":"workout","exercise_name":"Incline Dumbbell Press","set_number":"1","weight_kg":"10 kg","reps":12}',
      rawText: 'incline dumbell press set one ten kg twelve reps',
    );
    expect(flat.workout?.exerciseName, 'Incline Dumbbell Press');
    expect(flat.workout?.setNumber, 1);
    expect(flat.workout?.weightKg, 10.0);

    final incomplete = LlmResponseParser.parse(
      '{"type":"diet","meal_slot":"breakfast","items":[{"item_name":"Besan Chilla","quantity_label":"2","kcal":220,"protein_g":12,"carbs_g":28,"fat_g":6}]}',
      rawText: 'breakfast 2 besan chilla with 100 gram curd',
    );
    expect(
      LlmResponseParser.checkCompletenessError(
        rawText: 'breakfast 2 besan chilla with 100 gram curd',
        entry: incomplete,
      ),
      isNotNull,
    );

    final splitDish = LlmResponseParser.parse(
      '{"type":"diet","meal_slot":"dinner","items":[{"item_name":"Whole Egg","quantity_label":"2","kcal":140,"protein_g":12,"carbs_g":1,"fat_g":10},{"item_name":"Omelet","quantity_label":"1","kcal":140,"protein_g":12,"carbs_g":1,"fat_g":10}]}',
      rawText: 'dinner 2 whole egg omelet 3 boiled egg whites',
    );
    expect(
      LlmResponseParser.checkCompletenessError(
        rawText: 'dinner 2 whole egg omelet 3 boiled egg whites',
        entry: splitDish,
      ),
      contains('boiled egg whites'),
    );

    final novelMissing = LlmResponseParser.parse(
      '{"type":"diet","meal_slot":"dinner","items":[{"item_name":"Grilled Salmon","quantity_label":"150 g","kcal":312,"protein_g":34,"carbs_g":0,"fat_g":18},{"item_name":"Quinoa","quantity_label":"200 g","kcal":240,"protein_g":8.8,"carbs_g":42,"fat_g":3.8}]}',
      rawText: 'dinner 150g grilled salmon with 200g quinoa and 1 avocado',
    );
    expect(
      LlmResponseParser.checkCompletenessError(
        rawText: 'dinner 150g grilled salmon with 200g quinoa and 1 avocado',
        entry: novelMissing,
      ),
      contains('avocado'),
    );

    final repairPrompt = GemmaPromptBuilder.buildRepairPrompt(
      rawSttText: 'dinner 150g grilled salmon with 200g quinoa and 1 avocado',
      invalidOutput: '{"type":"diet","meal_slot":"dinner","items":[{"item_name":"Grilled Salmon","quantity_label":"150 g","kcal":312,"protein_g":34,"carbs_g":0,"fat_g":18}]}',
      parseError: 'Incomplete diet items: missing [quinoa, avocado]',
      staples: const [],
    );
    expect(repairPrompt.contains('Lat Pulldown'), isFalse);
    expect(repairPrompt.endsWith('Out:'), isTrue);
  });

  test('diet parser infers meal_slot from transcript and accepts macro aliases', () {
    const rawJson = '''
    {"items":[{"name":"Home Chapati","quantity":"2 pcs","calories":220,"protein":6.4}]}
    ''';
    final parsed = LlmResponseParser.parse(
      rawJson,
      rawText: 'lunch: 2 chapati',
    );
    expect(parsed.type, 'diet');
    expect(parsed.mealSlot, 'lunch');
    expect(parsed.items.length, 1);
    expect(parsed.items.first.itemName, 'Home Chapati');
    expect(parsed.items.first.kcal, 220);
    expect(parsed.items.first.proteinG, 6.4);
    expect(parsed.items.first.carbsG, 0);
    expect(parsed.items.first.fatG, 0);
  });
}
