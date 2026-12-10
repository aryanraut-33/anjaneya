import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anjaneya_mobile/stt/cloud_stt_service.dart';
import 'package:anjaneya_mobile/stt/local_stt_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCloudProvider implements CloudSttProvider {
  _FakeCloudProvider({
    required this.modelLabel,
    required this.isConfigured,
    this.transcript = '',
    this.error,
  });

  @override
  final String modelLabel;

  @override
  final bool isConfigured;

  final String transcript;
  final Object? error;
  int calls = 0;

  @override
  Future<SttTranscriptionResult> transcribeWav(
    Uint8List wavBytes, {
    required int audioDurationMs,
  }) async {
    calls++;
    if (error != null) throw error!;
    return SttTranscriptionResult(
      text: transcript,
      latencyMs: 120,
      audioDurationMs: audioDurationMs,
      modelLabel: modelLabel,
    );
  }

  @override
  Future<void> dispose() async {}
}

class _FakeOfflineStt implements LocalSttService {
  _FakeOfflineStt({this.transcript = 'offline fallback transcript'});

  final String transcript;
  bool initialized = true;
  int calls = 0;

  @override
  bool get isInitialized => initialized;

  @override
  SttModelConfig? get activeConfig => null;

  @override
  Future<void> initialize(SttModelConfig config) async {
    initialized = true;
  }

  @override
  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  }) async {
    calls++;
    return SttTranscriptionResult(
      text: transcript,
      latencyMs: 300,
      audioDurationMs: pcm16DurationMs(pcm16Bytes.length, sampleRate: sampleRate),
      modelLabel: 'Whisper Base EN (int8)',
    );
  }

  @override
  Future<void> dispose() async {
    initialized = false;
  }
}

void main() {
  group('encodePcm16ToWav', () {
    test('writes valid RIFF/WAVE 16kHz mono PCM16 header and payload', () {
      final pcm = Uint8List.fromList([0x01, 0x02, 0x03, 0x04]);
      final wav = encodePcm16ToWav(pcm, sampleRate: 16000);

      expect(wav.length, 44 + 4);
      expect(ascii.decode(wav.sublist(0, 4)), 'RIFF');
      expect(ascii.decode(wav.sublist(8, 12)), 'WAVE');
      expect(ascii.decode(wav.sublist(12, 16)), 'fmt ');
      expect(ascii.decode(wav.sublist(36, 40)), 'data');

      final bd = ByteData.sublistView(wav, 0, 44);
      expect(bd.getUint32(4, Endian.little), 36 + 4);
      expect(bd.getUint16(20, Endian.little), 1); // PCM
      expect(bd.getUint16(22, Endian.little), 1); // Mono
      expect(bd.getUint32(24, Endian.little), 16000);
      expect(bd.getUint32(28, Endian.little), 32000); // ByteRate
      expect(bd.getUint16(34, Endian.little), 16); // BitsPerSample
      expect(bd.getUint32(40, Endian.little), 4); // DataSize
      expect(wav.sublist(44), pcm);
    });
  });

  group('SarvamSttClient & GroqSttClient HTTP contracts', () {
    test('SarvamSttClient sends api-subscription-key and parses transcript',
        () async {
      String? receivedKey;
      String? receivedContentType;
      String? receivedBody;

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);

      server.listen((req) async {
        receivedKey = req.headers.value('api-subscription-key');
        receivedContentType = req.headers.value(HttpHeaders.contentTypeHeader);
        final bytes = await req.fold<List<int>>([], (a, b) => a..addAll(b));
        receivedBody = utf8.decode(bytes, allowMalformed: true);
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({
            'transcript': 'Bench press set 2 60 kg 8 reps',
            'language_code': 'en-IN',
          }));
        await req.response.close();
      });

      final client = SarvamSttClient(
        apiKeyProvider: () => 'test-sarvam-key',
        endpoint: Uri.parse('http://127.0.0.1:${server.port}/speech-to-text'),
      );
      addTearDown(client.dispose);

      final wav = encodePcm16ToWav(Uint8List(320));
      final result = await client.transcribeWav(wav, audioDurationMs: 10);

      expect(receivedKey, 'test-sarvam-key');
      expect(receivedContentType, startsWith('multipart/form-data; boundary='));
      expect(receivedBody, contains('name="model"\r\n\r\nsaaras:v4'));
      expect(receivedBody, contains('name="mode"\r\n\r\ntranscribe'));
      expect(receivedBody, contains('name="language_code"\r\n\r\nen-IN'));
      expect(receivedBody, contains('filename="audio.wav"'));
      expect(result.text, 'Bench press set 2 60 kg 8 reps');
      expect(result.modelLabel, 'Sarvam AI (saaras:v4)');
    });

    test('GroqSttClient sends Bearer auth and parses text', () async {
      String? receivedAuth;
      String? receivedBody;

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);

      server.listen((req) async {
        receivedAuth = req.headers.value(HttpHeaders.authorizationHeader);
        final bytes = await req.fold<List<int>>([], (a, b) => a..addAll(b));
        receivedBody = utf8.decode(bytes, allowMalformed: true);
        req.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'text': 'Breakfast 2 besan chilla with curd'}));
        await req.response.close();
      });

      final client = GroqSttClient(
        apiKeyProvider: () => 'gsk_test_key',
        endpoint: Uri.parse(
          'http://127.0.0.1:${server.port}/openai/v1/audio/transcriptions',
        ),
      );
      addTearDown(client.dispose);

      final wav = encodePcm16ToWav(Uint8List(320));
      final result = await client.transcribeWav(wav, audioDurationMs: 10);

      expect(receivedAuth, 'Bearer gsk_test_key');
      expect(receivedBody, contains('whisper-large-v3-turbo'));
      expect(receivedBody, contains('filename="audio.wav"'));
      expect(result.text, 'Breakfast 2 besan chilla with curd');
      expect(result.modelLabel, 'Groq (whisper-large-v3-turbo)');
    });
  });

  group('CloudFallbackSttService routing', () {
    final samplePcm = Uint8List(3200);

    test('uses Sarvam primary when configured and succeeds', () async {
      final sarvam = _FakeCloudProvider(
        modelLabel: 'Sarvam AI (saaras:v4)',
        isConfigured: true,
        transcript: 'Lat pulldown set 3 45 kg 12 reps',
      );
      final groq = _FakeCloudProvider(
        modelLabel: 'Groq (whisper-large-v3-turbo)',
        isConfigured: true,
        transcript: 'should not be called',
      );
      final offline = _FakeOfflineStt();

      final service = CloudFallbackSttService(
        primary: sarvam,
        fallback: groq,
        offlineFallback: offline,
      );

      final result = await service.transcribePcm16(samplePcm);
      expect(result.text, 'Lat pulldown set 3 45 kg 12 reps');
      expect(result.modelLabel, 'Sarvam AI (saaras:v4)');
      expect(sarvam.calls, 1);
      expect(groq.calls, 0);
      expect(offline.calls, 0);
    });

    test('falls back to Groq whisper-large-v3-turbo when Sarvam fails',
        () async {
      final sarvam = _FakeCloudProvider(
        modelLabel: 'Sarvam AI (saaras:v4)',
        isConfigured: true,
        error: const CloudSttException('Sarvam 503', statusCode: 503),
      );
      final groq = _FakeCloudProvider(
        modelLabel: 'Groq (whisper-large-v3-turbo)',
        isConfigured: true,
        transcript: 'Seated cable row set 2 50 kg 10 reps',
      );
      final offline = _FakeOfflineStt();

      final service = CloudFallbackSttService(
        primary: sarvam,
        fallback: groq,
        offlineFallback: offline,
      );

      final result = await service.transcribePcm16(samplePcm);
      expect(result.text, 'Seated cable row set 2 50 kg 10 reps');
      expect(result.modelLabel, 'Groq (whisper-large-v3-turbo)');
      expect(sarvam.calls, 1);
      expect(groq.calls, 1);
      expect(offline.calls, 0);
    });

    test('falls back to offline Whisper when both cloud providers fail',
        () async {
      final sarvam = _FakeCloudProvider(
        modelLabel: 'Sarvam AI (saaras:v4)',
        isConfigured: true,
        error: const SocketException('No internet'),
      );
      final groq = _FakeCloudProvider(
        modelLabel: 'Groq (whisper-large-v3-turbo)',
        isConfigured: true,
        error: const SocketException('No internet'),
      );
      final offline = _FakeOfflineStt(transcript: 'Bench press set 1 60 kg 8 reps');

      final service = CloudFallbackSttService(
        primary: sarvam,
        fallback: groq,
        offlineFallback: offline,
      );

      final result = await service.transcribePcm16(samplePcm);
      expect(result.text, 'Bench press set 1 60 kg 8 reps');
      expect(result.modelLabel, 'Whisper Base EN (int8)');
      expect(sarvam.calls, 1);
      expect(groq.calls, 1);
      expect(offline.calls, 1);
    });
  });
}
