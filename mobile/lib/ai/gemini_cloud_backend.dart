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
    this.timeout = const Duration(seconds: 15),
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final String Function() apiKeyProvider;
  final String modelId;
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
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 320}) async {
    final apiKey = apiKeyProvider().trim();
    if (apiKey.isEmpty) {
      throw const LlmParseException(
        'Cloud Meal Parsing is enabled, but no Gemini API key is configured in Settings.',
      );
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$modelId:generateContent',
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
    final rawBody = await response.transform(utf8.decoder).join().timeout(timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw LlmParseException(
        'Gemini Cloud API error (${response.statusCode}): ${_extractErrorMessage(rawBody)}',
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

    final text = parts
        .whereType<Map>()
        .map((p) => p['text']?.toString() ?? '')
        .join()
        .trim();

    if (text.isEmpty) {
      throw const LlmParseException('Gemini API returned empty text');
    }
    return text;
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
