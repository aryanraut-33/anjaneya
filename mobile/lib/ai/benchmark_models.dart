import 'dart:convert';

class PersonalStaple {
  const PersonalStaple({
    required this.triggerPhrase,
    required this.definitionText,
  });

  final String triggerPhrase;
  final String definitionText;

  factory PersonalStaple.fromJson(Map<String, dynamic> json) {
    return PersonalStaple(
      triggerPhrase: json['trigger_phrase'] as String,
      definitionText: json['definition_text'] as String,
    );
  }
}

class ExpectedWorkout {
  const ExpectedWorkout({
    required this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
  });

  final String exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;

  factory ExpectedWorkout.fromJson(Map<String, dynamic> json) {
    return ExpectedWorkout(
      exerciseName: json['exercise_name'] as String,
      setNumber: (json['set_number'] as num).toInt(),
      weightKg: (json['weight_kg'] as num).toDouble(),
      reps: (json['reps'] as num).toInt(),
    );
  }
}

class ExpectedDiet {
  const ExpectedDiet({
    required this.mealSlot,
    required this.expectedItems,
  });

  final String mealSlot;
  final List<String> expectedItems;

  factory ExpectedDiet.fromJson(Map<String, dynamic> json) {
    return ExpectedDiet(
      mealSlot: json['meal_slot'] as String,
      expectedItems: List<String>.from(json['expected_items'] as List),
    );
  }
}

class BenchmarkPhrase {
  const BenchmarkPhrase({
    required this.id,
    required this.spokenIntent,
    required this.simulatedStt,
    required this.expectedType,
    this.expectedWorkout,
    this.expectedDiet,
  });

  final String id;
  final String spokenIntent;
  final String simulatedStt;
  final String expectedType;
  final ExpectedWorkout? expectedWorkout;
  final ExpectedDiet? expectedDiet;

  factory BenchmarkPhrase.fromJson(Map<String, dynamic> json) {
    return BenchmarkPhrase(
      id: json['id'] as String,
      spokenIntent: json['spoken_intent'] as String,
      simulatedStt: json['simulated_stt'] as String,
      expectedType: json['expected_type'] as String,
      expectedWorkout: json['expected_workout'] == null
          ? null
          : ExpectedWorkout.fromJson(
              json['expected_workout'] as Map<String, dynamic>,
            ),
      expectedDiet: json['expected_diet'] == null
          ? null
          : ExpectedDiet.fromJson(
              json['expected_diet'] as Map<String, dynamic>,
            ),
    );
  }
}

class BenchmarkCorpus {
  const BenchmarkCorpus({
    required this.schemaVersion,
    required this.staples,
    required this.phrases,
  });

  final String schemaVersion;
  final List<PersonalStaple> staples;
  final List<BenchmarkPhrase> phrases;

  factory BenchmarkCorpus.fromJsonString(String raw) {
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final staplesJson = map['seeded_personal_staples'] as List<dynamic>;
    final phrasesJson = map['phrases'] as List<dynamic>;
    return BenchmarkCorpus(
      schemaVersion: map['schema_version'] as String,
      staples: staplesJson
          .map((e) => PersonalStaple.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      phrases: phrasesJson
          .map((e) => BenchmarkPhrase.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}

class ParsedWorkoutSet {
  const ParsedWorkoutSet({
    required this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.notes,
  });

  final String exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;
  final String? notes;
}

class ParsedDietItem {
  const ParsedDietItem({
    required this.itemName,
    required this.quantityLabel,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String itemName;
  final String quantityLabel;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
}

class ParsedLogEntry {
  const ParsedLogEntry({
    required this.type,
    required this.rawText,
    this.workout,
    this.mealSlot,
    this.items = const [],
    this.needsReview = false,
    this.reviewReason,
  });

  final String type; // workout | diet | needs_review
  final String rawText;
  final ParsedWorkoutSet? workout;
  final String? mealSlot;
  final List<ParsedDietItem> items;
  final bool needsReview;
  final String? reviewReason;

  factory ParsedLogEntry.needsReview({
    required String rawText,
    required String reason,
  }) {
    return ParsedLogEntry(
      type: 'needs_review',
      rawText: rawText,
      needsReview: true,
      reviewReason: reason,
    );
  }
}

class BenchmarkPhraseResult {
  const BenchmarkPhraseResult({
    required this.phrase,
    required this.latencyMs,
    required this.passed,
    required this.retried,
    required this.rawOutput,
    this.parsed,
    this.failureReason,
  });

  final BenchmarkPhrase phrase;
  final int latencyMs;
  final bool passed;
  final bool retried;
  final String rawOutput;
  final ParsedLogEntry? parsed;
  final String? failureReason;
}
