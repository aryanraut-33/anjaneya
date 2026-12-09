import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../ai/gemma_engine_service.dart';
import '../../core/database/app_database.dart';

/// Processing policy for queued offline transcripts.
enum QueueMode {
  /// Automatically runs Gemma 4 E2B in the background as soon as a transcript is saved.
  autoProcess,

  /// Saves transcripts in SQLite immediately and waits for user to tap "Process Queue".
  manualBatch,
}

class QueueSnapshot {
  const QueueSnapshot({
    this.mode = QueueMode.autoProcess,
    this.isProcessing = false,
    this.activeLogId,
    this.lastError,
  });

  final QueueMode mode;
  final bool isProcessing;
  final int? activeLogId;
  final String? lastError;

  QueueSnapshot copyWith({
    QueueMode? mode,
    bool? isProcessing,
    int? activeLogId,
    bool clearActiveLogId = false,
    String? lastError,
    bool clearLastError = false,
  }) {
    return QueueSnapshot(
      mode: mode ?? this.mode,
      isProcessing: isProcessing ?? this.isProcessing,
      activeLogId: clearActiveLogId ? null : (activeLogId ?? this.activeLogId),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Serialized non-blocking background extraction queue bridging offline STT
/// transcripts (`raw_voice_logs`) and `GemmaExtractionService`.
class ExtractionQueueService {
  ExtractionQueueService({
    required AppDatabase database,
    required GemmaExtractionService extractionService,
    Uuid? uuid,
  })  : _db = database,
        _extractor = extractionService,
        _uuid = uuid ?? const Uuid();

  static const String _queueModePrefKey = 'extraction_queue_mode';

  final AppDatabase _db;
  final GemmaExtractionService _extractor;
  final Uuid _uuid;

  final ValueNotifier<QueueSnapshot> state = ValueNotifier(const QueueSnapshot());
  Future<void>? _activeRun;

  QueueMode get mode => state.value.mode;
  bool get isProcessing => state.value.isProcessing;

  /// Restores persisted queue mode, recovers any logs interrupted mid-parse
  /// (force-kill survival), and resumes processing if in [QueueMode.autoProcess].
  Future<int> initialize() async {
    final savedMode = await _db.getPreference(_queueModePrefKey);
    final restoredMode = savedMode == QueueMode.manualBatch.name
        ? QueueMode.manualBatch
        : QueueMode.autoProcess;

    state.value = state.value.copyWith(mode: restoredMode);

    final recoveredCount = await _db.resetProcessingLogsToPending();

    if (restoredMode == QueueMode.autoProcess) {
      unawaited(processPending());
    }
    return recoveredCount;
  }

  Future<void> setMode(QueueMode newMode) async {
    await _db.setPreference(_queueModePrefKey, newMode.name);
    state.value = state.value.copyWith(mode: newMode);
    if (newMode == QueueMode.autoProcess) {
      unawaited(processPending());
    }
  }

  /// Persists a freshly transcribed utterance immediately into `raw_voice_logs`
  /// and triggers background parsing when in [QueueMode.autoProcess].
  Future<int> enqueueTranscript({
    required String rawTranscript,
    required String sttModel,
    int sttLatencyMs = 0,
    DateTime? capturedAt,
    String? explicitUuid,
  }) async {
    final logId = await _db.enqueueVoiceLog(
      uuid: explicitUuid ?? _uuid.v4(),
      rawTranscript: rawTranscript,
      sttModel: sttModel,
      sttLatencyMs: sttLatencyMs,
      capturedAt: capturedAt,
    );

    if (mode == QueueMode.autoProcess) {
      unawaited(processPending());
    }

    return logId;
  }

  /// Re-queues a `needs_review` log and triggers processing.
  Future<void> retryNeedsReview(int logId) async {
    await _db.requeueVoiceLog(logId);
    await processPending();
  }

  /// Drains all `pending` logs strictly one-by-one (serialized, re-entrancy safe).
  Future<void> processPending() {
    if (_activeRun != null) return _activeRun!;
    final run = _drainQueue();
    _activeRun = run;
    return run.whenComplete(() {
      if (identical(_activeRun, run)) {
        _activeRun = null;
      }
    });
  }

  Future<void> _drainQueue() async {
    while (true) {
      final pending = await _db.getPendingVoiceLogs();
      if (pending.isEmpty) break;

      final log = pending.first;
      state.value = state.value.copyWith(
        isProcessing: true,
        activeLogId: log.id,
        clearLastError: true,
      );

      await _db.markVoiceLogProcessing(log.id);

      try {
        final staples = await _db.getPromptStaples();
        final result = await _extractor.extractSingle(
          rawSttText: log.rawTranscript,
          staples: staples,
        );
        final entry = result.entry;
        final retriesUsed = log.retryCount + (result.retried ? 1 : 0);
        final loggedDate = formatLoggedDate(log.capturedAt);

        if (entry.needsReview) {
          await _db.markVoiceLogNeedsReview(
            logId: log.id,
            errorNote: entry.reviewReason ?? 'Malformed LLM JSON after retry',
            retryCount: retriesUsed,
          );
        } else if (entry.type == 'workout' && entry.workout != null) {
          await _db.commitParsedWorkout(
            logId: log.id,
            loggedDate: loggedDate,
            workout: entry.workout!,
            retryCount: retriesUsed,
          );
        } else if (entry.type == 'diet' && entry.items.isNotEmpty) {
          await _db.commitParsedDiet(
            logId: log.id,
            loggedDate: loggedDate,
            mealSlot: entry.mealSlot ?? 'snacks',
            items: entry.items,
            retryCount: retriesUsed,
          );
        } else {
          await _db.markVoiceLogNeedsReview(
            logId: log.id,
            errorNote: 'Parsed entry contained no workout set or diet items',
            retryCount: retriesUsed,
          );
        }
      } catch (e) {
        final msg = e.toString();
        await _db.markVoiceLogNeedsReview(
          logId: log.id,
          errorNote: msg,
          retryCount: log.retryCount + 1,
        );
        state.value = state.value.copyWith(lastError: msg);
      }
    }

    state.value = state.value.copyWith(
      isProcessing: false,
      clearActiveLogId: true,
    );
  }

  void dispose() {
    state.dispose();
  }
}
