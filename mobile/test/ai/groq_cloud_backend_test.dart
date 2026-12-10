import 'dart:convert';
import 'dart:io';

import 'package:anjaneya_mobile/ai/gemma_engine_service.dart';
import 'package:anjaneya_mobile/ai/groq_cloud_backend.dart';
import 'package:anjaneya_mobile/ai/llm_response_parser.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubBackend implements LocalLlmBackend {
  _StubBackend({required this.ready, this.response, this.error});

  final bool ready;
  final String? response;
  final Object? error;
  int calls = 0;

  @override
  String get label => 'Stub';

  @override
  bool get isReady => ready;

  @override
  Future<void> initialize({required String modelPath}) async {}

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 600}) async {
    calls += 1;
    if (error != null) throw error!;
    return response ?? '';
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  test('GroqCloudLlmBackend sends Bearer auth, json_object format, and parses meal JSON', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    String? authHeader;
    Map<String, dynamic>? capturedBody;

    server.listen((req) async {
      authHeader = req.headers.value('authorization');
      final raw = await utf8.decoder.bind(req).join();
      capturedBody = jsonDecode(raw) as Map<String, dynamic>;

      req.response.statusCode = 200;
      req.response.headers.contentType = ContentType.json;
      req.response.write(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content':
                    '{"type":"diet","meal_slot":"lunch","items":[{"item_name":"Home Chapati","quantity_label":"2 pcs","kcal":220,"protein_g":6.4,"carbs_g":40,"fat_g":4}]}',
              },
            },
          ],
        }),
      );
      await req.response.close();
    });

    final backend = GroqCloudLlmBackend(
      apiKeyProvider: () => 'gsk_test_123',
      endpointUri: Uri.parse('http://127.0.0.1:${server.port}/chat/completions'),
    );
    addTearDown(backend.dispose);

    final rawOut = await backend.generateRaw('In: "lunch: 2 chapati"\nOut:');
    final parsed = LlmResponseParser.parse(rawOut, rawText: 'lunch: 2 chapati');

    expect(authHeader, 'Bearer gsk_test_123');
    expect(capturedBody?['model'], 'llama-3.3-70b-versatile');
    expect(
      (capturedBody?['response_format'] as Map<String, dynamic>?)?['type'],
      'json_object',
    );
    expect(parsed.type, 'diet');
    expect(parsed.mealSlot, 'lunch');
    expect(parsed.items.first.itemName, 'Home Chapati');
  });

  test('FallbackCloudLlmBackend routes to Groq primary first and falls back to Gemini on error', () async {
    final groq = _StubBackend(
      ready: true,
      error: const LlmParseException('Groq Cloud API error (429): rate limit'),
    );
    final gemini = _StubBackend(
      ready: true,
      response: '{"type":"diet","meal_slot":"lunch","items":[{"item_name":"Chapati","quantity_label":"2 pcs","kcal":220,"protein_g":6,"carbs_g":40,"fat_g":4}]}',
    );

    final router = FallbackCloudLlmBackend(primary: groq, fallback: gemini);
    final out = await router.generateRaw('lunch: 2 chapati');

    expect(groq.calls, 1);
    expect(gemini.calls, 1);
    expect(out, contains('Chapati'));
  });
}
