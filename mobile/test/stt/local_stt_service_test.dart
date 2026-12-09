import 'dart:typed_data';

import 'package:anjaneya_mobile/stt/local_stt_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('pcm16BytesToFloat32', () {
    test('converts little-endian signed 16-bit PCM into normalized float32', () {
      final bd = ByteData(8)
        ..setInt16(0, 0, Endian.little)
        ..setInt16(2, 16384, Endian.little)
        ..setInt16(4, -32768, Endian.little)
        ..setInt16(6, 32767, Endian.little);

      final samples = pcm16BytesToFloat32(bd.buffer.asUint8List());
      expect(samples.length, 4);
      expect(samples[0], closeTo(0.0, 1e-6));
      expect(samples[1], closeTo(0.5, 1e-6));
      expect(samples[2], closeTo(-1.0, 1e-6));
      expect(samples[3], closeTo(32767 / 32768.0, 1e-6));
    });

    test('safely ignores trailing odd byte', () {
      final bytes = Uint8List.fromList([0, 0, 0xFF]);
      final samples = pcm16BytesToFloat32(bytes);
      expect(samples.length, 1);
      expect(samples[0], 0.0);
    });
  });

  group('pcm16DurationMs', () {
    test('computes exact millisecond duration at 16kHz mono', () {
      expect(pcm16DurationMs(32000, sampleRate: 16000), 1000);
      expect(pcm16DurationMs(80000, sampleRate: 16000), 2500);
      expect(pcm16DurationMs(0, sampleRate: 16000), 0);
    });
  });

  group('resolveSttModelFiles', () {
    test('prefers int8 files for Whisper when fp32 and int8 coexist', () {
      final resolved = resolveSttModelFiles(
        modelDir: '/tmp/sherpa-onnx-whisper-base.en',
        kind: SttModelKind.whisper,
        fileNames: const [
          'base.en-encoder.onnx',
          'base.en-encoder.int8.onnx',
          'base.en-decoder.onnx',
          'base.en-decoder.int8.onnx',
          'base.en-tokens.txt',
        ],
      );

      expect(
        resolved.encoder,
        '/tmp/sherpa-onnx-whisper-base.en/base.en-encoder.int8.onnx',
      );
      expect(
        resolved.decoder,
        '/tmp/sherpa-onnx-whisper-base.en/base.en-decoder.int8.onnx',
      );
      expect(
        resolved.tokens,
        '/tmp/sherpa-onnx-whisper-base.en/base.en-tokens.txt',
      );
    });

    test('resolves Qwen3-ASR 0.6B int8 ONNX files and tokenizer dir', () {
      final resolved = resolveSttModelFiles(
        modelDir: '/tmp/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/',
        kind: SttModelKind.qwen3Asr,
        fileNames: const [
          'conv_frontend.onnx',
          'encoder.int8.onnx',
          'decoder.int8.onnx',
        ],
        dirNames: const ['tokenizer'],
      );

      expect(
        resolved.convFrontend,
        '/tmp/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/conv_frontend.onnx',
      );
      expect(
        resolved.encoder,
        '/tmp/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/encoder.int8.onnx',
      );
      expect(
        resolved.decoder,
        '/tmp/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/decoder.int8.onnx',
      );
      expect(
        resolved.tokenizerDir,
        '/tmp/sherpa-onnx-qwen3-asr-0.6B-int8-2026-03-25/tokenizer',
      );
    });

    test('throws descriptive error when Qwen3-ASR tokenizer dir is missing', () {
      expect(
        () => resolveSttModelFiles(
          modelDir: '/tmp/incomplete-qwen3',
          kind: SttModelKind.qwen3Asr,
          fileNames: const [
            'conv_frontend.onnx',
            'encoder.int8.onnx',
            'decoder.int8.onnx',
          ],
          dirNames: const [],
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
