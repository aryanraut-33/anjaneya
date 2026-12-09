import 'dart:typed_data';

/// Supported offline acoustic model families behind [LocalSttService].
enum SttModelKind {
  /// Primary offline model: OpenAI Whisper Base EN (int8 ONNX via sherpa_onnx).
  whisper,

  /// Experimental open-weights candidate: Qwen3-ASR 0.6B (int8 ONNX via sherpa_onnx).
  qwen3Asr,
}

extension SttModelKindLabel on SttModelKind {
  String get displayName => switch (this) {
        SttModelKind.whisper => 'Whisper Base EN (int8)',
        SttModelKind.qwen3Asr => 'Qwen3-ASR 0.6B (int8)',
      };
}

/// Configuration for initializing an on-device offline STT recognizer.
class SttModelConfig {
  const SttModelConfig({
    required this.kind,
    required this.modelDir,
    this.numThreads = 2,
    this.whisperLanguage = 'en',
  });

  static const String whisperSubdir = 'stt/sherpa-onnx-whisper-base.en';
  static const String qwen3AsrSubdir =
      'stt/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25';

  static const String defaultWhisperDir =
      '/data/user/0/dev.anjaneya.anjaneya_mobile/files/$whisperSubdir';

  static const String defaultQwen3AsrDir =
      '/data/user/0/dev.anjaneya.anjaneya_mobile/files/$qwen3AsrSubdir';

  final SttModelKind kind;
  final String modelDir;
  final int numThreads;
  final String whisperLanguage;

  @override
  bool operator ==(Object other) =>
      other is SttModelConfig &&
      other.kind == kind &&
      other.modelDir == modelDir &&
      other.numThreads == numThreads &&
      other.whisperLanguage == whisperLanguage;

  @override
  int get hashCode =>
      Object.hash(kind, modelDir, numThreads, whisperLanguage);
}

/// Resolved ONNX model asset paths inside a local model directory.
class ResolvedSttModelFiles {
  const ResolvedSttModelFiles({
    required this.encoder,
    required this.decoder,
    this.tokens = '',
    this.convFrontend,
    this.tokenizerDir,
  });

  final String encoder;
  final String decoder;
  final String tokens;
  final String? convFrontend;
  final String? tokenizerDir;
}

/// Result of a single offline speech-to-text decode.
class SttTranscriptionResult {
  const SttTranscriptionResult({
    required this.text,
    required this.latencyMs,
    required this.audioDurationMs,
    required this.modelLabel,
  });

  final String text;
  final int latencyMs;
  final int audioDurationMs;
  final String modelLabel;

  bool get isEmpty => text.trim().isEmpty;
}

/// Abstract contract for 100% offline speech-to-text inference.
abstract class LocalSttService {
  bool get isInitialized;
  SttModelConfig? get activeConfig;

  Future<void> initialize(SttModelConfig config);

  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  });

  Future<void> dispose();
}

/// Converts little-endian signed 16-bit PCM bytes into normalized [-1.0, 1.0]
/// float32 samples expected by sherpa-onnx.
Float32List pcm16BytesToFloat32(Uint8List pcm16Bytes) {
  final sampleCount = pcm16Bytes.length ~/ 2;
  final samples = Float32List(sampleCount);
  final data = ByteData.sublistView(pcm16Bytes, 0, sampleCount * 2);
  for (var i = 0; i < sampleCount; i++) {
    final int16 = data.getInt16(i * 2, Endian.little);
    samples[i] = int16 / 32768.0;
  }
  return samples;
}

/// Computes audio duration in milliseconds for 16-bit mono PCM bytes.
int pcm16DurationMs(int byteLength, {int sampleRate = 16000}) {
  if (byteLength <= 0 || sampleRate <= 0) return 0;
  final sampleCount = byteLength ~/ 2;
  return (sampleCount * 1000) ~/ sampleRate;
}

/// Resolves required ONNX filenames from a directory listing for either
/// Whisper Base or Qwen3-ASR 0.6B, preferring int8 quantized files when
/// multiple precisions coexist.
ResolvedSttModelFiles resolveSttModelFiles({
  required String modelDir,
  required SttModelKind kind,
  required List<String> fileNames,
  List<String> dirNames = const [],
}) {
  final normalizedDir =
      modelDir.endsWith('/') ? modelDir.substring(0, modelDir.length - 1) : modelDir;

  String? pick(bool Function(String lower) matcher) {
    final matches = fileNames.where((f) => matcher(f.toLowerCase())).toList()
      ..sort((a, b) {
        final aInt8 = a.toLowerCase().contains('int8') ? 0 : 1;
        final bInt8 = b.toLowerCase().contains('int8') ? 0 : 1;
        if (aInt8 != bInt8) return aInt8.compareTo(bInt8);
        return a.compareTo(b);
      });
    if (matches.isEmpty) return null;
    return '$normalizedDir/${matches.first}';
  }

  if (kind == SttModelKind.qwen3Asr) {
    final convFrontend =
        pick((f) => f.contains('conv_frontend') && f.endsWith('.onnx'));
    final encoder = pick((f) => f.contains('encoder') && f.endsWith('.onnx'));
    final decoder = pick((f) => f.contains('decoder') && f.endsWith('.onnx'));
    final hasTokenizerDir =
        dirNames.any((d) => d.toLowerCase() == 'tokenizer');

    final missing = <String>[
      if (convFrontend == null) 'conv_frontend.onnx',
      if (encoder == null) 'encoder.int8.onnx',
      if (decoder == null) 'decoder.int8.onnx',
      if (!hasTokenizerDir) 'tokenizer/',
    ];
    if (missing.isNotEmpty) {
      throw StateError(
        'Incomplete Qwen3-ASR model in $modelDir. Missing: ${missing.join(', ')}',
      );
    }

    return ResolvedSttModelFiles(
      convFrontend: convFrontend,
      encoder: encoder!,
      decoder: decoder!,
      tokenizerDir: '$normalizedDir/tokenizer',
    );
  }

  // Whisper
  final tokens = pick((f) => f.endsWith('tokens.txt'));
  final encoder = pick((f) => f.contains('encoder') && f.endsWith('.onnx'));
  final decoder = pick((f) => f.contains('decoder') && f.endsWith('.onnx'));
  final missing = <String>[
    if (tokens == null) '*-tokens.txt',
    if (encoder == null) '*-encoder.int8.onnx',
    if (decoder == null) '*-decoder.int8.onnx',
  ];
  if (missing.isNotEmpty) {
    throw StateError(
      'Incomplete Whisper model in $modelDir. Missing: ${missing.join(', ')}',
    );
  }

  return ResolvedSttModelFiles(
    tokens: tokens!,
    encoder: encoder!,
    decoder: decoder!,
  );
}
