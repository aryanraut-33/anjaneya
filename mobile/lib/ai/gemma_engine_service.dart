import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_gemma_litertlm/flutter_gemma_litertlm.dart';

import 'benchmark_models.dart';
import 'gemma_prompt_builder.dart';
import 'llm_response_parser.dart';

/// Backend contract for running local Gemma 4 E2B (.litertlm) inference.
abstract class LocalLlmBackend {
  String get label;
  bool get isReady;
  Future<void> initialize({required String modelPath});
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 384});
  Future<void> dispose();
}

/// Live on-device Gemma 4 E2B backend backed by flutter_gemma + LiteRtLmEngine.
class FlutterGemmaLitertlmBackend implements LocalLlmBackend {
  FlutterGemmaLitertlmBackend({
    this.preferredBackend = PreferredBackend.gpu,
    this.onStreamProgress,
  });

  final PreferredBackend preferredBackend;
  final void Function(int charsGenerated)? onStreamProgress;

  InferenceModel? _model;
  PreferredBackend? _activeBackend;
  static bool _engineInitialized = false;

  @override
  String get label =>
      'Gemma 4 E2B (${(_activeBackend ?? preferredBackend).name.toUpperCase()})';

  @override
  bool get isReady => _model != null;

  @override
  Future<void> initialize({required String modelPath}) async {
    if (modelPath.startsWith('/sdcard/Download/') ||
        modelPath.startsWith('/storage/emulated/0/Download/')) {
      throw FileSystemException(
        'Android blocks native C++ access to Downloads. Tap PICK .LITERTLM or use app files dir.',
        modelPath,
      );
    }
    if (!File(modelPath).existsSync()) {
      throw FileSystemException('Model file not found or not readable', modelPath);
    }

    if (!_engineInitialized) {
      await FlutterGemma.initialize(
        inferenceEngines: const [LiteRtLmEngine()],
      );
      _engineInitialized = true;
    }

    await FlutterGemma.installModel(
      modelType: ModelType.gemma4,
      fileType: ModelFileType.litertlm,
    ).fromFile(modelPath).install();

    _model = await FlutterGemma.getActiveModel(
      maxTokens: 2048,
      preferredBackend: preferredBackend,
      // Keep speculative decoding off: mtp_drafter OpenCL stalls Moto G54 GPU and triggers ANR.
      enableSpeculativeDecoding: false,
    );
    _activeBackend = _model?.activeBackend;
  }

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 256}) async {
    final model = _model;
    if (model == null) {
      throw const LlmParseException('Model is not initialized');
    }

    final session = await model.createSession(
      temperature: 0.1,
      topK: 1,
      enableThinking: false,
      maxOutputTokens: maxOutputTokens,
    );
    try {
      await session.addQueryChunk(Message.text(text: prompt, isUser: true));
      final buffer = StringBuffer();
      await for (final chunk in session.getResponseAsync()) {
        buffer.write(chunk);
        onStreamProgress?.call(buffer.length);
        await Future<void>.delayed(Duration.zero);
      }
      final response = buffer.toString();
      if (response.trim().isEmpty) {
        throw const LlmParseException('Empty response from Gemma 4 E2B');
      }
      return response;
    } finally {
      await session.close();
    }
  }

  @override
  Future<void> dispose() async {
    await _model?.close();
    _model = null;
    _activeBackend = null;
  }
}

/// Deterministic offline dry-run backend mirroring expected Gemma 4 E2B JSON output
/// for UI walkthroughs, retry verification, and Mac/CI execution without the 2 GB file.
class DryRunCorpusLlmBackend implements LocalLlmBackend {
  bool _ready = false;

  @override
  String get label => 'Dry-Run Simulator (No .litertlm Loaded)';

  @override
  bool get isReady => _ready;

  @override
  Future<void> initialize({required String modelPath}) async {
    _ready = true;
  }

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 384}) async {
    if (prompt.contains('Return ONLY a valid JSON array')) {
      final matches = RegExp(r'^([WD]\d{2}):\s*"([^"]*)"', multiLine: true)
          .allMatches(prompt)
          .toList();
      final items = matches.map((m) {
        final obj = Map<String, dynamic>.from(_inferStructured((m.group(2) ?? '').toLowerCase()));
        obj['id'] = m.group(1);
        return obj;
      }).toList();
      return jsonEncode(items);
    }

    final match = RegExp(r'In:\s*"([^"]*)"', multiLine: true).allMatches(prompt).lastOrNull;
    final raw = (match?.group(1) ?? '').toLowerCase();
    return jsonEncode(_inferStructured(raw));
  }

  Map<String, dynamic> _inferStructured(String raw) {
    final rules = <bool Function(String), Map<String, dynamic>>{
      (s) => s.contains('incline dumbell press') || (s.contains('incline dumbbell press') && s.contains('set one')): {
        'type': 'workout',
        'workout': {'exercise_name': 'Incline Dumbbell Press', 'set_number': 1, 'weight_kg': 10.0, 'reps': 12},
      },
      (s) => s.contains('incline dumbbell press') && s.contains('12.5'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Incline Dumbbell Press', 'set_number': 2, 'weight_kg': 12.5, 'reps': 10},
      },
      (s) => s.contains('barbel bench press') || s.contains('barbell bench press'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Barbell Bench Press', 'set_number': 1, 'weight_kg': 60.0, 'reps': 8},
      },
      (s) => s.contains('lat pull down') || s.contains('lat pulldown'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Lat Pulldown', 'set_number': 3, 'weight_kg': 45.0, 'reps': 12},
      },
      (s) => s.contains('seated cable row'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Seated Cable Row', 'set_number': 2, 'weight_kg': 50.0, 'reps': 10},
      },
      (s) => s.contains('barbell back squat'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Barbell Back Squat', 'set_number': 1, 'weight_kg': 80.0, 'reps': 6},
      },
      (s) => s.contains('romanian dead lift'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Romanian Deadlift', 'set_number': 2, 'weight_kg': 70.0, 'reps': 10},
      },
      (s) => s.contains('overhead dumbell shoulder press'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Overhead Dumbbell Shoulder Press', 'set_number': 1, 'weight_kg': 15.0, 'reps': 10},
      },
      (s) => s.contains('lateral raises'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Lateral Raises', 'set_number': 3, 'weight_kg': 7.5, 'reps': 15},
      },
      (s) => s.contains('cable tricep push down'): {
        'type': 'workout',
        'workout': {'exercise_name': 'Cable Tricep Pushdown', 'set_number': 2, 'weight_kg': 25.0, 'reps': 14},
      },
      (s) => s.contains('my protein shake'): {
        'type': 'diet',
        'meal_slot': 'breakfast',
        'items': [
          {'item_name': 'My Protein Shake', 'quantity_label': '1 serving', 'kcal': 759.0, 'protein_g': 55.3, 'carbs_g': 60.2, 'fat_g': 34.4},
        ],
      },
      (s) => s.contains('turdal'): {
        'type': 'diet',
        'meal_slot': 'lunch',
        'items': [
          {'item_name': 'Toor Dal (cooked)', 'quantity_label': '200 g', 'kcal': 232.0, 'protein_g': 14.2, 'carbs_g': 38.0, 'fat_g': 2.4},
          {'item_name': 'Cooked White Rice', 'quantity_label': '150 g', 'kcal': 195.0, 'protein_g': 4.1, 'carbs_g': 42.3, 'fat_g': 0.5},
          {'item_name': 'Home Chapati', 'quantity_label': '2 pcs', 'kcal': 220.0, 'protein_g': 6.4, 'carbs_g': 40.0, 'fat_g': 4.0},
        ],
      },
      (s) => s.contains('whole egg omelet'): {
        'type': 'diet',
        'meal_slot': 'dinner',
        'items': [
          {'item_name': 'Whole Egg Omelette', 'quantity_label': '2 eggs', 'kcal': 144.0, 'protein_g': 12.6, 'carbs_g': 0.8, 'fat_g': 10.0},
          {'item_name': 'Boiled Egg Whites', 'quantity_label': '3 whites', 'kcal': 51.0, 'protein_g': 10.8, 'carbs_g': 0.6, 'fat_g': 0.3},
        ],
      },
      (s) => s.contains('60 gram oats'): {
        'type': 'diet',
        'meal_slot': 'breakfast',
        'items': [
          {'item_name': 'Rolled Oats', 'quantity_label': '60 g', 'kcal': 234.0, 'protein_g': 10.2, 'carbs_g': 39.8, 'fat_g': 4.2},
          {'item_name': 'Toned Milk', 'quantity_label': '200 ml', 'kcal': 116.0, 'protein_g': 6.0, 'carbs_g': 9.6, 'fat_g': 6.0},
          {'item_name': 'Banana', 'quantity_label': '1 medium', 'kcal': 105.0, 'protein_g': 1.3, 'carbs_g': 27.0, 'fat_g': 0.4},
        ],
      },
      (s) => s.contains('grilled chicken breast'): {
        'type': 'diet',
        'meal_slot': 'lunch',
        'items': [
          {'item_name': 'Grilled Chicken Breast', 'quantity_label': '150 g', 'kcal': 248.0, 'protein_g': 46.5, 'carbs_g': 0.0, 'fat_g': 5.4},
          {'item_name': 'Curd (Dahi)', 'quantity_label': '150 g', 'kcal': 93.0, 'protein_g': 5.3, 'carbs_g': 7.1, 'fat_g': 4.5},
          {'item_name': 'Home Chapati', 'quantity_label': '1 pc', 'kcal': 110.0, 'protein_g': 3.2, 'carbs_g': 20.0, 'fat_g': 2.0},
        ],
      },
      (s) => s.contains('panir burji'): {
        'type': 'diet',
        'meal_slot': 'snacks',
        'items': [
          {'item_name': 'Paneer Bhurji', 'quantity_label': '100 g', 'kcal': 285.0, 'protein_g': 18.0, 'carbs_g': 4.5, 'fat_g': 21.5},
          {'item_name': 'Black Coffee', 'quantity_label': '1 cup', 'kcal': 2.0, 'protein_g': 0.3, 'carbs_g': 0.0, 'fat_g': 0.0},
        ],
      },
      (s) => s.contains('besan chilla'): {
        'type': 'diet',
        'meal_slot': 'breakfast',
        'items': [
          {'item_name': 'Besan Chilla', 'quantity_label': '2 pcs', 'kcal': 270.0, 'protein_g': 14.0, 'carbs_g': 34.0, 'fat_g': 8.0},
          {'item_name': 'Curd (Dahi)', 'quantity_label': '100 g', 'kcal': 62.0, 'protein_g': 3.5, 'carbs_g': 4.7, 'fat_g': 3.0},
        ],
      },
      (s) => s.contains('rajma masala'): {
        'type': 'diet',
        'meal_slot': 'lunch',
        'items': [
          {'item_name': 'Rajma Masala', 'quantity_label': '200 g', 'kcal': 286.0, 'protein_g': 14.8, 'carbs_g': 40.0, 'fat_g': 7.5},
          {'item_name': 'Steamed Rice', 'quantity_label': '200 g', 'kcal': 260.0, 'protein_g': 5.4, 'carbs_g': 56.4, 'fat_g': 0.6},
        ],
      },
      (s) => s.contains('roasted peanuts'): {
        'type': 'diet',
        'meal_slot': 'snacks',
        'items': [
          {'item_name': 'Roasted Peanuts', 'quantity_label': '30 g', 'kcal': 176.0, 'protein_g': 7.8, 'carbs_g': 6.3, 'fat_g': 14.8},
          {'item_name': 'Apple', 'quantity_label': '1 medium', 'kcal': 95.0, 'protein_g': 0.5, 'carbs_g': 25.0, 'fat_g': 0.3},
        ],
      },
      (s) => s.contains('soya chunks curry'): {
        'type': 'diet',
        'meal_slot': 'dinner',
        'items': [
          {'item_name': 'Soya Chunks Curry', 'quantity_label': '150 g', 'kcal': 245.0, 'protein_g': 26.0, 'carbs_g': 19.0, 'fat_g': 6.5},
          {'item_name': 'Home Chapati', 'quantity_label': '2 pcs', 'kcal': 220.0, 'protein_g': 6.4, 'carbs_g': 40.0, 'fat_g': 4.0},
        ],
      },
    };

    for (final entry in rules.entries) {
      if (entry.key(raw)) return entry.value;
    }
    return {
      'type': 'diet',
      'meal_slot': 'snacks',
      'items': [
        {'item_name': raw, 'quantity_label': '1 serving', 'kcal': 150.0, 'protein_g': 8.0, 'carbs_g': 18.0, 'fat_g': 5.0},
      ],
    };
  }

  @override
  Future<void> dispose() async {
    _ready = false;
  }
}

/// Runs transcript extraction with single retry repair, batching support, and Needs Review fallback.
class GemmaExtractionService {
  GemmaExtractionService({required this.backend});

  final LocalLlmBackend backend;

  Future<({ParsedLogEntry entry, bool retried, String rawOutput})> extractSingle({
    required String rawSttText,
    required List<PersonalStaple> staples,
    bool dietOnly = false,
  }) async {
    final prompt = dietOnly
        ? GemmaPromptBuilder.buildDietOnlyPrompt(
            rawSttText: rawSttText,
            staples: staples,
          )
        : GemmaPromptBuilder.buildExtractionPrompt(
            rawSttText: rawSttText,
            staples: staples,
          );
    var rawOut = await backend.generateRaw(prompt, maxOutputTokens: 256);
    try {
      final parsed = LlmResponseParser.parse(rawOut, rawText: rawSttText);
      final missingErr = LlmResponseParser.checkCompletenessError(
        rawText: rawSttText,
        entry: parsed,
      );
      if (missingErr != null) {
        throw LlmParseException(missingErr);
      }
      return (entry: parsed, retried: false, rawOutput: rawOut);
    } on LlmParseException catch (firstErr) {
      final repairPrompt = GemmaPromptBuilder.buildRepairPrompt(
        rawSttText: rawSttText,
        invalidOutput: rawOut,
        parseError: firstErr.message,
        staples: staples,
      );
      rawOut = await backend.generateRaw(repairPrompt, maxOutputTokens: 320);
      try {
        final retriedParsed = LlmResponseParser.parse(rawOut, rawText: rawSttText);
        return (entry: retriedParsed, retried: true, rawOutput: rawOut);
      } on LlmParseException catch (secondErr) {
        return (
          entry: ParsedLogEntry.needsReview(
            rawText: rawSttText,
            reason: 'Malformed JSON after retry: ${secondErr.message}',
          ),
          retried: true,
          rawOutput: rawOut,
        );
      }
    }
  }

  Future<List<BenchmarkPhraseResult>> runCorpusBenchmark(
    BenchmarkCorpus corpus, {
    bool useBatching = false,
    int batchSize = 5,
    void Function(int done, int total, BenchmarkPhraseResult latest)? onProgress,
  }) async {
    if (!useBatching) {
      final results = <BenchmarkPhraseResult>[];
      final total = corpus.phrases.length;
      for (var i = 0; i < total; i++) {
        final phrase = corpus.phrases[i];
        final sw = Stopwatch()..start();
        final outcome = await extractSingle(
          rawSttText: phrase.simulatedStt,
          staples: corpus.staples,
        );
        sw.stop();
        final fail = CorpusEvaluator.evaluate(phrase, outcome.entry);
        final item = BenchmarkPhraseResult(
          phrase: phrase,
          latencyMs: sw.elapsedMilliseconds,
          passed: fail == null,
          retried: outcome.retried,
          rawOutput: outcome.rawOutput,
          parsed: outcome.entry,
          failureReason: fail,
        );
        results.add(item);
        developer.log('[BENCH ${item.phrase.id}] pass=${item.passed} ms=${item.latencyMs} fail=${item.failureReason} raw=${item.rawOutput}');
        onProgress?.call(i + 1, total, item);
      }
      return results;
    }

    // Batched mode: send `batchSize` phrases per session to slash prompt-prefill overhead
    final results = <BenchmarkPhraseResult>[];
    final total = corpus.phrases.length;
    for (var start = 0; start < total; start += batchSize) {
      final end = (start + batchSize < total) ? start + batchSize : total;
      final chunk = corpus.phrases.sublist(start, end);
      final sw = Stopwatch()..start();
      var parsedMap = <String, ParsedLogEntry>{};
      var rawBatchOut = '';
      try {
        final batchPrompt = GemmaPromptBuilder.buildBatchExtractionPrompt(
          entries: chunk.map((p) => (id: p.id, rawSttText: p.simulatedStt)).toList(),
          staples: corpus.staples,
        );
        rawBatchOut = await backend.generateRaw(batchPrompt, maxOutputTokens: 450);
        parsedMap = LlmResponseParser.parseBatchArray(
          rawBatchOut,
          entries: chunk.map((p) => (id: p.id, rawSttText: p.simulatedStt)).toList(),
        );
      } on LlmParseException {
        // Fall through to individual retry for missing entries
      }
      sw.stop();
      final perItemMs = (sw.elapsedMilliseconds / chunk.length).round();

      for (final phrase in chunk) {
        var entry = parsedMap[phrase.id];
        var retried = false;
        var itemRaw = rawBatchOut;
        var itemMs = perItemMs;
        if (entry == null) {
          final singleSw = Stopwatch()..start();
          final fallback = await extractSingle(
            rawSttText: phrase.simulatedStt,
            staples: corpus.staples,
          );
          singleSw.stop();
          entry = fallback.entry;
          retried = true;
          itemRaw = fallback.rawOutput;
          itemMs += singleSw.elapsedMilliseconds;
        }
        final fail = CorpusEvaluator.evaluate(phrase, entry);
        final res = BenchmarkPhraseResult(
          phrase: phrase,
          latencyMs: itemMs,
          passed: fail == null,
          retried: retried,
          rawOutput: itemRaw,
          parsed: entry,
          failureReason: fail,
        );
        results.add(res);
        onProgress?.call(results.length, total, res);
      }
    }
    return results;
  }
}
