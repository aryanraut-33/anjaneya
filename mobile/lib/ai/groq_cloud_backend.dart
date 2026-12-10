import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'gemma_engine_service.dart';
import 'llm_response_parser.dart';

/// BYOK Cloud LLM backend using Groq's OpenAI-compatible Chat Completions API
/// (`llama-3.3-70b-versatile` primary, `llama-3.1-8b-instant` fallback) with
/// strict JSON object output mode for fast meal macro extraction.
class GroqCloudLlmBackend implements LocalLlmBackend {
  GroqCloudLlmBackend({
    required this.apiKeyProvider,
    this.modelId = 'llama-3.3-70b-versatile',
    this.fallbackModelIds = const ['llama-3.1-8b-instant'],
    this.endpointUri,
    this.timeout = const Duration(seconds: 15),
    HttpClient? httpClient,
  }) : _httpClient = httpClient ?? HttpClient();

  final String Function() apiKeyProvider;
  final String modelId;
  final List<String> fallbackModelIds;
  final Uri? endpointUri;
  final Duration timeout;
  final HttpClient _httpClient;

  static final Uri _defaultEndpoint =
      Uri.parse('https://api.groq.com/openai/v1/chat/completions');

  @override
  String get label => 'Groq Cloud ($modelId)';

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
        'Cloud Meal Parsing requires a Groq or Gemini API key in Settings.',
      );
    }

    final effectiveMaxTokens = maxOutputTokens < 600 ? 600 : maxOutputTokens;
    final candidates = <String>[
      modelId,
      for (final m in fallbackModelIds)
        if (m != modelId) m,
    ];

    LlmParseException? lastError;
    for (final activeModel in candidates) {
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
        lastError = LlmParseException(
          'Groq Cloud API error (${result.statusCode}): ${result.errorMessage}',
        );
        continue;
      }
      if (result.statusCode < 200 || result.statusCode >= 300) {
        throw LlmParseException(
          'Groq Cloud API error (${result.statusCode}): ${result.errorMessage}',
        );
      }
      return result.text!;
    }

    throw lastError ??
        const LlmParseException('Groq Cloud API error: no available model.');
  }

  Future<({int statusCode, String? text, String? errorMessage})> _callModel({
    required String model,
    required String apiKey,
    required String prompt,
    required int maxOutputTokens,
  }) async {
    final uri = endpointUri ?? _defaultEndpoint;
    final request = await _httpClient.postUrl(uri).timeout(timeout);
    request.headers.contentType = ContentType.json;
    request.headers.set('Authorization', 'Bearer $apiKey');

    final body = jsonEncode({
      'model': model,
      'temperature': 0.1,
      'max_tokens': maxOutputTokens,
      'response_format': {'type': 'json_object'},
      'messages': [
        {
          'role': 'system',
          'content':
              'You extract spoken meal logs into a single strict JSON object with realistic nutrition estimates. Fix STT number homophones in quantity positions (e.g. "to"/"too" -> 2, "won" -> 1, "for" -> 4, "ate" -> 8).',
        },
        {
          'role': 'user',
          'content': prompt,
        },
      ],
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
      throw const LlmParseException('Unexpected Groq API response shape');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const LlmParseException('Groq API returned no choices');
    }

    final first = choices.first;
    final message = first is Map ? first['message'] : null;
    final content = message is Map ? message['content']?.toString().trim() : null;
    if (content == null || content.isEmpty) {
      throw const LlmParseException('Groq API returned empty content');
    }
    return (statusCode: response.statusCode, text: content, errorMessage: null);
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

/// Routes meal extraction to [primary] (Groq) when configured, falling back
/// automatically to [fallback] (Gemini) if primary is unconfigured or fails.
class FallbackCloudLlmBackend implements LocalLlmBackend {
  FallbackCloudLlmBackend({
    required this.primary,
    required this.fallback,
  });

  final LocalLlmBackend primary;
  final LocalLlmBackend fallback;

  @override
  String get label {
    if (primary.isReady) return primary.label;
    if (fallback.isReady) return fallback.label;
    return primary.label;
  }

  @override
  bool get isReady => primary.isReady || fallback.isReady;

  @override
  Future<void> initialize({required String modelPath}) async {
    await primary.initialize(modelPath: modelPath);
    await fallback.initialize(modelPath: modelPath);
  }

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 600}) async {
    if (!primary.isReady && !fallback.isReady) {
      throw const LlmParseException(
        'Cloud Meal Parsing requires a Groq or Gemini API key in Settings.',
      );
    }

    Object? primaryError;
    if (primary.isReady) {
      try {
        return await primary.generateRaw(
          prompt,
          maxOutputTokens: maxOutputTokens,
        );
      } catch (e) {
        primaryError = e;
      }
    }

    if (fallback.isReady) {
      return fallback.generateRaw(prompt, maxOutputTokens: maxOutputTokens);
    }

    throw primaryError!;
  }

  @override
  Future<void> dispose() async {
    await primary.dispose();
    await fallback.dispose();
  }
}
