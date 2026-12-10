import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'local_stt_service.dart';

/// Exception thrown when a cloud STT request fails or returns an invalid payload.
class CloudSttException implements Exception {
  const CloudSttException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Encodes raw little-endian 16-bit PCM bytes into a standard RIFF/WAVE file
/// in memory (44-byte header + PCM payload) for multipart cloud STT uploads.
Uint8List encodePcm16ToWav(
  Uint8List pcm16Bytes, {
  int sampleRate = 16000,
  int numChannels = 1,
  int bitsPerSample = 16,
}) {
  final byteRate = sampleRate * numChannels * (bitsPerSample ~/ 8);
  final blockAlign = numChannels * (bitsPerSample ~/ 8);
  final dataSize = pcm16Bytes.length;
  final chunkSize = 36 + dataSize;

  final buffer = Uint8List(44 + dataSize);
  final header = ByteData.sublistView(buffer, 0, 44);

  // "RIFF"
  buffer.setRange(0, 4, const [0x52, 0x49, 0x46, 0x46]);
  header.setUint32(4, chunkSize, Endian.little);
  // "WAVE"
  buffer.setRange(8, 12, const [0x57, 0x41, 0x56, 0x45]);
  // "fmt "
  buffer.setRange(12, 16, const [0x66, 0x6D, 0x74, 0x20]);
  header.setUint32(16, 16, Endian.little); // PCM subchunk size
  header.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
  header.setUint16(22, numChannels, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, byteRate, Endian.little);
  header.setUint16(32, blockAlign, Endian.little);
  header.setUint16(34, bitsPerSample, Endian.little);
  // "data"
  buffer.setRange(36, 40, const [0x64, 0x61, 0x74, 0x61]);
  header.setUint32(40, dataSize, Endian.little);

  buffer.setRange(44, 44 + dataSize, pcm16Bytes);
  return buffer;
}

/// Builds a `multipart/form-data` payload containing text fields and a single
/// binary file part, without requiring external HTTP packages.
Uint8List buildMultipartFormData({
  required String boundary,
  required Map<String, String> fields,
  required String fileFieldName,
  required String fileName,
  required String fileContentType,
  required Uint8List fileBytes,
}) {
  final builder = BytesBuilder(copy: false);

  for (final entry in fields.entries) {
    builder.add(
      utf8.encode(
        '--$boundary\r\n'
        'Content-Disposition: form-data; name="${entry.key}"\r\n\r\n'
        '${entry.value}\r\n',
      ),
    );
  }

  builder.add(
    utf8.encode(
      '--$boundary\r\n'
      'Content-Disposition: form-data; name="$fileFieldName"; filename="$fileName"\r\n'
      'Content-Type: $fileContentType\r\n\r\n',
    ),
  );
  builder.add(fileBytes);
  builder.add(utf8.encode('\r\n--$boundary--\r\n'));

  return builder.takeBytes();
}

/// Contract for a single cloud speech-to-text HTTP provider.
abstract class CloudSttProvider {
  String get modelLabel;
  bool get isConfigured;

  Future<SttTranscriptionResult> transcribeWav(
    Uint8List wavBytes, {
    required int audioDurationMs,
  });

  Future<void> dispose();
}

/// Sarvam AI Saaras REST STT client (`POST https://api.sarvam.ai/speech-to-text`).
///
/// Zero API keys are bundled in the app; users provide their own Sarvam API key
/// in Settings (`api-subscription-key` header).
class SarvamSttClient implements CloudSttProvider {
  SarvamSttClient({
    required this.apiKeyProvider,
    this.model = 'saaras:v4',
    this.mode = 'transcribe',
    this.languageCode = 'en-IN',
    this.timeout = const Duration(seconds: 20),
    Uri? endpoint,
    HttpClient? httpClient,
  })  : endpoint = endpoint ?? Uri.parse('https://api.sarvam.ai/speech-to-text'),
        _httpClient = httpClient ?? HttpClient();

  final String Function() apiKeyProvider;
  final String model;
  final String mode;
  final String languageCode;
  final Duration timeout;
  final Uri endpoint;
  final HttpClient _httpClient;

  @override
  String get modelLabel => 'Sarvam AI ($model)';

  @override
  bool get isConfigured => apiKeyProvider().trim().isNotEmpty;

  @override
  Future<SttTranscriptionResult> transcribeWav(
    Uint8List wavBytes, {
    required int audioDurationMs,
  }) async {
    final apiKey = apiKeyProvider().trim();
    if (apiKey.isEmpty) {
      throw const CloudSttException('Sarvam AI API key is not configured.');
    }

    final sw = Stopwatch()..start();
    final boundary = '----AnjaneyaSarvam${DateTime.now().microsecondsSinceEpoch}';
    final payload = buildMultipartFormData(
      boundary: boundary,
      fields: {
        'model': model,
        'mode': mode,
        if (languageCode.isNotEmpty) 'language_code': languageCode,
      },
      fileFieldName: 'file',
      fileName: 'audio.wav',
      fileContentType: 'audio/wav',
      fileBytes: wavBytes,
    );

    final request = await _httpClient.postUrl(endpoint).timeout(timeout);
    request.headers.set('api-subscription-key', apiKey);
    request.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );
    request.contentLength = payload.length;
    request.add(payload);

    final response = await request.close().timeout(timeout);
    final rawBody =
        await response.transform(utf8.decoder).join().timeout(timeout);
    sw.stop();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudSttException(
        'Sarvam STT error (${response.statusCode}): ${_extractError(rawBody)}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(rawBody);
    if (decoded is! Map<String, dynamic>) {
      throw const CloudSttException('Unexpected Sarvam STT response shape.');
    }

    final transcript = (decoded['transcript']?.toString() ?? '').trim();
    return SttTranscriptionResult(
      text: transcript,
      latencyMs: sw.elapsedMilliseconds,
      audioDurationMs: audioDurationMs,
      modelLabel: modelLabel,
    );
  }

  @override
  Future<void> dispose() async {
    _httpClient.close(force: true);
  }
}

/// Groq Whisper Large v3 Turbo REST STT client
/// (`POST https://api.groq.com/openai/v1/audio/transcriptions`).
///
/// Zero API keys are bundled in the app; users provide their own Groq API key
/// in Settings (`Authorization: Bearer <key>`).
class GroqSttClient implements CloudSttProvider {
  GroqSttClient({
    required this.apiKeyProvider,
    this.model = 'whisper-large-v3-turbo',
    this.language = 'en',
    this.timeout = const Duration(seconds: 20),
    Uri? endpoint,
    HttpClient? httpClient,
  })  : endpoint = endpoint ??
            Uri.parse('https://api.groq.com/openai/v1/audio/transcriptions'),
        _httpClient = httpClient ?? HttpClient();

  final String Function() apiKeyProvider;
  final String model;
  final String language;
  final Duration timeout;
  final Uri endpoint;
  final HttpClient _httpClient;

  @override
  String get modelLabel => 'Groq ($model)';

  @override
  bool get isConfigured => apiKeyProvider().trim().isNotEmpty;

  @override
  Future<SttTranscriptionResult> transcribeWav(
    Uint8List wavBytes, {
    required int audioDurationMs,
  }) async {
    final apiKey = apiKeyProvider().trim();
    if (apiKey.isEmpty) {
      throw const CloudSttException('Groq API key is not configured.');
    }

    final sw = Stopwatch()..start();
    final boundary = '----AnjaneyaGroq${DateTime.now().microsecondsSinceEpoch}';
    final payload = buildMultipartFormData(
      boundary: boundary,
      fields: {
        'model': model,
        'response_format': 'json',
        'temperature': '0',
        if (language.isNotEmpty) 'language': language,
      },
      fileFieldName: 'file',
      fileName: 'audio.wav',
      fileContentType: 'audio/wav',
      fileBytes: wavBytes,
    );

    final request = await _httpClient.postUrl(endpoint).timeout(timeout);
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
    request.headers.set(
      HttpHeaders.contentTypeHeader,
      'multipart/form-data; boundary=$boundary',
    );
    request.contentLength = payload.length;
    request.add(payload);

    final response = await request.close().timeout(timeout);
    final rawBody =
        await response.transform(utf8.decoder).join().timeout(timeout);
    sw.stop();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw CloudSttException(
        'Groq STT error (${response.statusCode}): ${_extractError(rawBody)}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(rawBody);
    if (decoded is! Map<String, dynamic>) {
      throw const CloudSttException('Unexpected Groq STT response shape.');
    }

    final text = (decoded['text']?.toString() ?? '').trim();
    return SttTranscriptionResult(
      text: text,
      latencyMs: sw.elapsedMilliseconds,
      audioDurationMs: audioDurationMs,
      modelLabel: modelLabel,
    );
  }

  @override
  Future<void> dispose() async {
    _httpClient.close(force: true);
  }
}

/// Resilient multi-tier STT service:
/// 1. **Primary**: Sarvam AI Saaras (`saaras:v4`) when Sarvam BYOK key is set.
/// 2. **Fallback**: Groq `whisper-large-v3-turbo` when Sarvam is unconfigured
///    or fails (network/timeout/API error) and Groq BYOK key is set.
/// 3. **Offline Fallback**: Local Whisper Base EN (`int8`) when neither cloud
///    provider succeeds and an offline model directory is installed on-device.
class CloudFallbackSttService implements LocalSttService {
  CloudFallbackSttService({
    required this.primary,
    required this.fallback,
    this.offlineFallback,
    this.offlineConfigProvider,
  });

  final CloudSttProvider primary;
  final CloudSttProvider fallback;
  final LocalSttService? offlineFallback;
  final SttModelConfig? Function()? offlineConfigProvider;

  bool get hasCloudProvider => primary.isConfigured || fallback.isConfigured;

  String get activeEngineLabel {
    if (primary.isConfigured) return primary.modelLabel;
    if (fallback.isConfigured) return fallback.modelLabel;
    return 'Whisper Base EN (Offline)';
  }

  @override
  bool get isInitialized =>
      hasCloudProvider || (offlineFallback?.isInitialized ?? false);

  @override
  SttModelConfig? get activeConfig => offlineFallback?.activeConfig;

  @override
  Future<void> initialize(SttModelConfig config) async {
    if (offlineFallback != null) {
      await offlineFallback!.initialize(config);
    }
  }

  @override
  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  }) async {
    final audioDurationMs =
        pcm16DurationMs(pcm16Bytes.length, sampleRate: sampleRate);
    if (pcm16Bytes.isEmpty) {
      return SttTranscriptionResult(
        text: '',
        latencyMs: 0,
        audioDurationMs: 0,
        modelLabel: activeEngineLabel,
      );
    }

    final errors = <String>[];
    Uint8List? wavBytes;

    Uint8List getWav() =>
        wavBytes ??= encodePcm16ToWav(pcm16Bytes, sampleRate: sampleRate);

    // Tier 1: Primary (Sarvam AI Saaras)
    if (primary.isConfigured) {
      try {
        final result = await primary.transcribeWav(
          getWav(),
          audioDurationMs: audioDurationMs,
        );
        if (result.text.trim().isNotEmpty || !fallback.isConfigured) {
          return result;
        }
        errors.add('${primary.modelLabel}: empty transcript');
      } catch (e) {
        errors.add('${primary.modelLabel}: $e');
      }
    }

    // Tier 2: Fallback (Groq whisper-large-v3-turbo)
    if (fallback.isConfigured) {
      try {
        return await fallback.transcribeWav(
          getWav(),
          audioDurationMs: audioDurationMs,
        );
      } catch (e) {
        errors.add('${fallback.modelLabel}: $e');
      }
    }

    // Tier 3: Offline fallback (local Whisper Base EN)
    final offline = offlineFallback;
    if (offline != null) {
      if (!offline.isInitialized) {
        final config = offlineConfigProvider?.call();
        if (config != null &&
            config.modelDir.isNotEmpty &&
            Directory(config.modelDir).existsSync()) {
          await offline.initialize(config);
        }
      }
      if (offline.isInitialized) {
        return offline.transcribePcm16(pcm16Bytes, sampleRate: sampleRate);
      }
    }

    if (errors.isNotEmpty) {
      throw CloudSttException(errors.join(' · Fallback failed: '));
    }
    throw const CloudSttException(
      'No speech recognition key configured. Add a Sarvam AI or Groq API key in Settings.',
    );
  }

  @override
  Future<void> dispose() async {
    await primary.dispose();
    await fallback.dispose();
    if (offlineFallback != null) {
      await offlineFallback!.dispose();
    }
  }
}

String _extractError(String rawBody) {
  try {
    final decoded = jsonDecode(rawBody);
    if (decoded is Map) {
      final err = decoded['error'];
      if (err is Map && err['message'] != null) {
        return err['message'].toString();
      }
      if (err is String && err.isNotEmpty) return err;
      if (decoded['message'] != null) return decoded['message'].toString();
      if (decoded['detail'] != null) return decoded['detail'].toString();
    }
  } catch (_) {
    // Fallback to truncated raw body.
  }
  final trimmed = rawBody.trim();
  if (trimmed.isEmpty) return 'Empty error response';
  return trimmed.length > 140 ? '${trimmed.substring(0, 140)}...' : trimmed;
}
