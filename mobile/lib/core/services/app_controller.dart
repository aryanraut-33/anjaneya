import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../ai/gemini_cloud_backend.dart';
import '../../ai/gemma_engine_service.dart';
import '../../features/queue/extraction_queue_service.dart';
import '../../features/timer/android_rest_alert_sink.dart';
import '../../features/timer/rest_timer_controller.dart';
import '../../stt/cloud_stt_service.dart';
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

/// Top-level application coordinator owning the local SQLite database,
/// Sarvam AI Saaras primary + Groq Whisper v3 Turbo fallback (+ offline Whisper)
/// STT service, deterministic workout/staple fast-path, BYOK Gemini 3.1
/// Flash-Lite meal extraction queue, and rest timer engine.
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
        pttRecorder = pttRecorder ?? PttAudioRecorder(),
        _selectedDate = _stripTime(initialDate ?? DateTime.now()) {
    this.sttService = sttService ??
        CloudFallbackSttService(
          primary: SarvamSttClient(apiKeyProvider: () => _sarvamApiKey),
          fallback: GroqSttClient(apiKeyProvider: () => _groqApiKey),
          offlineFallback: SherpaOnnxSttService(),
          offlineConfigProvider: () => SttModelConfig(
            kind: SttModelKind.whisper,
            modelDir: _sttModelDir,
            numThreads: 2,
            whisperLanguage: 'en',
          ),
        );
    final sink = restAlertSink ?? AndroidRestAlertSink();
    restTimer = RestTimerController(alertSink: sink, database: db);
    _llmBackend = llmBackend ??
        GeminiCloudLlmBackend(
          apiKeyProvider: () => _cloudApiKey,
        );
    extractionService = GemmaExtractionService(backend: _llmBackend);
    queue = ExtractionQueueService(
      database: db,
      extractionService: extractionService,
    );
    queue.state.addListener(_forwardChange);
    restTimer.addListener(_forwardChange);
  }

  static const String _prefSttDir = 'offline_stt_model_dir';
  static const String _prefSarvamApiKey = 'cloud_sarvam_api_key';
  static const String _prefGroqApiKey = 'cloud_groq_api_key';
  static const String _prefCloudApiKey = 'cloud_gemini_api_key';
  static const String _prefTimerSound = 'rest_timer_sound_enabled';
  static const String _prefTargetKcal = 'target_kcal';
  static const String _prefTargetProtein = 'target_protein_g';
  static const String _prefTargetCarbs = 'target_carbs_g';
  static const String _prefTargetFat = 'target_fat_g';

  final AppDatabase db;
  late final LocalSttService sttService;
  final PttAudioRecorder pttRecorder;
  final bool autoDiscoverModels;

  late final LocalLlmBackend _llmBackend;
  late final GemmaExtractionService extractionService;
  late final ExtractionQueueService queue;
  late final RestTimerController restTimer;

  DateTime _selectedDate;
  int _activeTabIndex = 0;
  bool _initialized = false;
  String _sarvamApiKey = '';
  String _groqApiKey = '';
  String _cloudApiKey = '';
  bool _sttLoading = false;
  String? _sttError;
  String _sttModelDir = SttModelConfig.defaultWhisperDir;
  NutritionTargets _targets = const NutritionTargets();

  DateTime get selectedDate => _selectedDate;
  String get selectedDateKey => formatLoggedDate(_selectedDate);
  int get activeTabIndex => _activeTabIndex;
  bool get isInitialized => _initialized;
  String get sarvamApiKey => _sarvamApiKey;
  bool get hasSarvamApiKey => _sarvamApiKey.trim().isNotEmpty;
  String get groqApiKey => _groqApiKey;
  bool get hasGroqApiKey => _groqApiKey.trim().isNotEmpty;
  bool get hasCloudSttKey => hasSarvamApiKey || hasGroqApiKey;
  String get activeSttEngineLabel {
    if (hasSarvamApiKey) return 'Sarvam Saaras v4';
    if (hasGroqApiKey) return 'Groq Whisper v3 Turbo';
    return 'Whisper Base EN';
  }

  String get cloudApiKey => _cloudApiKey;
  bool get hasCloudApiKey => _cloudApiKey.trim().isNotEmpty;
  bool get isSttLoading => _sttLoading;
  bool get isSttReady => sttService.isInitialized;
  String? get sttError => _sttError;
  String get sttModelDir => _sttModelDir;
  NutritionTargets get targets => _targets;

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
    final savedSarvam = await db.getPreference(_prefSarvamApiKey);
    if (savedSarvam != null) {
      _sarvamApiKey = savedSarvam.trim();
    }

    final savedGroq = await db.getPreference(_prefGroqApiKey);
    if (savedGroq != null) {
      _groqApiKey = savedGroq.trim();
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

  Future<void> setSttModelDir(String dir) async {
    _sttModelDir = dir.trim();
    await db.setPreference(_prefSttDir, _sttModelDir);
    await sttService.dispose();
    _sttError = null;
    notifyListeners();
  }

  Future<void> setSarvamApiKey(String key) async {
    _sarvamApiKey = key.trim();
    if (_sarvamApiKey.isEmpty) {
      await db.deletePreference(_prefSarvamApiKey);
    } else {
      await db.setPreference(_prefSarvamApiKey, _sarvamApiKey);
    }
    notifyListeners();
  }

  Future<void> setGroqApiKey(String key) async {
    _groqApiKey = key.trim();
    if (_groqApiKey.isEmpty) {
      await db.deletePreference(_prefGroqApiKey);
    } else {
      await db.setPreference(_prefGroqApiKey, _groqApiKey);
    }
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
