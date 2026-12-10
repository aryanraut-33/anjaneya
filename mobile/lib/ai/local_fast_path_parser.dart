import '../core/database/app_database.dart';
import 'benchmark_models.dart';

enum FastPathDecision {
  /// Parsed deterministically in Dart (< 5ms) with zero LLM call.
  matched,

  /// Detected as a workout utterance that did not match the expected template;
  /// routed directly to `needs_review` so NO workout ever invokes an LLM.
  workoutNeedsReview,

  /// Complex / non-staple meal utterance; delegate to Cloud or Local LLM.
  delegateToMealLlm,
}

class FastPathResult {
  const FastPathResult._({
    required this.decision,
    this.entry,
    this.reason,
  });

  const FastPathResult.matched(ParsedLogEntry entry)
      : this._(decision: FastPathDecision.matched, entry: entry);

  const FastPathResult.workoutNeedsReview(String reason)
      : this._(decision: FastPathDecision.workoutNeedsReview, reason: reason);

  const FastPathResult.delegateToMealLlm()
      : this._(decision: FastPathDecision.delegateToMealLlm);

  final FastPathDecision decision;
  final ParsedLogEntry? entry;
  final String? reason;
}

/// Deterministic `< 5ms` offline parser for:
/// 1. **All workout sets** (strictly template-parsed, never sent to Gemma or Cloud LLM).
/// 2. **Saved Personal Staples** (exact or multiplied trigger phrases, never sent to LLM).
///
/// Only complex / non-staple meals fall through to [FastPathDecision.delegateToMealLlm].
class LocalFastPathParser {
  const LocalFastPathParser._();

  static const Map<String, int> _singleNumberWords = {
    'zero': 0,
    'one': 1,
    'first': 1,
    'two': 2,
    'second': 2,
    'three': 3,
    'third': 3,
    'four': 4,
    'fourth': 4,
    'five': 5,
    'fifth': 5,
    'six': 6,
    'sixth': 6,
    'seven': 7,
    'seventh': 7,
    'eight': 8,
    'eighth': 8,
    'nine': 9,
    'ninth': 9,
    'ten': 10,
    'eleven': 11,
    'twelve': 12,
    'thirteen': 13,
    'fourteen': 14,
    'fifteen': 15,
    'sixteen': 16,
    'seventeen': 17,
    'eighteen': 18,
    'nineteen': 19,
  };

  static const Map<String, int> _tensWords = {
    'twenty': 20,
    'thirty': 30,
    'forty': 40,
    'fifty': 50,
    'sixty': 60,
    'seventy': 70,
    'eighty': 80,
    'ninety': 90,
  };

  static const Set<String> _mealSlotTokens = {
    'breakfast',
    'lunch',
    'snacks',
    'snack',
    'dinner',
  };

  static final RegExp _workoutIntentHint = RegExp(
    r'\b(reps?|repetitions?|sets?|kg|kgs|kilo|kilos|kilograms?|lbs?|pounds?|body\s*weight|bw|bench|squat|deadlift|pulldown|pull\s+down|pushdown|push\s+down|press|curl|curls|row|rows|raises?|fly|flyes|lunge|lunges|dip|dips)\b',
    caseSensitive: false,
  );

  static FastPathResult parse(
    String rawTranscript, {
    List<PersonalStapleRecord> staples = const [],
  }) {
    final normalized = _normalizeTranscript(rawTranscript);
    if (normalized.isEmpty) {
      return const FastPathResult.workoutNeedsReview('Empty transcript');
    }

    // 1. Check Personal Staples fast-path first if phrase starts with a meal slot
    //    or directly matches a saved staple trigger phrase.
    final stapleMatch = _tryMatchPersonalStaple(
      normalized,
      staples,
      rawText: rawTranscript,
    );
    if (stapleMatch != null) {
      return FastPathResult.matched(stapleMatch);
    }

    // 2. If it clearly starts with a meal slot (and didn't match a staple),
    //    it is a complex/non-staple meal -> delegate to meal LLM.
    final firstWord = normalized.split(' ').first;
    if (_mealSlotTokens.contains(firstWord)) {
      return const FastPathResult.delegateToMealLlm();
    }

    // 3. Deterministic workout template parsing (NEVER sent to any LLM).
    final workoutMatch = _tryParseWorkout(normalized, rawText: rawTranscript);
    if (workoutMatch != null) {
      return FastPathResult.matched(workoutMatch);
    }

    // 4. If it contains clear workout keywords but missed the template,
    //    flag for manual review without invoking Gemma or Cloud API.
    if (_workoutIntentHint.hasMatch(normalized)) {
      return const FastPathResult.workoutNeedsReview(
        'Workout did not match template. Say e.g. "Bench press set 1 60 kg 8 reps".',
      );
    }

    // 5. Remaining freeform food phrases -> delegate to Meal LLM.
    return const FastPathResult.delegateToMealLlm();
  }

  /// Normalizes punctuation, units, common STT typos, and spoken number words.
  static String _normalizeTranscript(String raw) {
    var text = raw.toLowerCase().trim();
    // Replace punctuation (except decimal dots between digits) with spaces.
    text = text.replaceAll(RegExp(r'(?<!\d)[.,!?;:]+|(?<=\d)[.,!?;:]+(?!\d)'), ' ');
    text = text.replaceAll(RegExp(r'[-–—]+'), ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Normalize common gym/STT typos & units.
    text = text
        .replaceAll(RegExp(r'\bdumbell\b'), 'dumbbell')
        .replaceAll(RegExp(r'\bbarbel\b'), 'barbell')
        .replaceAll(RegExp(r'\bkilograms?\b'), 'kg')
        .replaceAll(RegExp(r'\bkilos?\b'), 'kg')
        .replaceAll(RegExp(r'\bkgs\b'), 'kg')
        .replaceAll(RegExp(r'\bpounds?\b'), 'lbs')
        .replaceAll(RegExp(r'\blb\b'), 'lbs')
        .replaceAll(RegExp(r'\brepetitions?\b'), 'reps')
        .replaceAll(RegExp(r'\brep\b'), 'reps')
        .replaceAll(RegExp(r'\bpull\s+down\b'), 'pulldown')
        .replaceAll(RegExp(r'\bpush\s+down\b'), 'pushdown')
        .replaceAll(RegExp(r'\bbody\s+weight\b'), 'bodyweight')
        .replaceAll(RegExp(r'\bbw\b'), 'bodyweight')
        .replaceAllMapped(
          RegExp(r'\b(\d+(?:\.\d+)?)(kg|lbs|reps)\b'),
          (m) => '${m.group(1)} ${m.group(2)}',
        );

    // Fix Whisper homophones in unambiguous gym slot positions:
    // - "set to" / "set too" -> "set 2", "set won" -> "set 1", "set ate" -> "set 8"
    // - "set for <weight>" -> "set 4 <weight>"
    // - "to/too/won/for/ate" right before "kg|lbs|reps"
    text = text
        .replaceAll(RegExp(r'\bset\s+(?:to|too)\b'), 'set 2')
        .replaceAll(RegExp(r'\bset\s+won\b'), 'set 1')
        .replaceAll(RegExp(r'\bset\s+ate\b'), 'set 8')
        .replaceAllMapped(
          RegExp(r'\bset\s+for\s+(?=\d|one|two|three|four|five|six|seven|eight|nine|ten|twenty|thirty|forty|fifty|sixty|seventy|eighty|ninety|hundred)'),
          (_) => 'set 4 ',
        )
        .replaceAllMapped(
          RegExp(r'\b(?:to|too)\s+(kg|lbs|reps)\b'),
          (m) => '2 ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\bwon\s+(kg|lbs|reps)\b'),
          (m) => '1 ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\bfor\s+(kg|lbs|reps)\b'),
          (m) => '4 ${m.group(1)}',
        )
        .replaceAllMapped(
          RegExp(r'\bate\s+(kg|lbs|reps)\b'),
          (m) => '8 ${m.group(1)}',
        );

    // Convert spoken number words into numeric tokens.
    text = _replaceSpokenNumbers(text);
    // Handle mixed digit + "point" + digit (e.g. "12 point 5" -> "12.5").
    text = text.replaceAllMapped(
      RegExp(r'\b(\d+)\s+point\s+(\d+)\b'),
      (m) => '${m.group(1)}.${m.group(2)}',
    );
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _replaceSpokenNumbers(String input) {
    final tokens = input.split(' ');
    final out = <String>[];
    var i = 0;

    while (i < tokens.length) {
      final t = tokens[i];
      int? val;
      var consumed = 1;

      if (_singleNumberWords.containsKey(t) &&
          i + 1 < tokens.length &&
          tokens[i + 1] == 'hundred') {
        val = _singleNumberWords[t]! * 100;
        consumed = 2;
        if (i + consumed < tokens.length && tokens[i + consumed] == 'and') {
          consumed += 1;
        }
        if (i + consumed < tokens.length &&
            _tensWords.containsKey(tokens[i + consumed])) {
          val += _tensWords[tokens[i + consumed]]!;
          consumed += 1;
          if (i + consumed < tokens.length &&
              _singleNumberWords.containsKey(tokens[i + consumed])) {
            final ones = _singleNumberWords[tokens[i + consumed]]!;
            if (ones > 0 && ones < 10) {
              val += ones;
              consumed += 1;
            }
          }
        } else if (i + consumed < tokens.length &&
            _singleNumberWords.containsKey(tokens[i + consumed])) {
          val += _singleNumberWords[tokens[i + consumed]]!;
          consumed += 1;
        }
      } else if (t == 'hundred') {
        val = 100;
      } else if (_tensWords.containsKey(t)) {
        val = _tensWords[t]!;
        if (i + 1 < tokens.length && _singleNumberWords.containsKey(tokens[i + 1])) {
          final ones = _singleNumberWords[tokens[i + 1]]!;
          if (ones > 0 && ones < 10) {
            val += ones;
            consumed = 2;
          }
        }
      } else if (_singleNumberWords.containsKey(t)) {
        val = _singleNumberWords[t]!;
      }

      if (val != null) {
        // Handle "ten point five" or "twelve and a half"
        if (i + consumed + 1 < tokens.length &&
            tokens[i + consumed] == 'point' &&
            _singleNumberWords.containsKey(tokens[i + consumed + 1])) {
          final dec = _singleNumberWords[tokens[i + consumed + 1]]!;
          out.add('$val.$dec');
          i += consumed + 2;
          continue;
        }
        if (i + consumed + 2 < tokens.length &&
            tokens[i + consumed] == 'and' &&
            tokens[i + consumed + 1] == 'a' &&
            tokens[i + consumed + 2] == 'half') {
          out.add('$val.5');
          i += consumed + 3;
          continue;
        }
        out.add('$val');
        i += consumed;
      } else {
        out.add(t);
        i += 1;
      }
    }

    return out.join(' ');
  }

  static ParsedLogEntry? _tryParseWorkout(
    String normalized, {
    required String rawText,
  }) {
    // Pattern 1: "<exercise> set <N> <weight> (kg|lbs) <reps> [reps]"
    final fullPattern = RegExp(
      r'^(.+?)\s+set\s+(\d+)\s+(?:at\s+|with\s+)?(\d+(?:\.\d+)?)\s*(kg|lbs)\s+(?:for\s+)?(\d+)(?:\s+reps?)?$',
    );
    final m1 = fullPattern.firstMatch(normalized);
    if (m1 != null) {
      return _buildWorkoutEntry(
        rawText: rawText,
        rawExercise: m1.group(1)!,
        setNumber: int.parse(m1.group(2)!),
        weightRaw: double.parse(m1.group(3)!),
        unit: m1.group(4)!,
        reps: int.parse(m1.group(5)!),
      );
    }

    // Pattern 2 (bodyweight with set): "<exercise> set <N> [bodyweight] <reps> reps"
    // or "<exercise> set <N> bodyweight <reps>"
    final bwSetPattern = RegExp(
      r'^(.+?)\s+set\s+(\d+)\s+(?:(?:at\s+|with\s+)?bodyweight\s+)?(?:for\s+)?(\d+)(?:\s+reps?)?$',
    );
    final m2 = bwSetPattern.firstMatch(normalized);
    if (m2 != null) {
      return _buildWorkoutEntry(
        rawText: rawText,
        rawExercise: m2.group(1)!,
        setNumber: int.parse(m2.group(2)!),
        weightRaw: 0,
        unit: 'kg',
        reps: int.parse(m2.group(3)!),
      );
    }

    // Pattern 2b (bodyweight without explicit set number):
    // "<exercise> bodyweight <reps> [reps]"
    final bwNoSetPattern = RegExp(
      r'^(.+?)\s+(?:at\s+|with\s+)?bodyweight\s+(?:for\s+)?(\d+)(?:\s+reps?)?$',
    );
    final m2b = bwNoSetPattern.firstMatch(normalized);
    if (m2b != null) {
      return _buildWorkoutEntry(
        rawText: rawText,
        rawExercise: m2b.group(1)!,
        setNumber: 1,
        weightRaw: 0,
        unit: 'kg',
        reps: int.parse(m2b.group(2)!),
      );
    }

    // Pattern 3 (no explicit set number): "<exercise> <weight> (kg|lbs) <reps> reps"
    final noSetPattern = RegExp(
      r'^(.+?)\s+(\d+(?:\.\d+)?)\s*(kg|lbs)\s+(?:for\s+)?(\d+)\s+reps?$',
    );
    final m3 = noSetPattern.firstMatch(normalized);
    if (m3 != null) {
      return _buildWorkoutEntry(
        rawText: rawText,
        rawExercise: m3.group(1)!,
        setNumber: 1,
        weightRaw: double.parse(m3.group(2)!),
        unit: m3.group(3)!,
        reps: int.parse(m3.group(4)!),
      );
    }

    // Pattern 4 (weight x reps): "<exercise> set <N> <weight> kg x <reps>"
    final xPattern = RegExp(
      r'^(.+?)(?:\s+set\s+(\d+))?\s+(\d+(?:\.\d+)?)\s*(kg|lbs)\s*(?:x|by|times)\s*(\d+)$',
    );
    final m4 = xPattern.firstMatch(normalized);
    if (m4 != null) {
      return _buildWorkoutEntry(
        rawText: rawText,
        rawExercise: m4.group(1)!,
        setNumber: int.tryParse(m4.group(2) ?? '') ?? 1,
        weightRaw: double.parse(m4.group(3)!),
        unit: m4.group(4)!,
        reps: int.parse(m4.group(5)!),
      );
    }

    return null;
  }

  static ParsedLogEntry? _buildWorkoutEntry({
    required String rawText,
    required String rawExercise,
    required int setNumber,
    required double weightRaw,
    required String unit,
    required int reps,
  }) {
    final cleanedName = _formatExerciseName(rawExercise);
    if (cleanedName.isEmpty || reps <= 0 || setNumber <= 0) return null;

    final weightKg = unit == 'lbs'
        ? ((weightRaw * 0.453592) * 10).roundToDouble() / 10.0
        : weightRaw;

    return ParsedLogEntry(
      type: 'workout',
      rawText: rawText,
      workout: ParsedWorkoutSet(
        exerciseName: cleanedName,
        setNumber: setNumber,
        weightKg: weightKg,
        reps: reps,
      ),
    );
  }

  static String _formatExerciseName(String raw) {
    final trimmed = raw
        .replaceAll(RegExp(r'^(did|log|logged|workout|exercise)\s+'), '')
        .trim();
    if (trimmed.isEmpty) return '';
    return trimmed
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static ParsedLogEntry? _tryMatchPersonalStaple(
    String normalized,
    List<PersonalStapleRecord> staples, {
    required String rawText,
  }) {
    if (staples.isEmpty) return null;

    var remainder = normalized;
    var mealSlot = 'snacks';

    final tokens = normalized.split(' ');
    if (tokens.isNotEmpty && _mealSlotTokens.contains(tokens.first)) {
      mealSlot = tokens.first == 'snack' ? 'snacks' : tokens.first;
      remainder = tokens.skip(1).join(' ').trim();
    } else {
      final trailingSlot = RegExp(
        r'\s+(?:for|in|at)\s+(breakfast|lunch|snacks?|dinner)$',
      ).firstMatch(remainder);
      if (trailingSlot != null) {
        final slot = trailingSlot.group(1)!;
        mealSlot = slot == 'snack' ? 'snacks' : slot;
        remainder = remainder.substring(0, trailingSlot.start).trim();
      }
    }

    // Strip polite filler prefixes like "for", "had", "ate"
    remainder = remainder
        .replaceFirst(RegExp(r'^(?:i\s+)?(?:for|had|ate|drank|took)\s+'), '')
        .trim();
    if (remainder.isEmpty) return null;

    // Optional leading quantity multiplier e.g. "2 home chapati" or "1.5 my protein shake"
    var multiplier = 1.0;
    final multMatch = RegExp(r'^(\d+(?:\.\d+)?)\s+(.+)$').firstMatch(remainder);
    final candidatePhrase =
        multMatch != null ? multMatch.group(2)!.trim() : remainder;
    if (multMatch != null) {
      multiplier = double.tryParse(multMatch.group(1)!) ?? 1.0;
    }

    String stripArticle(String s) =>
        s.replaceFirst(RegExp(r'^(?:my|the|a|an)\s+'), '').trim();

    for (final staple in staples) {
      final trigger = staple.triggerPhrase.trim().toLowerCase();
      final canonical = staple.canonicalName.trim().toLowerCase();
      if (trigger.isEmpty && canonical.isEmpty) continue;

      final keys = {
        if (trigger.isNotEmpty) trigger,
        if (trigger.isNotEmpty) stripArticle(trigger),
        if (canonical.isNotEmpty) canonical,
        if (canonical.isNotEmpty) stripArticle(canonical),
      };

      final remBare = stripArticle(remainder);
      final candBare = stripArticle(candidatePhrase);
      final exactHit = keys.contains(remainder) || keys.contains(remBare);
      final multHit = keys.contains(candidatePhrase) ||
          keys.contains(candBare) ||
          keys.any((k) => candidatePhrase == '${k}s' || candBare == '${k}s');

      if (exactHit || multHit) {
        final effectiveMult = exactHit ? 1.0 : multiplier;
        final qtyLabel = effectiveMult == 1.0
            ? '1 serving'
            : '${effectiveMult == effectiveMult.roundToDouble() ? effectiveMult.toStringAsFixed(0) : effectiveMult.toStringAsFixed(1)} × 1 serving';

        return ParsedLogEntry(
          type: 'diet',
          rawText: rawText,
          mealSlot: mealSlot,
          items: [
            ParsedDietItem(
              itemName: staple.canonicalName,
              quantityLabel: qtyLabel,
              kcal: _round1(staple.kcal * effectiveMult),
              proteinG: _round1(staple.proteinG * effectiveMult),
              carbsG: _round1(staple.carbsG * effectiveMult),
              fatG: _round1(staple.fatG * effectiveMult),
            ),
          ],
        );
      }
    }

    return null;
  }

  static double _round1(double v) => (v * 10).roundToDouble() / 10.0;

  static const String _dietUnitsPattern =
      r'(?:g|gm|gms|gram|grams|ml|l|kg|kgs|cup|cups|bowl|bowls|slice|slices|scoop|scoops|pc|pcs|piece|pieces|spoon|spoons|tbsp|tsp|glass|glasses|plate|plates|bottle|bottles|pack|packs|serving|servings|hundred)';

  /// General STT number-homophone normalizer for diet transcripts.
  ///
  /// Fixes common ASR homophones in unambiguous quantity positions across ALL
  /// foods and units without hardcoding specific dish names:
  /// - `"lunch to chapati"` -> `"lunch 2 chapati"`
  /// - `"dinner dal and too roti"` -> `"dinner dal and 2 roti"`
  /// - `"breakfast won scoop whey"` -> `"breakfast 1 scoop whey"`
  /// - `"snacks for slices bread"` -> `"snacks 4 slices bread"`
  /// - `"lunch ate grams butter"` / `"breakfast ate boiled eggs"` -> `"8 ..."`
  static String normalizeDietSpeechHomophones(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return text;

    // 1. Homophones immediately after a meal slot or clause connector
    //    (e.g. "lunch to chapati", "lunch: too eggs", "dal and to roti",
    //    "with won apple", "breakfast for boiled eggs", "snacks ate almonds").
    //    Skips English verbs/articles/meal-slots so natural phrases like
    //    "eggs for lunch" or "want to eat" are never altered.
    const slotOrConnector = r'(\b(?:breakfast|lunch|dinner|snacks?)\b[\s,:-]+|\b(?:and|with)\b\s+|,\s*)';

    text = text.replaceAllMapped(
      RegExp(
        '$slotOrConnector\\b(?:to|too)\\b(?=\\s+(?!eat\\b|have\\b|drink\\b|add\\b|log\\b|make\\b|cook\\b|be\\b|get\\b|go\\b|the\\b|a\\b|an\\b|my\\b)[a-z])',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}2',
    );

    text = text.replaceAllMapped(
      RegExp(
        '$slotOrConnector\\bwon\\b(?=\\s+[a-z])',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}1',
    );

    text = text.replaceAllMapped(
      RegExp(
        '$slotOrConnector\\bfor\\b(?=\\s+(?!breakfast\\b|lunch\\b|dinner\\b|snacks?\\b|me\\b|my\\b|the\\b|a\\b|an\\b|now\\b|today\\b)[a-z])',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}4',
    );

    text = text.replaceAllMapped(
      RegExp(
        '$slotOrConnector\\bate\\b(?=\\s+(?!\\d|a\\b|an\\b|the\\b|my\\b|some\\b|half\\b|one\\b|two\\b|three\\b|four\\b|five\\b|six\\b|seven\\b|eight\\b|nine\\b|ten\\b)[a-z])',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}8',
    );

    // 2. Homophones anywhere immediately before a measurement/quantity unit
    //    (e.g. "to hundred gram rice", "won cup milk", "for slices toast").
    text = text.replaceAllMapped(
      RegExp('\\b(?:to|too)\\s+($_dietUnitsPattern)\\b', caseSensitive: false),
      (m) => '2 ${m.group(1)}',
    );
    text = text.replaceAllMapped(
      RegExp('\\bwon\\s+($_dietUnitsPattern)\\b', caseSensitive: false),
      (m) => '1 ${m.group(1)}',
    );
    text = text.replaceAllMapped(
      RegExp('\\bfor\\s+($_dietUnitsPattern)\\b', caseSensitive: false),
      (m) => '4 ${m.group(1)}',
    );
    text = text.replaceAllMapped(
      RegExp('\\bate\\s+($_dietUnitsPattern)\\b', caseSensitive: false),
      (m) => '8 ${m.group(1)}',
    );

    return text;
  }
}
