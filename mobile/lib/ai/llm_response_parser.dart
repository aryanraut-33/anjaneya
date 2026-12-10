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

    return parseMap(decoded, rawText: rawText);
  }

  static Map<String, ParsedLogEntry> parseBatchArray(
    String rawResponse, {
    required List<({String id, String rawSttText})> entries,
  }) {
    final slice = _extractJsonArray(rawResponse);
    final dynamic decoded;
    try {
      decoded = jsonDecode(slice);
    } on FormatException catch (e) {
      throw LlmParseException('Invalid batch JSON array: ${e.message}');
    }
    if (decoded is! List) {
      throw const LlmParseException('Batch output must be a JSON array');
    }

    final byId = <String, ParsedLogEntry>{};
    for (var i = 0; i < decoded.length; i++) {
      final item = decoded[i];
      if (item is! Map<String, dynamic>) continue;
      final id = (item['id'] as String?)?.trim() ??
          (i < entries.length ? entries[i].id : '');
      final rawMatch = entries.where((e) => e.id == id).firstOrNull;
      final rawText = rawMatch?.rawSttText ?? '';
      if (id.isNotEmpty) {
        try {
          byId[id] = parseMap(item, rawText: rawText);
        } on LlmParseException {
          // Leave missing so caller can retry/fallback cleanly.
        }
      }
    }
    return byId;
  }

  static ParsedLogEntry parseMap(
    Map<String, dynamic> decoded, {
    required String rawText,
  }) {
    var type = (decoded['type'] as String?)?.trim().toLowerCase();
    type ??= (decoded.containsKey('workout') ||
            decoded.containsKey('exercise_name') ||
            decoded.containsKey('exercise'))
        ? 'workout'
        : ((decoded.containsKey('items') || decoded.containsKey('meal_slot'))
            ? 'diet'
            : null);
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
    final nested = decoded['workout'] ?? decoded['data'] ?? decoded['set'];
    final Map<String, dynamic> w;
    if (nested is Map<String, dynamic>) {
      w = nested;
    } else if (decoded.containsKey('exercise_name') ||
        decoded.containsKey('exercise')) {
      w = decoded;
    } else {
      throw const LlmParseException('Missing "workout" object');
    }
    final name =
        ((w['exercise_name'] ?? w['exercise'] ?? w['name']) as String?)?.trim() ??
            '';
    final setNum = _parseFlexibleNum(w['set_number'] ?? w['set'])?.toInt();
    final weightKg =
        _parseFlexibleNum(w['weight_kg'] ?? w['weight'])?.toDouble();
    final reps = _parseFlexibleNum(w['reps'])?.toInt();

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
    var slot = (decoded['meal_slot'] as String?)?.trim().toLowerCase() ?? '';
    if (slot == 'snack') slot = 'snacks';
    if (!validSlots.contains(slot)) {
      slot = _inferMealSlot(rawText);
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
      final name =
          ((entry['item_name'] ?? entry['name'] ?? entry['food']) as String?)
                  ?.trim() ??
              '';
      final qty =
          ((entry['quantity_label'] ?? entry['quantity'] ?? entry['serving'])
                      as String?)
                  ?.trim() ??
              '1 serving';
      final kcal = _readNonNegativeNum(
        entry['kcal'] ?? entry['calories'] ?? entry['energy_kcal'],
        'kcal',
      );
      final p = _readOptionalNonNegativeNum(
        entry['protein_g'] ?? entry['protein'],
      );
      final c = _readOptionalNonNegativeNum(
        entry['carbs_g'] ?? entry['carbs'] ?? entry['carbohydrates_g'],
      );
      final f = _readOptionalNonNegativeNum(
        entry['fat_g'] ?? entry['fat'] ?? entry['fats_g'],
      );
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

  static String _inferMealSlot(String rawText) {
    final lower = rawText.toLowerCase();
    if (RegExp(r'\bbreakfast\b').hasMatch(lower)) return 'breakfast';
    if (RegExp(r'\blunch\b').hasMatch(lower)) return 'lunch';
    if (RegExp(r'\bdinner\b').hasMatch(lower)) return 'dinner';
    return 'snacks';
  }

  static double _readOptionalNonNegativeNum(Object? raw) {
    if (raw == null) return 0.0;
    final val = _parseFlexibleNum(raw)?.toDouble();
    if (val == null || !val.isFinite || val < 0) return 0.0;
    return val;
  }

  static num? _parseFlexibleNum(Object? raw) {
    if (raw is num) return raw;
    if (raw is String) {
      final m = RegExp(r'-?\d+(?:\.\d+)?').firstMatch(raw.trim());
      if (m != null) return num.tryParse(m.group(0)!);
    }
    return null;
  }

  static const Set<String> _clauseNoiseWords = {
    'breakfast', 'lunch', 'dinner', 'snacks', 'snack',
    'g', 'gm', 'gms', 'gram', 'grams', 'ml', 'l', 'kg', 'kgs',
    'pc', 'pcs', 'piece', 'pieces', 'cup', 'cups', 'bowl', 'bowls',
    'slice', 'slices', 'scoop', 'scoops', 'plate', 'serving', 'servings',
    'tbsp', 'tsp', 'in', 'with', 'and', 'of', 'a', 'an', 'the', 'cooked',
  };

  /// Splits a spoken diet transcript into distinct quantified/connector food clauses.
  static List<({String label, List<String> tokens})> _extractFoodClauses(
    String rawText,
  ) {
    final normalized = rawText
        .toLowerCase()
        .replaceAll(',', '|')
        .replaceAll(RegExp(r'\b(?:with|and)\b'), '|')
        .replaceAllMapped(RegExp(r'(?=\b\d+(?:\.\d+)?\b)'), (_) => '|');

    final clauses = <({String label, List<String> tokens})>[];
    for (final segment in normalized.split('|')) {
      final rawWords = segment
          .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
          .split(RegExp(r'\s+'))
          .where((w) =>
              w.isNotEmpty &&
              !_clauseNoiseWords.contains(w) &&
              !RegExp(r'^\d+(?:\.\d+)?$').hasMatch(w))
          .toList();
      if (rawWords.isEmpty) continue;
      final tokens = CorpusEvaluator.normTokens(rawWords.join(' '));
      if (tokens.isEmpty) continue;
      clauses.add((label: rawWords.join(' '), tokens: tokens));
    }
    return clauses;
  }

  /// Checks whether any spoken food/drink clause in [rawText] lacks a distinct item in [entry].
  static String? checkCompletenessError({
    required String rawText,
    required ParsedLogEntry entry,
  }) {
    if (entry.type != 'diet') return null;
    final clauses = _extractFoodClauses(rawText);
    if (clauses.length < 2) return null;

    final itemTokenLists =
        entry.items.map((i) => CorpusEvaluator.normTokens(i.itemName)).toList();

    // Score every (clause, item) pair so 1-to-1 greedy assignment catches both
    // omitted trailing foods and falsely split single dishes (e.g. "Whole Egg" + "Omelet").
    final pairs = <({int clauseIdx, int itemIdx, int score})>[];
    for (var c = 0; c < clauses.length; c++) {
      for (var i = 0; i < itemTokenLists.length; i++) {
        final overlap = CorpusEvaluator.tokenOverlapCount(
          clauses[c].tokens,
          itemTokenLists[i],
        );
        if (overlap > 0) {
          pairs.add((clauseIdx: c, itemIdx: i, score: overlap));
        }
      }
    }
    pairs.sort((a, b) => b.score.compareTo(a.score));

    final matchedClauses = <int>{};
    final usedItems = <int>{};
    for (final p in pairs) {
      if (matchedClauses.contains(p.clauseIdx) || usedItems.contains(p.itemIdx)) {
        continue;
      }
      matchedClauses.add(p.clauseIdx);
      usedItems.add(p.itemIdx);
    }

    final missing = <String>[];
    for (var c = 0; c < clauses.length; c++) {
      if (!matchedClauses.contains(c)) {
        missing.add(clauses[c].label);
      }
    }
    if (missing.isEmpty) return null;

    final gotNames = entry.items.map((i) => i.itemName).join(', ');
    return 'Incomplete diet items: missing [${missing.join(', ')}] in [$gotNames]. '
        'Do NOT split one dish into multiple items; extract EVERY food/drink into items[].';
  }

  static double _readNonNegativeNum(Object? raw, String field) {
    final val = _parseFlexibleNum(raw)?.toDouble();
    if (val == null || !val.isFinite || val < 0) {
      throw LlmParseException('Invalid $field: $raw');
    }
    return val;
  }

  static String _stripFences(String input) {
    var trimmed = input.trim();
    if (trimmed.startsWith('```')) {
      trimmed = trimmed
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    return trimmed;
  }

  static String _extractJsonObject(String input) {
    final trimmed = _stripFences(input);
    final start = trimmed.indexOf('{');
    final end = trimmed.lastIndexOf('}');
    if (start == -1 || end == -1 || end < start) {
      throw const LlmParseException('No JSON object delimiters found');
    }
    return trimmed.substring(start, end + 1);
  }

  static String _extractJsonArray(String input) {
    final trimmed = _stripFences(input);
    final start = trimmed.indexOf('[');
    final end = trimmed.lastIndexOf(']');
    if (start == -1 || end == -1 || end < start) {
      throw const LlmParseException('No JSON array delimiters found');
    }
    return trimmed.substring(start, end + 1);
  }
}

class CorpusEvaluator {
  const CorpusEvaluator._();

  static final Map<String, String> _phoneticMap = {
    'turdal': 'toor dal',
    'toordal': 'toor dal',
    'toor': 'toor',
    'dal': 'dal',
    'panir': 'paneer',
    'burji': 'bhurji',
    'omelet': 'omelette',
    'dumbell': 'dumbbell',
    'barbel': 'barbell',
    'roti': 'chapati',
    'chappati': 'chapati',
    'chapatis': 'chapati',
    'dahi': 'curd',
    'yogurt': 'curd',
  };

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

  static bool _tokensFuzzyEqual(String a, String b) =>
      a == b ||
      a.contains(b) ||
      b.contains(a) ||
      (a.length >= 4 && _levenshtein(a, b) <= 1);

  static int tokenOverlapCount(List<String> expectedTokens, List<String> actualTokens) {
    var count = 0;
    for (final et in expectedTokens) {
      if (actualTokens.any((at) => _tokensFuzzyEqual(et, at))) {
        count++;
      }
    }
    return count;
  }

  /// Tolerates casing, disjoint/joined words, minor typos, and phonetic Indian/gym variants.
  static bool _nameMatches(String expected, String actual) {
    final eTokens = normTokens(expected);
    final aTokens = normTokens(actual);
    if (eTokens.isEmpty || aTokens.isEmpty) return false;

    final eCompact = eTokens.join();
    final aCompact = aTokens.join();
    if (aCompact == eCompact ||
        aCompact.contains(eCompact) ||
        eCompact.contains(aCompact)) {
      return true;
    }

    final matchedTokens = tokenOverlapCount(eTokens, aTokens);
    final threshold = eTokens.length <= 2 ? 1 : (eTokens.length * 0.6).ceil();
    return matchedTokens >= threshold;
  }

  static List<String> normTokens(String s) {
    final rawTokens = s
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty && t != 'cooked' && t != 'home' && t != 'staple' && t != 'dahi');
    final expanded = <String>[];
    for (final tok in rawTokens) {
      final mapped = _phoneticMap[tok] ?? tok;
      expanded.addAll(mapped.split(' '));
    }
    return expanded;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (j) => j);
    for (var i = 1; i <= a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = [
          curr[j - 1] + 1,
          prev[j] + 1,
          prev[j - 1] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      prev = curr;
    }
    return prev[b.length];
  }
}
