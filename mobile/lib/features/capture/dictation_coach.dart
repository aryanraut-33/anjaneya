/// Lightweight dictation coaching helpers for [LogAndRestScreen]:
/// 1. Rotating idle template examples (weighted, bodyweight, staple, custom meal)
/// 2. Live while-holding structure cues
/// 3. Context-aware rewrite hints when a spoken phrase fails to parse
class DictationExample {
  const DictationExample({
    required this.label,
    required this.sample,
  });

  final String label;
  final String sample;
}

class DictationCoach {
  const DictationCoach._();

  /// Idle examples cycled on the Log screen so users absorb every template
  /// passively without extra UI chrome.
  static const List<DictationExample> examples = [
    DictationExample(
      label: 'WORKOUT',
      sample: '"Bench press set 1, 60 kg, 8 reps"',
    ),
    DictationExample(
      label: 'BODYWEIGHT',
      sample: '"Squat set 2, bodyweight, 25 reps"',
    ),
    DictationExample(
      label: 'STAPLE',
      sample: '"Breakfast, my protein shake"',
    ),
    DictationExample(
      label: 'MEAL',
      sample: '"Lunch, 2 chapati and 150 g paneer"',
    ),
  ];

  static final RegExp _setPattern = RegExp(
    r'\bset\s*(\d+|one|two|three|four|five|six|seven|eight|nine|ten)\b',
    caseSensitive: false,
  );

  static final RegExp _repsPattern = RegExp(
    r'\b(\d+|one|two|three|four|five|six|seven|eight|nine|ten|twelve|fifteen|twenty)\s*reps?\b|\breps?\s*\d+\b',
    caseSensitive: false,
  );

  static final RegExp _weightOrBodyweightPattern = RegExp(
    r'\b(\d+(\.\d+)?\s*(kg|kgs|kilo|kilos|lb|lbs|pound|pounds)|body\s*weight|bw)\b',
    caseSensitive: false,
  );

  static final RegExp _workoutHintPattern = RegExp(
    r'\b(set|reps?|kg|kgs|lb|lbs|body\s*weight|bench|press|squat|deadlift|curl|row|pull\s*up|push\s*up|dip|lunge|plank|fly|raise|extension|crunch|leg|chest|back|shoulder|bicep|tricep|lat|calf|rdl|ohp)\b',
    caseSensitive: false,
  );

  static final RegExp _mealSlotPattern = RegExp(
    r'\b(breakfast|lunch|dinner|snacks?)\b',
    caseSensitive: false,
  );

  static final RegExp _foodHintPattern = RegExp(
    r'\b(breakfast|lunch|dinner|snacks?|chapati|roti|paratha|rice|dal|paneer|chicken|eggs?|oats|milk|shake|protein|whey|banana|apple|bread|toast|curd|yogurt|dosa|idli|poha|upma|salad|bowl|plate|cup|slice|scoop|gram|grams|ml|ate|had|eat)\b',
    caseSensitive: false,
  );

  /// Produces a targeted 1-line rewrite hint explaining what was missing from
  /// [transcript] so the user learns the exact template on the spot.
  static String suggestFix(String? transcript) {
    final raw = (transcript ?? '').trim();
    if (raw.isEmpty) {
      return 'Nothing heard — try "Bench press set 1 60 kg 8 reps" or "Lunch 2 chapati"';
    }

    final words = raw.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length < 2) {
      return 'Too short — try "Bench press set 1 60 kg 8 reps" or "Lunch 2 chapati"';
    }

    final hasMealSlot = _mealSlotPattern.hasMatch(raw);
    final looksLikeWorkout = _workoutHintPattern.hasMatch(raw);
    final looksLikeMeal = hasMealSlot || _foodHintPattern.hasMatch(raw);

    if (looksLikeWorkout && !hasMealSlot) {
      if (!_setPattern.hasMatch(raw)) {
        return 'Missing set number — try "Bench press set 1 60 kg 8 reps"';
      }
      if (!_weightOrBodyweightPattern.hasMatch(raw)) {
        return 'Add weight or "bodyweight" — try "Squat set 1 bodyweight 20 reps"';
      }
      if (!_repsPattern.hasMatch(raw)) {
        return 'Add reps at the end — try "Bench press set 1 60 kg 8 reps"';
      }
      return 'Follow order: "[Exercise] set 1 60 kg 8 reps"';
    }

    if (looksLikeMeal) {
      if (!hasMealSlot) {
        return 'Start with meal time — try "Lunch 2 chapati and 150 g paneer"';
      }
      return 'Say food & quantity — try "Breakfast 3 eggs and 2 toast"';
    }

    return 'Try "Bench press set 1 60 kg 8 reps" or "Lunch 2 chapati"';
  }
}
