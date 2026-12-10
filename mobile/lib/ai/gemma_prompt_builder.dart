import 'benchmark_models.dart';

class GemmaPromptBuilder {
  const GemmaPromptBuilder._();

  static const String compactSystemRules = '''
Extract voice fitness/diet text into STRICT JSON ONLY (no markdown).
Schemas:
- Workout: {"type":"workout","workout":{"exercise_name":"<str>","set_number":<int>=1,"weight_kg":<num>=0,"reps":<int>=1}}
- Diet: {"type":"diet","meal_slot":"breakfast|lunch|dinner|snacks","items":[{"item_name":"<str>","quantity_label":"<str>","kcal":<num>,"protein_g":<num>,"carbs_g":<num>,"fat_g":<num>}]}
Rules:
1. Convert number words ("one"=1,"two"=2,"three"=3,"six"=6,"eight"=8,"ten"=10,"twelve"=12,"sixty"=60) and fix typos ("dumbell"->"Dumbbell","barbel"->"Barbell","turdal"->"Toor Dal","panir burji"->"Paneer Bhurji").
2. Keep full exercise modifiers (Romanian, Cable, Overhead, Incline, Seated).
3. For meals, extract EVERY distinct food/drink (separated by quantities, commas, "with", "in", or "and") into items[]. Keep multi-word dish names together as 1 item instead of splitting one dish into two items.

Examples:
In: "lat pull down set two 45 kg 12 reps"
Out: {"type":"workout","workout":{"exercise_name":"Lat Pulldown","set_number":2,"weight_kg":45,"reps":12}}
In: "lunch 150g chicken with 100g curd and 1 chapati"
Out: {"type":"diet","meal_slot":"lunch","items":[{"item_name":"Grilled Chicken","quantity_label":"150 g","kcal":248,"protein_g":46.5,"carbs_g":0,"fat_g":5.4},{"item_name":"Curd","quantity_label":"100 g","kcal":62,"protein_g":3.5,"carbs_g":4.7,"fat_g":3},{"item_name":"Home Chapati","quantity_label":"1 pc","kcal":110,"protein_g":3.2,"carbs_g":20,"fat_g":2}]}
''';

  static String _formatStaples(List<PersonalStaple> staples) => staples.isEmpty
      ? 'None'
      : staples.map((s) => '"${s.triggerPhrase}": ${s.definitionText}').join('\n');

  static String buildDietOnlyPrompt({
    required String rawSttText,
    required List<PersonalStaple> staples,
  }) {
    final stapleSummary = _formatStaples(staples);
    return '''
Extract voice meal text into STRICT JSON ONLY (no markdown).
Schema: {"type":"diet","meal_slot":"breakfast|lunch|dinner|snacks","items":[{"item_name":"<str>","quantity_label":"<str>","kcal":<num>,"protein_g":<num>,"carbs_g":<num>,"fat_g":<num>}]}
Rules:
1. Convert number words AND STT number homophones in quantity positions ("to"/"too"->2, "won"->1, "for"->4, "ate"->8, e.g. "lunch to chapati" -> 2 chapati) to digits, and fix food typos ("turdal"->"Toor Dal","panir burji"->"Paneer Bhurji").
2. Extract EVERY distinct food/drink into items[]. Keep multi-word dish names together as 1 item.
3. When a Personal Staple is mentioned, log ONLY ONE item with item_name set to the staple's canonical name and quantity_label set to "1 serving" (NEVER expand into sub-ingredients).
Example:
In: "lunch 150g chicken with 100g curd and 1 chapati"
Out: {"type":"diet","meal_slot":"lunch","items":[{"item_name":"Grilled Chicken","quantity_label":"150 g","kcal":248,"protein_g":46.5,"carbs_g":0,"fat_g":5.4},{"item_name":"Curd","quantity_label":"100 g","kcal":62,"protein_g":3.5,"carbs_g":4.7,"fat_g":3},{"item_name":"Home Chapati","quantity_label":"1 pc","kcal":110,"protein_g":3.2,"carbs_g":20,"fat_g":2}]}
Staples (exact macros when mentioned):
$stapleSummary

In: "$rawSttText"
Out:
'''.trim();
  }

  static String buildExtractionPrompt({
    required String rawSttText,
    required List<PersonalStaple> staples,
  }) {
    final stapleSummary = staples.isEmpty
        ? 'None'
        : staples.map((s) => '"${s.triggerPhrase}": ${s.definitionText}').join('\n');

    return '''
$compactSystemRules
Staples (exact macros when mentioned):
$stapleSummary

In: "$rawSttText"
Out:
'''.trim();
  }

  static String buildBatchExtractionPrompt({
    required List<({String id, String rawSttText})> entries,
    required List<PersonalStaple> staples,
  }) {
    final stapleSummary = staples.isEmpty
        ? 'None'
        : staples.map((s) => '"${s.triggerPhrase}": ${s.definitionText}').join('\n');
    final lines = entries.map((e) => '${e.id}: "${e.rawSttText}"').join('\n');

    return '''
$compactSystemRules
Staples:
$stapleSummary

Return ONLY a valid JSON array of objects, one per input line, in order, each adding "id":
$lines
Out:
'''.trim();
  }

  static String buildRepairPrompt({
    required String rawSttText,
    required String invalidOutput,
    required String parseError,
    required List<PersonalStaple> staples,
  }) {
    final clipped = invalidOutput.length > 400
        ? '${invalidOutput.substring(0, 400)}...'
        : invalidOutput;
    final lowerErr = parseError.toLowerCase();
    final isDietRepair = invalidOutput.contains('"diet"') ||
        lowerErr.contains('diet') ||
        lowerErr.contains('meal_slot') ||
        lowerErr.contains('items');
    final isWorkoutRepair = !isDietRepair &&
        (invalidOutput.contains('"workout"') ||
            lowerErr.contains('workout') ||
            lowerErr.contains('exercise') ||
            lowerErr.contains('reps') ||
            lowerErr.contains('weight'));

    // Keep repair scoped to the detected domain and end with In:/Out: so small models
    // do not echo examples from another domain after trailing prompt instructions.
    final String domainGuide;
    if (isDietRepair) {
      domainGuide = '''
Extract voice diet log into STRICT JSON ONLY (no markdown).
Schema: {"type":"diet","meal_slot":"breakfast|lunch|dinner|snacks","items":[{"item_name":"<str>","quantity_label":"<str>","kcal":<num>,"protein_g":<num>,"carbs_g":<num>,"fat_g":<num>}]}
Rule: Extract EVERY separate food/drink into items[]. Keep multi-word dish names together as 1 item.
Staples:
${_formatStaples(staples)}''';
    } else if (isWorkoutRepair) {
      domainGuide = '''
Extract voice workout set into STRICT JSON ONLY (no markdown).
Schema: {"type":"workout","workout":{"exercise_name":"<str>","set_number":<int>=1,"weight_kg":<num>=0,"reps":<int>=1}}
Rule: Keep full exercise modifiers and convert number words to digits.''';
    } else {
      domainGuide = '''
Extract voice fitness/diet text into STRICT JSON ONLY (no markdown).
Schemas:
- Workout: {"type":"workout","workout":{"exercise_name":"<str>","set_number":<int>=1,"weight_kg":<num>=0,"reps":<int>=1}}
- Diet: {"type":"diet","meal_slot":"breakfast|lunch|dinner|snacks","items":[{"item_name":"<str>","quantity_label":"<str>","kcal":<num>,"protein_g":<num>,"carbs_g":<num>,"fat_g":<num>}]}
Staples:
${_formatStaples(staples)}''';
    }

    return '''
$domainGuide

Fix the previous attempt ($parseError):
Previous output: $clipped

In: "$rawSttText"
Out:
'''.trim();
  }
}
