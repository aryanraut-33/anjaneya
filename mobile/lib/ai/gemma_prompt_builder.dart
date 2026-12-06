import 'benchmark_models.dart';

class GemmaPromptBuilder {
  const GemmaPromptBuilder._();

  static String buildExtractionPrompt({
    required String rawSttText,
    required List<PersonalStaple> staples,
  }) {
    final stapleLines = staples.isEmpty
        ? '- None configured.'
        : staples
            .map((s) => '- "${s.triggerPhrase}": ${s.definitionText}')
            .join('\n');

    return '''
You are Anjaneya's offline fitness & Indian nutrition extractor.
Convert noisy voice transcript text into ONE strict JSON object and nothing else.

PERSONAL STAPLES (ALWAYS use exact macros below when trigger appears; scale linearly by count/servings):
$stapleLines

NORMALIZATION RULES:
- Fix ASR typos cleanly: "dumbell" -> "Dumbbell", "barbel" -> "Barbell", "turdal" -> "Toor Dal (cooked)", "panir burji" -> "Paneer Bhurji", "chapati"/"roti" -> "Home Chapati".
- If transcript logs an exercise set, return ONLY:
  {"type":"workout","workout":{"exercise_name":"<Canonical Exercise Name>","set_number":<int>=1,"weight_kg":<number>,"reps":<int>}}
- If transcript logs food/drink, return ONLY:
  {"type":"diet","meal_slot":"breakfast|lunch|dinner|snacks","items":[{"item_name":"<Clean Name>","quantity_label":"<e.g. 200 g or 2 pcs>","kcal":<number>,"protein_g":<number>,"carbs_g":<number>,"fat_g":<number>}]}
- Never emit markdown fences, explanations, or extra keys.

RAW TRANSCRIPT:
"$rawSttText"
'''.trim();
  }

  static String buildRepairPrompt({
    required String rawSttText,
    required String invalidOutput,
    required String parseError,
    required List<PersonalStaple> staples,
  }) {
    return '''
${buildExtractionPrompt(rawSttText: rawSttText, staples: staples)}

Your previous output was invalid ($parseError):
$invalidOutput

Return ONLY the fixed, valid JSON object now.
'''.trim();
  }
}
