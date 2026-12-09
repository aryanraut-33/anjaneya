import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'local_stt_service.dart';

/// On-device offline STT engine backed by `sherpa_onnx` in a persistent
/// background worker [Isolate].
///
/// Keeping the [sherpa_onnx.OfflineRecognizer] resident in a worker isolate
/// avoids both UI-thread jank and repeated cold-loads between gym sets.
class SherpaOnnxSttService implements LocalSttService {
  Isolate? _isolate;
  SendPort? _workerPort;
  ReceivePort? _receivePort;
  SttModelConfig? _activeConfig;
  int _nextRequestId = 1;
  final Map<int, Completer<Map<String, Object?>>> _pending = {};

  @override
  bool get isInitialized => _workerPort != null && _activeConfig != null;

  @override
  SttModelConfig? get activeConfig => _activeConfig;

  @override
  Future<void> initialize(SttModelConfig config) async {
    if (_activeConfig == config && _workerPort != null) {
      return;
    }

    await dispose();

    final dir = Directory(config.modelDir);
    if (!await dir.exists()) {
      throw StateError(
        'STT model directory not found: ${config.modelDir}\n'
        'Push the model folder into app storage first.',
      );
    }

    final fileNames = <String>[];
    final dirNames = <String>[];
    await for (final entity in dir.list(followLinks: false)) {
      final name = entity.path.split(Platform.pathSeparator).last;
      if (entity is File) {
        fileNames.add(name);
      } else if (entity is Directory) {
        dirNames.add(name);
      }
    }

    final resolved = resolveSttModelFiles(
      modelDir: config.modelDir,
      kind: config.kind,
      fileNames: fileNames,
      dirNames: dirNames,
    );

    final receivePort = ReceivePort();
    _receivePort = receivePort;

    final readyCompleter = Completer<SendPort>();

    receivePort.listen((dynamic message) {
      if (message is SendPort && !readyCompleter.isCompleted) {
        readyCompleter.complete(message);
        return;
      }
      if (message is Map<String, Object?>) {
        final id = message['id'] as int?;
        if (id != null) {
          final completer = _pending.remove(id);
          completer?.complete(message);
        }
      }
    });

    _isolate = await Isolate.spawn(
      _sttWorkerMain,
      receivePort.sendPort,
      debugName: 'anjaneya_sherpa_onnx_worker',
    );

    _workerPort = await readyCompleter.future;

    final initResponse = await _sendCommand({
      'cmd': 'init',
      'kind': config.kind.name,
      'tokens': resolved.tokens,
      'encoder': resolved.encoder,
      'decoder': resolved.decoder,
      'convFrontend': resolved.convFrontend,
      'tokenizerDir': resolved.tokenizerDir,
      'whisperLanguage': config.whisperLanguage,
      'numThreads': config.numThreads,
    });

    final error = initResponse['error'] as String?;
    if (error != null) {
      await dispose();
      throw StateError('Failed to initialize ${config.kind.displayName}: $error');
    }

    _activeConfig = config;
  }

  @override
  Future<SttTranscriptionResult> transcribePcm16(
    Uint8List pcm16Bytes, {
    int sampleRate = 16000,
  }) async {
    final config = _activeConfig;
    if (!isInitialized || config == null) {
      throw StateError('SherpaOnnxSttService is not initialized.');
    }

    final audioDurationMs = pcm16DurationMs(
      pcm16Bytes.length,
      sampleRate: sampleRate,
    );
    if (pcm16Bytes.isEmpty) {
      return SttTranscriptionResult(
        text: '',
        latencyMs: 0,
        audioDurationMs: 0,
        modelLabel: config.kind.displayName,
      );
    }

    final transferable = TransferableTypedData.fromList([pcm16Bytes]);
    final response = await _sendCommand({
      'cmd': 'transcribe',
      'pcm16': transferable,
      'sampleRate': sampleRate,
    });

    final error = response['error'] as String?;
    if (error != null) {
      throw StateError('STT transcription error: $error');
    }

    return SttTranscriptionResult(
      text: (response['text'] as String? ?? '').trim(),
      latencyMs: response['latencyMs'] as int? ?? 0,
      audioDurationMs: audioDurationMs,
      modelLabel: config.kind.displayName,
    );
  }

  Future<Map<String, Object?>> _sendCommand(Map<String, Object?> payload) {
    final port = _workerPort;
    if (port == null) {
      return Future.error(StateError('STT worker isolate is not running.'));
    }
    final id = _nextRequestId++;
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    port.send({...payload, 'id': id});
    return completer.future;
  }

  @override
  Future<void> dispose() async {
    final port = _workerPort;
    if (port != null) {
      try {
        await _sendCommand({'cmd': 'dispose'})
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        // Best-effort cleanup before killing isolate.
      }
    }
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError(StateError('STT worker disposed'));
      }
    }
    _pending.clear();
    _receivePort?.close();
    _receivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _workerPort = null;
    _activeConfig = null;
  }
}

void _sttWorkerMain(SendPort mainPort) {
  final workerReceive = ReceivePort();
  mainPort.send(workerReceive.sendPort);

  sherpa_onnx.OfflineRecognizer? recognizer;
  var bindingsReady = false;

  workerReceive.listen((dynamic raw) {
    if (raw is! Map<String, Object?>) return;
    final id = raw['id'] as int? ?? 0;
    final cmd = raw['cmd'] as String? ?? '';

    try {
      if (cmd == 'init') {
        if (!bindingsReady) {
          sherpa_onnx.initBindings();
          bindingsReady = true;
        }
        recognizer?.free();
        recognizer = null;

        final kind = raw['kind'] as String? ?? SttModelKind.whisper.name;
        final encoder = raw['encoder'] as String;
        final decoder = raw['decoder'] as String;
        final numThreads = raw['numThreads'] as int? ?? 2;

        final sherpa_onnx.OfflineModelConfig modelConfig;
        if (kind == SttModelKind.qwen3Asr.name) {
          modelConfig = sherpa_onnx.OfflineModelConfig(
            qwen3Asr: sherpa_onnx.OfflineQwen3AsrModelConfig(
              convFrontend: raw['convFrontend'] as String,
              encoder: encoder,
              decoder: decoder,
              tokenizer: raw['tokenizerDir'] as String,
              maxTotalLen: 512,
              maxNewTokens: 128,
            ),
            tokens: '',
            numThreads: numThreads,
            debug: false,
          );
        } else {
          modelConfig = sherpa_onnx.OfflineModelConfig(
            whisper: sherpa_onnx.OfflineWhisperModelConfig(
              encoder: encoder,
              decoder: decoder,
              language: raw['whisperLanguage'] as String? ?? 'en',
              task: 'transcribe',
            ),
            tokens: raw['tokens'] as String,
            numThreads: numThreads,
            debug: false,
          );
        }

        recognizer = sherpa_onnx.OfflineRecognizer(
          sherpa_onnx.OfflineRecognizerConfig(model: modelConfig),
        );
        mainPort.send(<String, Object?>{'id': id, 'ok': true});
        return;
      }

      if (cmd == 'transcribe') {
        final active = recognizer;
        if (active == null) {
          mainPort.send(<String, Object?>{
            'id': id,
            'error': 'Recognizer not initialized',
          });
          return;
        }

        final transferable = raw['pcm16'] as TransferableTypedData;
        final sampleRate = raw['sampleRate'] as int? ?? 16000;
        final pcmBytes = transferable.materialize().asUint8List();
        final samples = pcm16BytesToFloat32(pcmBytes);

        final sw = Stopwatch()..start();
        final stream = active.createStream();
        try {
          stream.acceptWaveform(samples: samples, sampleRate: sampleRate);
          active.decode(stream);
          final result = active.getResult(stream);
          sw.stop();
          mainPort.send(<String, Object?>{
            'id': id,
            'text': result.text,
            'latencyMs': sw.elapsedMilliseconds,
          });
        } finally {
          stream.free();
        }
        return;
      }

      if (cmd == 'dispose') {
        recognizer?.free();
        recognizer = null;
        mainPort.send(<String, Object?>{'id': id, 'ok': true});
        workerReceive.close();
      }
    } catch (e) {
      mainPort.send(<String, Object?>{'id': id, 'error': e.toString()});
    }
  });
}
