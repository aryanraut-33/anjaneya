import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../ai/benchmark_models.dart';
import '../../ai/gemma_engine_service.dart';
import '../../ai/llm_response_parser.dart';
import '../../stt/local_stt_service.dart';
import '../../stt/ptt_audio_recorder.dart';
import '../../stt/sherpa_onnx_stt_service.dart';

class _SpokenTrialRecord {
  const _SpokenTrialRecord({
    required this.phraseId,
    required this.expectedType,
    required this.promptText,
    required this.transcript,
    required this.sttLatencyMs,
    required this.audioDurationMs,
    required this.modelLabel,
    this.gemmaPassed,
    this.gemmaLatencyMs,
    this.gemmaDetail,
  });

  final String phraseId;
  final String expectedType;
  final String promptText;
  final String transcript;
  final int sttLatencyMs;
  final int audioDurationMs;
  final String modelLabel;
  final bool? gemmaPassed;
  final int? gemmaLatencyMs;
  final String? gemmaDetail;
}

/// Interactive offline Push-to-Talk STT + Gemma 4 E2B end-to-end spike tab
/// for validating Gate 3A on Moto G54 5G in Airplane Mode.
class SpokenSttSpikeTab extends StatefulWidget {
  const SpokenSttSpikeTab({
    super.key,
    required this.corpus,
    required this.litertlmModelPath,
    required this.useGpuBackend,
  });

  final BenchmarkCorpus? corpus;
  final String litertlmModelPath;
  final bool useGpuBackend;

  @override
  State<SpokenSttSpikeTab> createState() => _SpokenSttSpikeTabState();
}

class _SpokenSttSpikeTabState extends State<SpokenSttSpikeTab> {
  static const Color _bgCanvas = Color(0xFF0B0B0C);
  static const Color _bgSurface = Color(0xFF141416);
  static const Color _bgElevated = Color(0xFF1D1C1B);
  static const Color _border = Color(0xFF2A2826);
  static const Color _chalk = Color(0xFFF5F4F0);
  static const Color _silver = Color(0xFFA3A3A8);
  static const Color _gold = Color(0xFFD4AF7A);
  static const Color _goldBg = Color(0xFF231D15);

  final SherpaOnnxSttService _sttService = SherpaOnnxSttService();
  final PttAudioRecorder _recorder = PttAudioRecorder();

  SttModelKind _selectedKind = SttModelKind.whisper;
  bool _initializingStt = false;
  bool _isHoldingMic = false;
  bool _isTranscribing = false;
  bool _isRunningGemma = false;
  bool _autoRunGemma = false;

  int? _sttLoadMs;
  int _phraseIndex = 0;
  int _recordingSeconds = 0;
  Timer? _recordingTick;

  String? _statusNote;
  String? _lastTranscript;
  int? _lastSttLatencyMs;
  int? _lastAudioMs;

  final List<_SpokenTrialRecord> _trials = [];

  String? _supportBaseDir;

  String get _activeModelDir {
    final subdir = _selectedKind == SttModelKind.whisper
        ? SttModelConfig.whisperSubdir
        : SttModelConfig.qwen3AsrSubdir;
    if (_supportBaseDir != null) {
      return '$_supportBaseDir/$subdir';
    }
    return _selectedKind == SttModelKind.whisper
        ? SttModelConfig.defaultWhisperDir
        : SttModelConfig.defaultQwen3AsrDir;
  }

  @override
  void initState() {
    super.initState();
    _resolveSupportDir();
  }

  Future<void> _resolveSupportDir() async {
    try {
      final dir = await getApplicationSupportDirectory();
      if (!mounted) return;
      setState(() => _supportBaseDir = dir.path);
    } catch (_) {
      // Keep default path in headless widget tests.
    }
  }

  Future<void> _importModelFilesFromDownloads() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
      );
      if (picked == null || picked.files.isEmpty) return;

      final targetDir = Directory(_activeModelDir);
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      var copiedCount = 0;
      for (final file in picked.files) {
        final srcPath = file.path;
        if (srcPath == null) continue;
        final fileName = file.name;
        await File(srcPath).copy('${targetDir.path}/$fileName');
        copiedCount += 1;
      }

      if (!mounted) return;
      setState(() {
        _statusNote = 'Imported $copiedCount file(s) into app storage. Loading model...';
      });
      await _initStt();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusNote = 'Import error: $e';
      });
    }
  }

  BenchmarkPhrase? get _currentPhrase {
    final phrases = widget.corpus?.phrases;
    if (phrases == null || phrases.isEmpty) return null;
    return phrases[_phraseIndex.clamp(0, phrases.length - 1)];
  }

  @override
  void dispose() {
    _recordingTick?.cancel();
    _recorder.dispose();
    _sttService.dispose();
    super.dispose();
  }

  Future<void> _initStt() async {
    setState(() {
      _initializingStt = true;
      _statusNote = 'Loading ${_selectedKind.displayName} into worker isolate...';
    });

    final sw = Stopwatch()..start();
    try {
      await _sttService.initialize(
        SttModelConfig(
          kind: _selectedKind,
          modelDir: _activeModelDir,
          numThreads: 2,
        ),
      );
      sw.stop();
      if (!mounted) return;
      setState(() {
        _sttLoadMs = sw.elapsedMilliseconds;
        _statusNote =
            '${_selectedKind.displayName} ready (${sw.elapsedMilliseconds} ms cold load)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusNote = 'STT init error: $e';
      });
    } finally {
      if (mounted) {
        setState(() => _initializingStt = false);
      }
    }
  }

  Future<void> _onMicDown() async {
    if (_isHoldingMic || _isTranscribing || _initializingStt) return;

    if (!_sttService.isInitialized) {
      await _initStt();
      if (!_sttService.isInitialized) return;
    }

    HapticFeedback.mediumImpact();
    final started = await _recorder.startCapture(
      onAutoStop: (result) {
        if (!mounted) return;
        _handleCaptureResult(result);
      },
    );

    if (!started) {
      if (!mounted) return;
      setState(() {
        _statusNote = 'Microphone permission denied. Grant RECORD_AUDIO in Android settings.';
      });
      return;
    }

    _recordingTick?.cancel();
    setState(() {
      _isHoldingMic = true;
      _recordingSeconds = 0;
      _statusNote = 'Listening offline (16 kHz PCM in RAM)...';
    });

    _recordingTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_isHoldingMic) return;
      setState(() => _recordingSeconds += 1);
    });
  }

  Future<void> _onMicUp() async {
    if (!_isHoldingMic) return;
    _recordingTick?.cancel();
    setState(() => _isHoldingMic = false);

    final result = await _recorder.stopCapture();
    await _handleCaptureResult(result);
  }

  Future<void> _handleCaptureResult(PttCaptureResult capture) async {
    _recordingTick?.cancel();
    if (!mounted) return;

    if (capture.status == PttCaptureStatus.tooShort) {
      setState(() {
        _isHoldingMic = false;
        _statusNote = 'Held too briefly (${capture.durationMs} ms). Hold while speaking.';
      });
      return;
    }

    final bytes = capture.pcm16Bytes;
    if (capture.status != PttCaptureStatus.captured || bytes == null || bytes.isEmpty) {
      setState(() {
        _isHoldingMic = false;
        _statusNote = 'No audio captured — hold the mic button while speaking.';
      });
      return;
    }

    setState(() {
      _isHoldingMic = false;
      _isTranscribing = true;
      _statusNote = capture.hitMaxDurationCap
          ? '30s cap reached — transcribing offline...'
          : 'Transcribing offline (${capture.durationMs} ms audio)...';
    });

    try {
      final sttResult = await _sttService.transcribePcm16(bytes);
      if (!mounted) return;

      HapticFeedback.lightImpact();

      if (sttResult.isEmpty) {
        setState(() {
          _isTranscribing = false;
          _statusNote = 'No speech detected (${sttResult.latencyMs} ms). Hold & try again.';
        });
        return;
      }

      setState(() {
        _lastTranscript = sttResult.text;
        _lastSttLatencyMs = sttResult.latencyMs;
        _lastAudioMs = sttResult.audioDurationMs;
        _isTranscribing = false;
        _statusNote =
            'Transcribed in ${sttResult.latencyMs} ms (${sttResult.modelLabel})';
      });

      if (_autoRunGemma) {
        await _evaluateLastTranscriptWithGemma();
      } else {
        _recordTrialOnly(sttResult);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isTranscribing = false;
        _statusNote = 'STT error: $e';
      });
    }
  }

  void _recordTrialOnly(SttTranscriptionResult sttResult) {
    final phrase = _currentPhrase;
    final record = _SpokenTrialRecord(
      phraseId: phrase?.id ?? 'FREE',
      expectedType: phrase?.expectedType ?? 'free',
      promptText: phrase?.simulatedStt ?? '(free dictation)',
      transcript: sttResult.text,
      sttLatencyMs: sttResult.latencyMs,
      audioDurationMs: sttResult.audioDurationMs,
      modelLabel: sttResult.modelLabel,
    );
    setState(() {
      _trials.insert(0, record);
    });
  }

  Future<void> _evaluateLastTranscriptWithGemma() async {
    final transcript = _lastTranscript;
    final corpus = widget.corpus;
    final phrase = _currentPhrase;
    if (transcript == null || transcript.isEmpty || corpus == null) return;

    setState(() {
      _isRunningGemma = true;
      _statusNote = 'Running Gemma 4 E2B on live spoken transcript...';
    });

    final backend = FlutterGemmaLitertlmBackend(
      preferredBackend:
          widget.useGpuBackend ? PreferredBackend.gpu : PreferredBackend.cpu,
    );
    final sw = Stopwatch()..start();
    try {
      await backend.initialize(modelPath: widget.litertlmModelPath);
      final service = GemmaExtractionService(backend: backend);
      final out = await service.extractSingle(
        rawSttText: transcript,
        staples: corpus.staples,
      );
      sw.stop();

      String? failure;
      bool passed = true;
      if (phrase != null) {
        failure = CorpusEvaluator.evaluate(phrase, out.entry);
        passed = failure == null;
      }

      final detail = passed
          ? '${out.entry.type.toUpperCase()} • ${out.entry.workout != null ? "${out.entry.workout!.exerciseName} S${out.entry.workout!.setNumber} ${out.entry.workout!.weightKg}kg×${out.entry.workout!.reps}" : "${out.entry.mealSlot} (${out.entry.items.length} items)"}'
          : failure;

      if (!mounted) return;
      setState(() {
        _trials.insert(
          0,
          _SpokenTrialRecord(
            phraseId: phrase?.id ?? 'FREE',
            expectedType: phrase?.expectedType ?? out.entry.type,
            promptText: phrase?.simulatedStt ?? '(free dictation)',
            transcript: transcript,
            sttLatencyMs: _lastSttLatencyMs ?? 0,
            audioDurationMs: _lastAudioMs ?? 0,
            modelLabel: _selectedKind.displayName,
            gemmaPassed: passed,
            gemmaLatencyMs: sw.elapsedMilliseconds,
            gemmaDetail: detail,
          ),
        );
        _statusNote = passed
            ? 'E2E PASS • STT ${_lastSttLatencyMs}ms + Gemma ${sw.elapsedMilliseconds}ms'
            : 'E2E FAIL • $failure';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusNote = 'Gemma evaluation error: $e';
      });
    } finally {
      await backend.dispose();
      if (mounted) {
        setState(() => _isRunningGemma = false);
      }
    }
  }

  int _medianSttMs() {
    if (_trials.isEmpty) return 0;
    final sorted = _trials.map((t) => t.sttLatencyMs).toList()..sort();
    return sorted[sorted.length ~/ 2];
  }

  @override
  Widget build(BuildContext context) {
    final phrases = widget.corpus?.phrases ?? const <BenchmarkPhrase>[];
    final current = _currentPhrase;
    final gemmaChecked = _trials.where((t) => t.gemmaPassed != null).toList();
    final gemmaPassed = gemmaChecked.where((t) => t.gemmaPassed == true).length;
    final medianMs = _medianSttMs();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Model Selector & Init Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _bgSurface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'OFFLINE STT ENGINE (SHERPA-ONNX)',
                style: TextStyle(color: _silver, fontSize: 11, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Whisper Base'),
                      selected: _selectedKind == SttModelKind.whisper,
                      selectedColor: _goldBg,
                      labelStyle: TextStyle(
                        color: _selectedKind == SttModelKind.whisper
                            ? _gold
                            : _silver,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: _initializingStt
                          ? null
                          : (_) => setState(
                                () => _selectedKind = SttModelKind.whisper,
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('Qwen3-ASR 0.6B'),
                      selected: _selectedKind == SttModelKind.qwen3Asr,
                      selectedColor: _goldBg,
                      labelStyle: TextStyle(
                        color: _selectedKind == SttModelKind.qwen3Asr
                            ? _gold
                            : _silver,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: _initializingStt
                          ? null
                          : (_) => setState(
                                () => _selectedKind = SttModelKind.qwen3Asr,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _activeModelDir,
                style: const TextStyle(
                  color: _silver,
                  fontFamily: 'monospace',
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _initializingStt ? null : _importModelFilesFromDownloads,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _chalk,
                        side: const BorderSide(color: _border),
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('PICK FILES'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _initializingStt ? null : _initStt,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _gold,
                        side: const BorderSide(color: _gold),
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        _initializingStt
                            ? 'LOADING...'
                            : _sttService.isInitialized &&
                                    _sttService.activeConfig?.kind == _selectedKind
                                ? 'RELOAD (${_sttLoadMs ?? 0}ms)'
                                : 'LOAD MODEL',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Auto-run Gemma 4 E2B after each utterance',
                      style: TextStyle(color: _chalk, fontSize: 12),
                    ),
                  ),
                  Switch.adaptive(
                    value: _autoRunGemma,
                    activeThumbColor: _gold,
                    onChanged: _isRunningGemma
                        ? null
                        : (v) => setState(() => _autoRunGemma = v),
                  ),
                ],
              ),
              if (_statusNote != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _goldBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _gold.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    _statusNote!,
                    style: const TextStyle(color: _gold, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 12),

        // 2. Guided 20-Phrase Prompt Selector
        if (current != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _bgElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'PHRASE ${current.id} (${_phraseIndex + 1}/${phrases.length}) • ${current.expectedType.toUpperCase()}',
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left, color: _chalk),
                          onPressed: _phraseIndex > 0
                              ? () => setState(() => _phraseIndex -= 1)
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, color: _chalk),
                          onPressed: _phraseIndex < phrases.length - 1
                              ? () => setState(() => _phraseIndex += 1)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '"${current.simulatedStt}"',
                  style: const TextStyle(
                    color: _chalk,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 20),

        // 3. Centre Tap-and-Hold Mic Puck
        Center(
          child: Column(
            children: [
              Listener(
                onPointerDown: (_) => _onMicDown(),
                onPointerUp: (_) => _onMicUp(),
                onPointerCancel: (_) => _onMicUp(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  width: _isHoldingMic ? 116 : 104,
                  height: _isHoldingMic ? 116 : 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isHoldingMic ? _chalk : _gold,
                    border: Border.all(
                      color: _gold.withValues(alpha: 0.45),
                      width: _isHoldingMic ? 5 : 2,
                    ),
                  ),
                  child: Icon(
                    _isTranscribing ? Icons.hourglass_top : Icons.mic,
                    size: 40,
                    color: _bgCanvas,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _isHoldingMic
                    ? '● REC 00:${_recordingSeconds.toString().padLeft(2, '0')} (RELEASE TO TRANSCRIBE)'
                    : _isTranscribing
                        ? 'TRANSCRIBING OFFLINE...'
                        : 'HOLD TO SPEAK (30s CAP)',
                style: TextStyle(
                  color: _isHoldingMic ? _gold : _silver,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // 4. Last Transcript + Manual Gemma Check
        if (_lastTranscript != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _bgSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold.withValues(alpha: 0.5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'LAST TRANSCRIPT',
                      style: TextStyle(
                        color: _silver,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'STT: ${_lastSttLatencyMs ?? 0} ms • Audio: ${_lastAudioMs ?? 0} ms',
                      style: const TextStyle(color: _gold, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '"$_lastTranscript"',
                  style: const TextStyle(color: _chalk, fontSize: 14),
                ),
                if (!_autoRunGemma) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          _isRunningGemma ? null : _evaluateLastTranscriptWithGemma,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _chalk,
                        foregroundColor: _bgCanvas,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        _isRunningGemma
                            ? 'RUNNING GEMMA 4 E2B...'
                            : 'TEST WITH GEMMA 4 E2B',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

        const SizedBox(height: 14),

        // 5. Summary Metrics & History
        if (_trials.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _bgElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'MEDIAN STT: $medianMs ms (<= 2000 ms)',
                  style: TextStyle(
                    color: medianMs <= 2000 ? _gold : _chalk,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (gemmaChecked.isNotEmpty)
                  Text(
                    'E2E: $gemmaPassed / ${gemmaChecked.length}',
                    style: const TextStyle(
                      color: _chalk,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (final t in _trials)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _bgSurface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: t.gemmaPassed == false ? _gold : _border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${t.phraseId} • ${t.sttLatencyMs} ms STT',
                        style: const TextStyle(
                          color: _gold,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (t.gemmaPassed != null)
                        Text(
                          t.gemmaPassed!
                              ? 'PASS (${t.gemmaLatencyMs} ms)'
                              : 'FAIL',
                          style: TextStyle(
                            color: t.gemmaPassed! ? _chalk : _gold,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Spoken: "${t.transcript}"',
                    style: const TextStyle(color: _chalk, fontSize: 12),
                  ),
                  if (t.gemmaDetail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      t.gemmaDetail!,
                      style: const TextStyle(color: _silver, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}
