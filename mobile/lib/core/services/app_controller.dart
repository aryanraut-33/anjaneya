import 'dart:async';
import 'dart:io';

import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../ai/gemini_cloud_backend.dart';
import '../../ai/gemma_engine_service.dart';
import '../../features/queue/extraction_queue_service.dart';
import '../../features/timer/android_rest_alert_sink.dart';
import '../../features/timer/rest_timer_controller.dart';
import '../../stt/local_stt_service.dart';
import '../../stt/ptt_audio_recorder.dart';
import '../../stt/sherpa_onnx_stt_service.dart';
import '../database/app_database.dart';

/// Persisted daily macro targets displayed on Home and Meals & Macros.
class NutritionTargets {
  const NutritionTargets({
    this.kcal = 2200,
    this.proteinG = 150,
    this.carbsG = 260,
    this.fatG = 75,
  });

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  NutritionTargets copyWith({
    double? kcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
  }) {
    return NutritionTargets(
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
    );
  }
}

/// Lazily initializes [FlutterGemmaLitertlmBackend] on first extraction request
/// so app startup remains instant while background queue processing works
/// automatically whenever a `.litertlm` model path is configured.
class _LazyGemmaBackend implements LocalLlmBackend {
  _LazyGemmaBackend({
    required this.modelPathProvider,
    required this.useGpuProvider,
  });

  final String Function() modelPathProvider;
  final bool Function() useGpuProvider;

  FlutterGemmaLitertlmBackend? _inner;
  String? _loadedPath;
  bool? _loadedGpu;

  @override
  String get label =>
      _inner?.label ?? 'Gemma 4 E2B (${useGpuProvider() ? 'GPU' : 'CPU'})';

  @override
  bool get isReady => _inner?.isReady ?? false;

  @override
  Future<void> initialize({required String modelPath}) async {
    final wantGpu = useGpuProvider();
    if (_inner != null &&
        _inner!.isReady &&
        _loadedPath == modelPath &&
        _loadedGpu == wantGpu) {
      return;
    }
    await dispose();
    final backend = FlutterGemmaLitertlmBackend(
      preferredBackend: wantGpu ? PreferredBackend.gpu : PreferredBackend.cpu,
    );
    await backend.initialize(modelPath: modelPath);
    _inner = backend;
    _loadedPath = modelPath;
    _loadedGpu = wantGpu;
  }

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 384}) async {
    final path = modelPathProvider().trim();
    if (path.isEmpty) {
      throw const FileSystemException(
        'No Gemma 4 E2B (.litertlm) model path configured in Settings.',
      );
    }
    await initialize(modelPath: path);
    return _inner!.generateRaw(prompt, maxOutputTokens: maxOutputTokens);
  }

  @override
  Future<void> dispose() async {
    await _inner?.dispose();
    _inner = null;
    _loadedPath = null;
    _loadedGpu = null;
  }
}

/// Routes complex / non-staple meal prompts to BYOK Gemini Cloud when enabled
/// and a user-supplied API key is present, falling back to local Gemma 4 E2B
/// when offline or when Cloud Mode is off.
class _RoutingMealLlmBackend implements LocalLlmBackend {
  _RoutingMealLlmBackend({
    required LocalLlmBackend localBackend,
    required GeminiCloudLlmBackend cloudBackend,
    required this.useCloudProvider,
    required this.hasLocalModelProvider,
  })  : _local = localBackend,
        _cloud = cloudBackend;

  final LocalLlmBackend _local;
  final GeminiCloudLlmBackend _cloud;
  final bool Function() useCloudProvider;
  final bool Function() hasLocalModelProvider;

  bool get _shouldUseCloud => useCloudProvider() && _cloud.isReady;

  @override
  String get label => _shouldUseCloud ? _cloud.label : _local.label;

  @override
  bool get isReady => _shouldUseCloud ? _cloud.isReady : _local.isReady;

  @override
  Future<void> initialize({required String modelPath}) =>
      _local.initialize(modelPath: modelPath);

  @override
  Future<String> generateRaw(String prompt, {int maxOutputTokens = 256}) async {
    if (_shouldUseCloud) {
      try {
        return await _cloud.generateRaw(
          prompt,
          maxOutputTokens: maxOutputTokens,
        );
      } on SocketException {
        if (hasLocalModelProvider()) {
          return _local.generateRaw(prompt, maxOutputTokens: maxOutputTokens);
        }
        rethrow;
      } on TimeoutException {
        if (hasLocalModelProvider()) {
          return _local.generateRaw(prompt, maxOutputTokens: maxOutputTokens);
        }
        rethrow;
      }
    }
    return _local.generateRaw(prompt, maxOutputTokens: maxOutputTokens);
  }

  @override
  Future<void> dispose() async {
    await _local.dispose();
    await _cloud.dispose();
  }
}

/// Top-level offline application coordinator owning the local database,
/// Whisper Base STT service, Gemma 4 E2B extraction queue, rest timer engine,
/// active date selection, and persisted user preferences.
class AppController extends ChangeNotifier {
  AppController({
    AppDatabase? database,
    LocalSttService? sttService,
    LocalLlmBackend? llmBackend,
    PttAudioRecorder? pttRecorder,
    RestAlertSink? restAlertSink,
    DateTime? initialDate,
    this.autoDiscoverModels = true,
  })  : db = database ?? AppDatabase.defaults(),
        sttService = sttService ?? SherpaOnnxSttService(),
        pttRecorder = pttRecorder ?? PttAudioRecorder(),
        _selectedDate = _stripTime(initialDate ?? DateTime.now()) {
    final sink = restAlertSink ?? AndroidRestAlertSink();
    restTimer = RestTimerController(alertSink: sink, database: db);
    _llmBackend = llmBackend ??
        _RoutingMealLlmBackend(
          localBackend: _LazyGemmaBackend(
            modelPathProvider: () => _gemmaModelPath,
            useGpuProvider: () => _useGpu,
          ),
          cloudBackend: GeminiCloudLlmBackend(
            apiKeyProvider: () => _cloudApiKey,
          ),
          useCloudProvider: () => _useCloudForMeals,
          hasLocalModelProvider: () => hasGemmaModelFile,
        );
    extractionService = GemmaExtractionService(backend: _llmBackend);
    queue = ExtractionQueueService(
      database: db,
      extractionService: extractionService,
    );
    queue.state.addListener(_forwardChange);
    restTimer.addListener(_forwardChange);
  }

  static const String _prefGemmaPath = 'offline_gemma_model_path';
  static const String _prefSttDir = 'offline_stt_model_dir';
  static const String _prefUseGpu = 'offline_gemma_use_gpu';
  static const String _prefUseCloudMeals = 'cloud_meals_enabled';
  static const String _prefCloudApiKey = 'cloud_gemini_api_key';
  static const String _prefTimerSound = 'rest_timer_sound_enabled';
  static const String _prefTargetKcal = 'target_kcal';
  static const String _prefTargetProtein = 'target_protein_g';
  static const String _prefTargetCarbs = 'target_carbs_g';
  static const String _prefTargetFat = 'target_fat_g';

  final AppDatabase db;
  final LocalSttService sttService;
  final PttAudioRecorder pttRecorder;
  final bool autoDiscoverModels;

  late final LocalLlmBackend _llmBackend;
  late final GemmaExtractionService extractionService;
  late final ExtractionQueueService queue;
  late final RestTimerController restTimer;

  DateTime _selectedDate;
  int _activeTabIndex = 0;
  bool _initialized = false;
  bool _useGpu = true;
  bool _useCloudForMeals = false;
  String _cloudApiKey = '';
  bool _sttLoading = false;
  String? _sttError;
  String _gemmaModelPath = '';
  String _sttModelDir = SttModelConfig.defaultWhisperDir;
  NutritionTargets _targets = const NutritionTargets();

  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => formatLoggedDate(_selectedDate);
  int get activeTabIndex => _activeTabIndex;
  bool get isInitialized => _initialized;
  bool get useGpu => _useGpu;
  bool get useCloudForMeals => _useCloudForMeals;
  String get cloudApiKey => _cloudApiKey;
  bool get hasCloudApiKey => _cloudApiKey.trim().isNotEmpty;
  bool get isSttLoading => _sttLoading;
  bool get isSttReady => sttService.isInitialized;
  String? get sttError => _sttError;
  String get gemmaModelPath => _gemmaModelPath;
  String get sttModelDir => _sttModelDir;
  NutritionTargets get targets => _targets;

  bool get hasGemmaModelFile =>
      _gemmaModelPath.isNotEmpty && File(_gemmaModelPath).existsSync();

  bool get hasSttModelDir =>
      _sttModelDir.isNotEmpty && Directory(_sttModelDir).existsSync();

  void _forwardChange() {
    notifyListeners();
  }

  static DateTime _stripTime(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day);

  /// Restores persisted preferences, timer state, and interrupted queue items.
  Future<void> initialize() async {
    if (_initialized) return;

    await _loadPreferences();
    await restTimer.restorePersistedTimer();
    await queue.initialize();

    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadPreferences() async {
    final savedGpu = await db.getPreference(_prefUseGpu);
    if (savedGpu != null) {
      _useGpu = savedGpu != 'false';
    }

    final savedCloud = await db.getPreference(_prefUseCloudMeals);
    if (savedCloud != null) {
      _useCloudForMeals = savedCloud == 'true';
    }

    final savedKey = await db.getPreference(_prefCloudApiKey);
    if (savedKey != null) {
      _cloudApiKey = savedKey.trim();
    }

    final savedSound = await db.getPreference(_prefTimerSound);
    if (savedSound != null) {
      restTimer.setSoundEnabled(savedSound != 'false');
    }

    final kcal = double.tryParse(await db.getPreference(_prefTargetKcal) ?? '');
    final prot =
        double.tryParse(await db.getPreference(_prefTargetProtein) ?? '');
    final carbs =
        double.tryParse(await db.getPreference(_prefTargetCarbs) ?? '');
    final fat = double.tryParse(await db.getPreference(_prefTargetFat) ?? '');
    _targets = NutritionTargets(
      kcal: kcal ?? 2200,
      proteinG: prot ?? 150,
      carbsG: carbs ?? 260,
      fatG: fat ?? 75,
    );

    final savedGemma = await db.getPreference(_prefGemmaPath);
    if (savedGemma != null && savedGemma.trim().isNotEmpty) {
      _gemmaModelPath = savedGemma.trim();
    } else if (autoDiscoverModels) {
      _gemmaModelPath = await _discoverDefaultGemmaPath();
    }

    final savedStt = await db.getPreference(_prefSttDir);
    if (savedStt != null && savedStt.trim().isNotEmpty) {
      _sttModelDir = savedStt.trim();
    } else if (autoDiscoverModels) {
      _sttModelDir = await _discoverDefaultSttDir();
    }
  }

  Future<String> _discoverDefaultSttDir() async {
    try {
      final supportDir = await getApplicationSupportDirectory();
      final candidate = '${supportDir.path}/${SttModelConfig.whisperSubdir}';
      if (Directory(candidate).existsSync()) return candidate;
    } catch (_) {
      // Fallback to canonical Android app files path.
    }
    return SttModelConfig.defaultWhisperDir;
  }

  Future<String> _discoverDefaultGemmaPath() async {
    final candidates = <String>[];
    try {
      final supportDir = await getApplicationSupportDirectory();
      candidates.add('${supportDir.path}/gemma-4-E2B-it.litertlm');
    } catch (_) {
      // Ignore path_provider errors in pure Dart / test environments.
    }
    candidates.add(
      '/data/user/0/dev.anjaneya.anjaneya_mobile/files/gemma-4-E2B-it.litertlm',
    );
    for (final path in candidates) {
      if (File(path).existsSync()) return path;
    }
    return candidates.first;
  }

  void setActiveTab(int index) {
    if (_activeTabIndex == index) return;
    _activeTabIndex = index;
    notifyListeners();
  }

  void setSelectedDate(DateTime date) {
    final normalized = _stripTime(date);
    if (_selectedDate == normalized) return;
    _selectedDate = normalized;
    notifyListeners();
  }

  void stepSelectedDate(int deltaDays) {
    setSelectedDate(_selectedDate.add(Duration(days: deltaDays)));
  }

  Future<void> setGemmaModelPath(String path) async {
    _gemmaModelPath = path.trim();
    await db.setPreference(_prefGemmaPath, _gemmaModelPath);
    await _llmBackend.dispose();
    notifyListeners();
  }

  Future<void> setSttModelDir(String dir) async {
    _sttModelDir = dir.trim();
    await db.setPreference(_prefSttDir, _sttModelDir);
    await sttService.dispose();
    _sttError = null;
    notifyListeners();
  }

  Future<void> setUseGpu(bool enabled) async {
    if (_useGpu == enabled) return;
    _useGpu = enabled;
    await db.setPreference(_prefUseGpu, enabled.toString());
    await _llmBackend.dispose();
    notifyListeners();
  }

  Future<void> setUseCloudForMeals(bool enabled) async {
    if (_useCloudForMeals == enabled) return;
    _useCloudForMeals = enabled;
    await db.setPreference(_prefUseCloudMeals, enabled.toString());
    notifyListeners();
  }

  Future<void> setCloudApiKey(String key) async {
    _cloudApiKey = key.trim();
    if (_cloudApiKey.isEmpty) {
      await db.deletePreference(_prefCloudApiKey);
    } else {
      await db.setPreference(_prefCloudApiKey, _cloudApiKey);
    }
    notifyListeners();
  }

  Future<void> setTimerSoundEnabled(bool enabled) async {
    restTimer.setSoundEnabled(enabled);
    await db.setPreference(_prefTimerSound, enabled.toString());
    notifyListeners();
  }

  Future<void> updateNutritionTargets(NutritionTargets next) async {
    _targets = next;
    await db.setPreference(_prefTargetKcal, next.kcal.toStringAsFixed(0));
    await db.setPreference(
      _prefTargetProtein,
      next.proteinG.toStringAsFixed(0),
    );
    await db.setPreference(_prefTargetCarbs, next.carbsG.toStringAsFixed(0));
    await db.setPreference(_prefTargetFat, next.fatG.toStringAsFixed(0));
    notifyListeners();
  }

  /// Ensures Whisper Base EN (`int8`) is loaded and ready for offline PTT.
  Future<bool> ensureSttReady() async {
    if (sttService.isInitialized) return true;
    if (_sttLoading) return false;
    _sttLoading = true;
    _sttError = null;
    notifyListeners();

    try {
      await sttService.initialize(
        SttModelConfig(
          kind: SttModelKind.whisper,
          modelDir: _sttModelDir,
          numThreads: 2,
          whisperLanguage: 'en',
        ),
      );
      _sttError = null;
      return true;
    } catch (e) {
      _sttError = e.toString();
      return false;
    } finally {
      _sttLoading = false;
      notifyListeners();
    }
  }

  /// Triggers an immediate queue drain (for the Home top-right Sync icon and
  /// Settings "Process Queue Now" action).
  Future<void> processQueueNow() async {
    await queue.processPending();
  }

  @override
  void dispose() {
    queue.state.removeListener(_forwardChange);
    restTimer.removeListener(_forwardChange);
    queue.dispose();
    restTimer.dispose();
    unawaited(sttService.dispose());
    unawaited(_llmBackend.dispose());
    unawaited(pttRecorder.dispose());
    unawaited(db.close());
    super.dispose();
  }
}

/// Inherited dependency scope exposing [AppController] to every screen.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree.');
    return scope!.notifier!;
  }
}
