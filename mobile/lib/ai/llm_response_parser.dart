import 'dart:convert';

import 'benchmark_models.dart';

class LlmParseException implements Exception {
  const LlmParseException(this.message);
  final String message;

  @override
  String toString() => 'LlmParseException: $message';
}

class LlmResponseParser {
  const LlmResponseParser._();

  static const Set<String> validSlots = {
    'breakfast',
    'lunch',
    'dinner',
    'snacks',
  };

  /// Extracts a JSON object from raw LLM output (stripping markdown fences/prose)
  /// and validates required fields for either `workout` or `diet`.
  static ParsedLogEntry parse(String rawResponse, {required String rawText}) {
    final jsonSlice = _extractJsonObject(rawResponse);
    final dynamic decoded;
    try {
      decoded = jsonDecode(jsonSlice);
    } on FormatException catch (e) {
      throw LlmParseException('Invalid JSON syntax: ${e.message}');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const LlmParseException('Top-level JSON must be an object');
    }

    final type = (decoded['type'] as String?)?.trim().toLowerCase();
    if (type == 'workout') {
      return _parseWorkout(decoded, rawText: rawText);
    }
    if (type == 'diet') {
      return _parseDiet(decoded, rawText: rawText);
    }
    throw LlmParseException('Unsupported or missing "type": $type');
  }

  static ParsedLogEntry _parseWorkout(
    Map<String, dynamic> decoded, {
    required String rawText,
  }) {
    final w = decoded['workout'];
    if (w is! Map<String, dynamic>) {
      throw const LlmParseException('Missing "workout" object');
    }
    final name = (w['exercise_name'] as String?)?.trim() ?? '';
    final setNum = (w['set_number'] as num?)?.toInt();
    final weightKg = (w['weight_kg'] as num?)?.toDouble();
    final reps = (w['reps'] as num?)?.toInt();

    if (name.isEmpty) {
      throw const LlmParseException('Empty exercise_name');
    }
    if (setNum == null || setNum < 1) {
      throw LlmParseException('Invalid set_number: $setNum');
    }
    if (weightKg == null || !weightKg.isFinite || weightKg < 0) {
      throw LlmParseException('Invalid weight_kg: $weightKg');
    }
    if (reps == null || reps < 1) {
      throw LlmParseException('Invalid reps: $reps');
    }

    return ParsedLogEntry(
      type: 'workout',
      rawText: rawText,
      workout: ParsedWorkoutSet(
        exerciseName: name,
        setNumber: setNum,
        weightKg: weightKg,
        reps: reps,
        notes: (w['notes'] as String?)?.trim(),
      ),
    );
  }

  static ParsedLogEntry _parseDiet(
    Map<String, dynamic> decoded, {
    required String rawText,
  }) {
    final slot = (decoded['meal_slot'] as String?)?.trim().toLowerCase() ?? '';
    if (!validSlots.contains(slot)) {
      throw LlmParseException('Invalid meal_slot: "$slot"');
    }
    final rawItems = decoded['items'];
    if (rawItems is! List || rawItems.isEmpty) {
      throw const LlmParseException('Diet entry requires non-empty "items"');
    }

    final parsedItems = <ParsedDietItem>[];
    for (final entry in rawItems) {
      if (entry is! Map<String, dynamic>) {
        throw const LlmParseException('Each diet item must be a JSON object');
      }
      final name = (entry['item_name'] as String?)?.trim() ?? '';
      final qty = (entry['quantity_label'] as String?)?.trim() ?? '1 serving';
      final kcal = _readNonNegativeNum(entry['kcal'], 'kcal');
      final p = _readNonNegativeNum(entry['protein_g'], 'protein_g');
      final c = _readNonNegativeNum(entry['carbs_g'], 'carbs_g');
      final f = _readNonNegativeNum(entry['fat_g'], 'fat_g');
      if (name.isEmpty) {
        throw const LlmParseException('Diet item_name cannot be empty');
      }
      parsedItems.add(
        ParsedDietItem(
          itemName: name,
          quantityLabel: qty.isEmpty ? '1 serving' : qty,
          kcal: kcal,
          proteinG: p,
          carbsG: c,
          fatG: f,
        ),
      );
    }

    return ParsedLogEntry(
      type: 'diet',
      rawText: rawText,
      mealSlot: slot,
      items: parsedItems,
    );
  }

  static double _readNonNegativeNum(Object? raw, String field) {
    if (raw is! num || !raw.toDouble().isFinite || raw.toDouble() < 0) {
      throw LlmParseException('Invalid $field: $raw');
    }
    return raw.toDouble();
  }

  static String _extractJsonObject(String input) {
    var trimmed = input.trim();
    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start == -1 || end == -1 || end < start) {
      throw const LlmParseException('No JSON object delimiters found');
    }
    return trimmed.substring(start, end + 1);
  }
}

class CorpusEvaluator {
  const CorpusEvaluator._();

  static String? evaluate(BenchmarkPhrase expected, ParsedLogEntry actual) {
    if (actual.needsReview) {
      return actual.reviewReason ?? 'Fell back to Needs Review';
    }
    if (actual.type != expected.expectedType) {
      return 'Expected type=${expected.expectedType}, got ${actual.type}';
    }

    if (expected.expectedType == 'workout') {
      final exp = expected.expectedWorkout!;
      final act = actual.workout;
      if (act == null) return 'Missing parsed workout';
      if (!_nameMatches(exp.exerciseName, act.exerciseName)) {
        return 'Exercise mismatch: expected "${exp.exerciseName}", got "${act.exerciseName}"';
      }
      if (act.setNumber != exp.setNumber) {
        return 'Set number mismatch: expected ${exp.setNumber}, got ${act.setNumber}';
      }
      if ((act.weightKg - exp.weightKg).abs() > 0.05) {
        return 'Weight mismatch: expected ${exp.weightKg}, got ${act.weightKg}';
      }
      if (act.reps != exp.reps) {
        return 'Reps mismatch: expected ${exp.reps}, got ${act.reps}';
      }
      return null;
    }

    final expDiet = expected.expectedDiet!;
    if (actual.mealSlot != expDiet.mealSlot) {
      return 'Meal slot mismatch: expected ${expDiet.mealSlot}, got ${actual.mealSlot}';
    }
    final actualNames = actual.items.map((i) => i.itemName).toList();
    for (final expItem in expDiet.expectedItems) {
      final matched = actualNames.any((a) => _nameMatches(expItem, a));
      if (!matched) {
        return 'Missing expected diet item "$expItem" in $actualNames';
      }
    }
    return null;
  }

  static bool _nameMatches(String expected, String actual) {
    final eTokens = _normTokens(expected);
    final aTokens = _normTokens(actual);
    if (eTokens.isEmpty || aTokens.isEmpty) return false;
    final eNorm = eTokens.join(' ');
    final aNorm = aTokens.join(' ');
    if (aNorm.contains(eNorm) || eNorm.contains(aNorm)) return true;
    final overlap = eTokens.where(aTokens.contains).length;
    return overlap >= (eTokens.length == 1 ? 1 : (eTokens.length * 0.6).ceil());
  }

  static List<String> _normTokens(String s) {
    return s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && t != 'cooked' && t != 'home' && t != 'staple')
        .toList();
  }
}
