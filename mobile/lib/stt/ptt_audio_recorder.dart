import 'dart:async';
import 'dart:typed_data';

import 'package:record/record.dart';

import 'local_stt_service.dart';

/// Outcome of a push-to-talk audio capture session.
enum PttCaptureStatus {
  /// Valid utterance captured into RAM (zero disk files created).
  captured,

  /// Button released faster than [PttAudioRecorder.minHoldDuration]; discarded.
  tooShort,

  /// Microphone permission denied by user/OS.
  permissionDenied,

  /// Recorder was not active when stop was requested.
  notRecording,
}

class PttCaptureResult {
  const PttCaptureResult({
    required this.status,
    this.pcm16Bytes,
    this.durationMs = 0,
    this.hitMaxDurationCap = false,
  });

  final PttCaptureStatus status;
  final Uint8List? pcm16Bytes;
  final int durationMs;
  final bool hitMaxDurationCap;
}

/// Strictly gated Push-to-Talk (PTT) microphone recorder.
///
/// Captures 16 kHz mono PCM16 strictly in RAM while held, enforces a 30s
/// safety ceiling and 350ms accidental-tap guard, and never writes audio to
/// disk.
class PttAudioRecorder {
  PttAudioRecorder({
    AudioRecorder? recorder,
    this.sampleRate = 16000,
    this.minHoldDuration = const Duration(milliseconds: 350),
    this.maxHoldDuration = const Duration(seconds: 30),
  }) : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  final int sampleRate;
  final Duration minHoldDuration;
  final Duration maxHoldDuration;

  final BytesBuilder _buffer = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _streamSub;
  Timer? _safetyCapTimer;
  DateTime? _startedAt;
  bool _isRecording = false;

  bool get isRecording => _isRecording;

  /// Starts capturing 16 kHz mono PCM16 into RAM.
  ///
  /// Returns `false` if microphone permission was denied.
  /// If [maxHoldDuration] elapses before [stopCapture] is called, [onAutoStop]
  /// is invoked with the captured audio.
  Future<bool> startCapture({
    void Function(PttCaptureResult result)? onAutoStop,
  }) async {
    if (_isRecording) return true;

    final allowed = await _recorder.hasPermission();
    if (!allowed) return false;

    _buffer.clear();
    _startedAt = DateTime.now();
    _isRecording = true;

    final stream = await _recorder.startStream(
      RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: sampleRate,
        numChannels: 1,
      ),
    );

    _streamSub = stream.listen(
      (chunk) {
        if (_isRecording) {
          _buffer.add(chunk);
        }
      },
      onError: (_) {
        // Handled cleanly on stopCapture.
      },
    );

    _safetyCapTimer?.cancel();
    _safetyCapTimer = Timer(maxHoldDuration, () async {
      if (!_isRecording) return;
      final result = await stopCapture(hitMaxDurationCap: true);
      onAutoStop?.call(result);
    });

    return true;
  }

  /// Stops recording immediately, clears the internal RAM buffer, and returns
  /// the captured PCM16 bytes (or [PttCaptureStatus.tooShort] if held briefly).
  Future<PttCaptureResult> stopCapture({bool hitMaxDurationCap = false}) async {
    if (!_isRecording) {
      return const PttCaptureResult(status: PttCaptureStatus.notRecording);
    }

    _isRecording = false;
    _safetyCapTimer?.cancel();
    _safetyCapTimer = null;

    final elapsed = _startedAt == null
        ? Duration.zero
        : DateTime.now().difference(_startedAt!);
    _startedAt = null;

    await _streamSub?.cancel();
    _streamSub = null;

    try {
      await _recorder.stop();
    } catch (_) {
      // Ignore if platform recorder already stopped.
    }

    final bytes = _buffer.takeBytes();
    final audioMs = pcm16DurationMs(bytes.length, sampleRate: sampleRate);

    if (!hitMaxDurationCap && elapsed < minHoldDuration) {
      return PttCaptureResult(
        status: PttCaptureStatus.tooShort,
        durationMs: elapsed.inMilliseconds,
      );
    }

    return PttCaptureResult(
      status: PttCaptureStatus.captured,
      pcm16Bytes: bytes,
      durationMs: audioMs > 0 ? audioMs : elapsed.inMilliseconds,
      hitMaxDurationCap: hitMaxDurationCap,
    );
  }

  Future<void> dispose() async {
    _safetyCapTimer?.cancel();
    await _streamSub?.cancel();
    _buffer.clear();
    await _recorder.dispose();
  }
}
