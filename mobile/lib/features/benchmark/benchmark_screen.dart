import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:material_ui/material_ui.dart';

import '../../ai/benchmark_models.dart';
import '../../ai/corpus_loader.dart';
import '../../ai/gemma_engine_service.dart';
import 'spoken_stt_spike_tab.dart';

class BenchmarkScreen extends StatefulWidget {
  const BenchmarkScreen({super.key, this.overrideBackend});

  final LocalLlmBackend? overrideBackend;

  @override
  State<BenchmarkScreen> createState() => _BenchmarkScreenState();
}

class _BenchmarkScreenState extends State<BenchmarkScreen> {
  static const Color _bgCanvas = Color(0xFF0B0B0C);
  static const Color _bgSurface = Color(0xFF141416);
  static const Color _bgElevated = Color(0xFF1D1C1B);
  static const Color _border = Color(0xFF2A2826);
  static const Color _chalk = Color(0xFFF5F4F0);
  static const Color _silver = Color(0xFFA3A3A8);
  static const Color _gold = Color(0xFFD4AF7A);
  static const Color _goldBg = Color(0xFF231D15);

  static const String _defaultDeviceModelPath =
      '/sdcard/Android/data/dev.anjaneya.anjaneya_mobile/files/gemma-4-E2B-it.litertlm';
  static const String _filePickerCacheDir =
      '/data/user/0/dev.anjaneya.anjaneya_mobile/cache/file_picker';

  BenchmarkCorpus? _corpus;
  String _modelPath = _defaultDeviceModelPath;
  bool _useNativeEngine = true;
  bool _useGpuBackend = true;
  bool _useBatchedMode = false;
  bool _running = false;
  int _totalMs = 0;
  List<BenchmarkPhraseResult> _results = const [];
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _resolveInitialModelPath();
    _loadCorpus();
  }

  void _resolveInitialModelPath() {
    if (File(_defaultDeviceModelPath).existsSync()) return;
    final cacheDir = Directory(_filePickerCacheDir);
    if (!cacheDir.existsSync()) return;
    try {
      for (final entity in cacheDir.listSync(recursive: true, followLinks: false)) {
        if (entity is File && entity.path.endsWith('.litertlm')) {
          _modelPath = entity.path;
          return;
        }
      }
    } on FileSystemException {
      // Fall back to default device path if cache directory is inaccessible (e.g. unit tests).
    }
  }

  Future<void> _loadCorpus() async {
    final corpus = await CorpusLoader.loadBundled();
    if (!mounted) return;
    setState(() {
      _corpus = corpus;
      _statusMessage = 'Loaded ${corpus.phrases.length} corpus phrases & ${corpus.staples.length} staples';
    });
  }

  Future<void> _pickLitertlmFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res != null && res.files.single.path != null) {
      setState(() {
        _modelPath = res.files.single.path!;
        _useNativeEngine = true;
        _statusMessage = 'Selected $_modelPath';
      });
    }
  }

  Future<void> _runBenchmark() async {
    final corpus = _corpus;
    if (corpus == null || _running) return;
    setState(() {
      _running = true;
      _results = const [];
      _statusMessage = 'Running 20-phrase corpus...';
    });

    var lastStreamUpdateMs = 0;
    final LocalLlmBackend backend = widget.overrideBackend ??
        (_useNativeEngine
            ? FlutterGemmaLitertlmBackend(
                preferredBackend:
                    _useGpuBackend ? PreferredBackend.gpu : PreferredBackend.cpu,
                onStreamProgress: (chars) {
                  if (!mounted) return;
                  final now = DateTime.now().millisecondsSinceEpoch;
                  if (now - lastStreamUpdateMs < 250) return;
                  lastStreamUpdateMs = now;
                  setState(() {
                    _statusMessage =
                        'Running ${_results.length + 1} / ${corpus.phrases.length} ($chars chars)...';
                  });
                },
              )
            : DryRunCorpusLlmBackend());

    try {
      if (_useNativeEngine && !File(_modelPath).existsSync()) {
        throw FileSystemException(
          'Tap PICK .LITERTLM to select gemma-4-E2B-it.litertlm from Downloads',
          _modelPath,
        );
      }
      setState(() => _statusMessage = 'Loading ${backend.label}...');
      await backend.initialize(modelPath: _modelPath);
      final service = GemmaExtractionService(backend: backend);
      final sw = Stopwatch()..start();
      final outcomes = await service.runCorpusBenchmark(
        corpus,
        useBatching: _useBatchedMode,
        batchSize: 3,
        onProgress: (done, total, latest) {
          if (!mounted) return;
          setState(() {
            _results = [..._results, latest];
            _totalMs = sw.elapsedMilliseconds;
            _statusMessage = 'Running $done / $total (${latest.phrase.id}: ${latest.passed ? "PASS" : "FAIL"} in ${latest.latencyMs}ms)...';
          });
        },
      );
      sw.stop();
      final passedCount = outcomes.where((r) => r.passed).length;
      if (!mounted) return;
      setState(() {
        _results = outcomes;
        _totalMs = sw.elapsedMilliseconds;
        _running = false;
        _statusMessage = '${backend.label}: $passedCount / ${outcomes.length} passed in ${(_totalMs / 1000).toStringAsFixed(2)}s';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _statusMessage = 'Runtime note: $e';
      });
    } finally {
      await backend.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final passedCount = _results.where((r) => r.passed).length;
    final gateMet = _results.isNotEmpty && passedCount >= 19 && _totalMs <= 30000;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _bgCanvas,
        appBar: AppBar(
          backgroundColor: _bgCanvas,
          foregroundColor: _chalk,
          title: const Text(
            'ANJANEYA • OFFLINE AI BENCHMARK',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.0, fontSize: 15),
          ),
          bottom: const TabBar(
            indicatorColor: _gold,
            labelColor: _gold,
            unselectedLabelColor: _silver,
            tabs: [
              Tab(text: 'LIVE STT SPIKE'),
              Tab(text: '20-PHRASE LLM'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            SpokenSttSpikeTab(
              corpus: _corpus,
              litertlmModelPath: _modelPath,
              useGpuBackend: _useGpuBackend,
            ),
            ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
                  'LOCAL MODEL FILE (.LITERTLM)',
                  style: TextStyle(color: _silver, fontSize: 11, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  _modelPath,
                  style: const TextStyle(color: _chalk, fontFamily: 'monospace', fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _running ? null : _pickLitertlmFile,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _gold,
                          side: const BorderSide(color: _gold),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('PICK .LITERTLM'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _running ? null : _runBenchmark,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _chalk,
                          foregroundColor: _bgCanvas,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(_running ? 'RUNNING...' : 'RUN 20-PHRASE TEST'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Use Native Gemma 4 E2B Engine (ADB-pushed)',
                            style: TextStyle(color: _chalk, fontSize: 13),
                          ),
                          Text(
                            _useNativeEngine
                                ? 'Invokes native Android LiteRT-LM channel'
                                : 'Dry-run corpus parser verification mode',
                            style: const TextStyle(color: _silver, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _useNativeEngine,
                      activeThumbColor: _gold,
                      onChanged: _running
                          ? null
                          : (v) => setState(() => _useNativeEngine = v),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Accelerate on GPU (Uncheck for CPU)',
                            style: TextStyle(color: _chalk, fontSize: 13),
                          ),
                          Text(
                            _useGpuBackend
                                ? 'GPU OpenCL delegate (speculative decoding off)'
                                : 'CPU XNNPACK delegate',
                            style: const TextStyle(color: _silver, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _useGpuBackend,
                      activeThumbColor: _gold,
                      onChanged: _running || !_useNativeEngine
                          ? null
                          : (v) => setState(() => _useGpuBackend = v),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Batched Sync Mode (3 phrases / call)',
                            style: TextStyle(color: _chalk, fontSize: 13),
                          ),
                          Text(
                            _useBatchedMode
                                ? 'Cuts prompt prefill 3x for faster turnaround'
                                : '1 phrase per Gemma session (safest)',
                            style: const TextStyle(color: _silver, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _useBatchedMode,
                      activeThumbColor: _gold,
                      onChanged: _running
                          ? null
                          : (v) => setState(() => _useBatchedMode = v),
                    ),
                  ],
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: _goldBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _gold),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: const TextStyle(color: _gold, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _bgElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: gateMet ? _gold : _border, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'SCORE: $passedCount / ${_results.length}',
                    style: const TextStyle(color: _chalk, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${(_totalMs / 1000).toStringAsFixed(2)}s (TARGET <= 30s)',
                    style: TextStyle(color: gateMet ? _gold : _silver, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (final r in _results)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _bgSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: r.passed ? _border : _gold),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${r.phrase.id} • ${r.phrase.expectedType.toUpperCase()}',
                          style: const TextStyle(color: _gold, fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                        Text(
                          r.passed ? 'PASS (${r.latencyMs} ms)' : 'FAIL',
                          style: TextStyle(
                            color: r.passed ? _chalk : _gold,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      r.phrase.simulatedStt,
                      style: const TextStyle(color: _silver, fontSize: 12),
                    ),
                    if (r.failureReason != null) ...[
                      const SizedBox(height: 4),
                      Text(r.failureReason!, style: const TextStyle(color: _gold, fontSize: 11)),
                      if (r.rawOutput.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          _clipRaw(r.rawOutput),
                          style: const TextStyle(color: _silver, fontSize: 10, fontFamily: 'monospace'),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
          ],
        ),
      ),
    );
  }

  String _clipRaw(String raw) {
    final compact = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    return compact.length <= 160 ? 'Raw: $compact' : 'Raw: ${compact.substring(0, 160)}...';
  }
}
