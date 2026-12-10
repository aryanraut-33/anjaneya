import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'gemma_engine_service.dart';
import 'llm_response_parser.dart';

/// Optional BYOK (Bring-Your-Own-Key) Cloud LLM backend using Google's
/// **Gemini 3.1 Flash-Lite** REST API for complex / non-staple meal parsing.
///
/// Zero API keys are bundled in the app; users supply their own Google AI Studio
/// key in Settings if they opt into Cloud Meal Parsing.
class GeminiCloudLlmBackend implements LocalLlmBackend {
  GeminiCloudLlmBackend({
    required this.apiKeyProvider,
    this.modelId = 'gemini-3.1-flash-lite',
    this.fallbackModelIds = const [
      'gemini-3.1-flash-lite-preview',
      'gemini-2.5-flash-lite',
      'gemini-2.5-flash',
    ],
    this.timeout = const Duration(seconds: 15),
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final String Function() apiKeyProvider;
  final String modelId;
  final List<String> fallbackModelIds;
  final Duration timeout;
  final HttpClient _httpClient;

  @override
  String get label => 'Gemini Cloud ($modelId)';

  @override
  bool get isReady => apiKeyProvider().trim().isNotEmpty;

  @override
  Future<void> initialize({required String modelPath}) async {
    // Stateless HTTPS REST backend; API key is read dynamically via apiKeyProvider.
  }

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 600}) async {
    final apiKey = apiKeyProvider().trim();
    if (apiKey.isEmpty) {
      throw const LlmParseException(
        'Cloud Meal Parsing requires a Gemini API key in Settings.',
      );
    }

    final effectiveMaxTokens = maxOutputTokens < 600 ? 600 : maxOutputTokens;
    final candidatesToTry = <String>[
      modelId,
      for (final m in fallbackModelIds)
        if (m != modelId) m,
    ];

    LlmParseException? lastTransientError;
    for (final activeModel in candidatesToTry) {
      final result = await _callModel(
        model: activeModel,
        apiKey: apiKey,
        prompt: prompt,
        maxOutputTokens: effectiveMaxTokens,
      );
      if (result.statusCode == 404 ||
          result.statusCode == 429 ||
          result.statusCode == 500 ||
          result.statusCode == 502 ||
          result.statusCode == 503 ||
          result.statusCode == 504) {
        lastTransientError = LlmParseException(
          'Gemini Cloud API error (${result.statusCode}): ${result.errorMessage}',
        );
        continue;
      }
      if (result.statusCode < 200 || result.statusCode >= 300) {
        throw LlmParseException(
          'Gemini Cloud API error (${result.statusCode}): ${result.errorMessage}',
        );
      }
      return result.text!;
    }

    throw lastTransientError ??
        const LlmParseException(
          'Gemini Cloud API is temporarily busy. Please try again.',
        );
  }

  Future<({int statusCode, String? text, String? errorMessage})> _callModel({
    required String model,
    required String apiKey,
    required String prompt,
    required int maxOutputTokens,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
    );

    final request = await _httpClient.postUrl(uri).timeout(timeout);
    request.headers.contentType = ContentType.json;
    request.headers.set('x-goog-api-key', apiKey);

    final body = jsonEncode({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'maxOutputTokens': maxOutputTokens,
        'responseMimeType': 'application/json',
      },
    });
    request.write(body);

    final response = await request.close().timeout(timeout);
    final rawBody =
        await response.transform(utf8.decoder).join().timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return (
        statusCode: response.statusCode,
        text: null,
        errorMessage: _extractErrorMessage(rawBody),
      );
    }

    final decoded = jsonDecode(rawBody);
    if (decoded is! Map<String, dynamic>) {
      throw const LlmParseException('Unexpected Gemini API response shape');
    }

    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const LlmParseException('Gemini API returned no candidates');
    }

    final first = candidates.first;
    final content = first is Map ? first['content'] : null;
    final parts = content is Map ? content['parts'] : null;
    if (parts is! List || parts.isEmpty) {
      throw const LlmParseException('Gemini API returned empty content parts');
    }

    // Filter out internal reasoning parts (`thought: true`) emitted by Gemini 3.x
    // thinking models so they never corrupt the JSON payload.
    final nonThoughtParts = parts
        .whereType<Map>()
        .where((p) => p['thought'] != true)
        .map((p) => p['text']?.toString() ?? '')
        .where((s) => s.trim().isNotEmpty)
        .toList();

    final text = (nonThoughtParts.isNotEmpty
            ? nonThoughtParts.join('\n')
            : parts
                .whereType<Map>()
                .map((p) => p['text']?.toString() ?? '')
                .join('\n'))
        .trim();

    if (text.isEmpty) {
      throw const LlmParseException('Gemini API returned empty text');
    }
    return (statusCode: response.statusCode, text: text, errorMessage: null);
  }

  static String _extractErrorMessage(String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map && decoded['error'] is Map) {
        final msg = (decoded['error'] as Map)['message']?.toString();
        if (msg != null && msg.isNotEmpty) return msg;
      }
    } catch (_) {
      // Fallback to truncated raw body.
    }
    return rawBody.length > 140 ? '${rawBody.substring(0, 140)}...' : rawBody;
  }

  @override
  Future<void> dispose() async {
    _httpClient.close(force: true);
  }
}
