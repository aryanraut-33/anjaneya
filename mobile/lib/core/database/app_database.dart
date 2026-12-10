import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../ai/benchmark_models.dart';

part 'app_database.g.dart';

/// Canonical parse states for [RawVoiceLogs].
abstract final class VoiceLogStatus {
  static const String pending = 'pending';
  static const String processing = 'processing';
  static const String parsed = 'parsed';
  static const String needsReview = 'needs_review';
}

/// Formats a local [DateTime] into a stable `YYYY-MM-DD` date key.
String formatLoggedDate(DateTime dateTime) {
  final y = dateTime.year.toString().padLeft(4, '0');
  final m = dateTime.month.toString().padLeft(2, '0');
  final d = dateTime.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class RawVoiceLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get uuid => text().unique()();
  DateTimeColumn get capturedAt => dateTime()();
  TextColumn get rawTranscript => text()();
  TextColumn get sttModel => text()();
  IntColumn get sttLatencyMs => integer().withDefault(const Constant(0))();
  TextColumn get parseStatus =>
      text().withDefault(const Constant(VoiceLogStatus.pending))();
  TextColumn get errorNote => text().nullable()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
}

class WorkoutSets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get logId => integer()
      .nullable()
      .references(RawVoiceLogs, #id, onDelete: KeyAction.setNull)();
  TextColumn get loggedDate => text()();
  TextColumn get exerciseName => text()();
  IntColumn get setNumber => integer()();
  RealColumn get weightKg => real()();
  IntColumn get reps => integer()();
  BoolColumn get isEdited => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class DietEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get logId => integer()
      .nullable()
      .references(RawVoiceLogs, #id, onDelete: KeyAction.setNull)();
  TextColumn get loggedDate => text()();
  TextColumn get mealSlot => text()();
  TextColumn get itemName => text()();
  TextColumn get quantityLabel => text()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
  BoolColumn get isEdited => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PersonalStapleRecord')
class PersonalStaples extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get triggerPhrase => text().unique()();
  TextColumn get canonicalName => text()();
  TextColumn get defaultQuantity => text()();
  RealColumn get kcal => real()();
  RealColumn get proteinG => real()();
  RealColumn get carbsG => real()();
  RealColumn get fatG => real()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class AppPreferences extends Table {
  TextColumn get prefKey => text()();
  TextColumn get prefValue => text()();

  @override
  Set<Column<Object>> get primaryKey => {prefKey};
}

class BodyCheckIns extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get loggedDate => text().unique()();
  RealColumn get weightKg => real()();
  RealColumn get bodyFatPct => real().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Deterministic macro aggregate (computed strictly in Dart/SQL, never by LLM).
class MacroTotals {
  const MacroTotals({
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.itemCount,
  });

  static const MacroTotals zero = MacroTotals(
    kcal: 0,
    proteinG: 0,
    carbsG: 0,
    fatG: 0,
    itemCount: 0,
  );

  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int itemCount;

  static MacroTotals fromEntries(Iterable<DietEntry> entries) {
    var kcal = 0.0;
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;
    var count = 0;
    for (final e in entries) {
      kcal += e.kcal;
      protein += e.proteinG;
      carbs += e.carbsG;
      fat += e.fatG;
      count += 1;
    }
    return MacroTotals(
      kcal: _round2(kcal),
      proteinG: _round2(protein),
      carbsG: _round2(carbs),
      fatG: _round2(fat),
      itemCount: count,
    );
  }

  static double _round2(double v) => (v * 100).roundToDouble() / 100.0;
}

class WorkoutDaySummary {
  const WorkoutDaySummary({
    required this.loggedDate,
    required this.totalSets,
    required this.totalReps,
    required this.totalVolumeKg,
  });

  final String loggedDate;
  final int totalSets;
  final int totalReps;
  final double totalVolumeKg;

  static WorkoutDaySummary fromSets(String date, Iterable<WorkoutSet> sets) {
    var count = 0;
    var reps = 0;
    var volume = 0.0;
    for (final s in sets) {
      count += 1;
      reps += s.reps;
      volume += s.weightKg * s.reps;
    }
    return WorkoutDaySummary(
      loggedDate: date,
      totalSets: count,
      totalReps: reps,
      totalVolumeKg: (volume * 100).roundToDouble() / 100.0,
    );
  }
}

@DriftDatabase(
  tables: [
    RawVoiceLogs,
    WorkoutSets,
    DietEntries,
    PersonalStaples,
    AppPreferences,
    BodyCheckIns,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase.defaults() : super(driftDatabase(name: 'anjaneya_mobile_db'));

  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(bodyCheckIns);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
        },
      );

  // ---------------------------------------------------------------------------
  // Raw Voice Logs & Queue Helpers
  // ---------------------------------------------------------------------------

  /// Enqueues a newly transcribed voice utterance. Returns the row ID, or the
  /// existing row ID if [uuid] was already inserted (idempotent).
  Future<int> enqueueVoiceLog({
    required String uuid,
    required String rawTranscript,
    required String sttModel,
    int sttLatencyMs = 0,
    DateTime? capturedAt,
  }) async {
    final existing = await (select(rawVoiceLogs)
          ..where((t) => t.uuid.equals(uuid)))
        .getSingleOrNull();
    if (existing != null) return existing.id;

    return into(rawVoiceLogs).insert(
      RawVoiceLogsCompanion.insert(
        uuid: uuid,
        capturedAt: capturedAt ?? DateTime.now(),
        rawTranscript: rawTranscript.trim(),
        sttModel: sttModel,
        sttLatencyMs: Value(sttLatencyMs),
      ),
    );
  }

  /// Crash recovery on app launch: resets any log stuck in `processing` back
  /// to `pending` so no utterance is ever dropped after a force-kill.
  Future<int> resetProcessingLogsToPending() {
    return (update(rawVoiceLogs)
          ..where((t) => t.parseStatus.equals(VoiceLogStatus.processing)))
        .write(
      const RawVoiceLogsCompanion(
        parseStatus: Value(VoiceLogStatus.pending),
      ),
    );
  }

  Future<List<RawVoiceLog>> getPendingVoiceLogs() {
    return (select(rawVoiceLogs)
          ..where((t) => t.parseStatus.equals(VoiceLogStatus.pending))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Future<RawVoiceLog?> getVoiceLogById(int logId) {
    return (select(rawVoiceLogs)..where((t) => t.id.equals(logId)))
        .getSingleOrNull();
  }

  Stream<List<RawVoiceLog>> watchPendingVoiceLogs() {
    return (select(rawVoiceLogs)
          ..where(
            (t) =>
                t.parseStatus.equals(VoiceLogStatus.pending) |
                t.parseStatus.equals(VoiceLogStatus.processing),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Stream<List<RawVoiceLog>> watchNeedsReviewLogs() {
    return (select(rawVoiceLogs)
          ..where((t) => t.parseStatus.equals(VoiceLogStatus.needsReview))
          ..orderBy([(t) => OrderingTerm.desc(t.capturedAt)]))
        .watch();
  }

  Future<void> markVoiceLogProcessing(int logId) async {
    await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
      const RawVoiceLogsCompanion(
        parseStatus: Value(VoiceLogStatus.processing),
      ),
    );
  }

  Future<void> markVoiceLogNeedsReview({
    required int logId,
    required String errorNote,
    required int retryCount,
  }) async {
    await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
      RawVoiceLogsCompanion(
        parseStatus: const Value(VoiceLogStatus.needsReview),
        errorNote: Value(errorNote),
        retryCount: Value(retryCount),
      ),
    );
  }

  Future<void> requeueVoiceLog(int logId) async {
    await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
      const RawVoiceLogsCompanion(
        parseStatus: Value(VoiceLogStatus.pending),
        errorNote: Value(null),
      ),
    );
  }

  /// Atomically commits a parsed workout set and marks its source log parsed.
  Future<int> commitParsedWorkout({
    required int logId,
    required String loggedDate,
    required ParsedWorkoutSet workout,
    int retryCount = 0,
  }) {
    return transaction(() async {
      final setId = await into(workoutSets).insert(
        WorkoutSetsCompanion.insert(
          logId: Value(logId),
          loggedDate: loggedDate,
          exerciseName: workout.exerciseName,
          setNumber: workout.setNumber,
          weightKg: workout.weightKg,
          reps: workout.reps,
        ),
      );
      await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
        RawVoiceLogsCompanion(
          parseStatus: const Value(VoiceLogStatus.parsed),
          errorNote: const Value(null),
          retryCount: Value(retryCount),
        ),
      );
      return setId;
    });
  }

  /// Atomically commits one or more parsed diet items and marks the source log parsed.
  Future<void> commitParsedDiet({
    required int logId,
    required String loggedDate,
    required String mealSlot,
    required List<ParsedDietItem> items,
    int retryCount = 0,
  }) {
    return transaction(() async {
      await batch((b) {
        b.insertAll(
          dietEntries,
          [
            for (final item in items)
              DietEntriesCompanion.insert(
                logId: Value(logId),
                loggedDate: loggedDate,
                mealSlot: mealSlot,
                itemName: item.itemName,
                quantityLabel: item.quantityLabel,
                kcal: item.kcal,
                proteinG: item.proteinG,
                carbsG: item.carbsG,
                fatG: item.fatG,
              ),
          ],
        );
      });
      await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
        RawVoiceLogsCompanion(
          parseStatus: const Value(VoiceLogStatus.parsed),
          errorNote: const Value(null),
          retryCount: Value(retryCount),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Workouts CRUD & Aggregates
  // ---------------------------------------------------------------------------

  Future<List<WorkoutSet>> getWorkoutSetsForDate(String loggedDate) {
    return (select(workoutSets)
          ..where((t) => t.loggedDate.equals(loggedDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Stream<List<WorkoutSet>> watchWorkoutSetsForDate(String loggedDate) {
    return (select(workoutSets)
          ..where((t) => t.loggedDate.equals(loggedDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<void> updateWorkoutSet({
    required int id,
    required String exerciseName,
    required int setNumber,
    required double weightKg,
    required int reps,
  }) async {
    await (update(workoutSets)..where((t) => t.id.equals(id))).write(
      WorkoutSetsCompanion(
        exerciseName: Value(exerciseName.trim()),
        setNumber: Value(setNumber),
        weightKg: Value(weightKg),
        reps: Value(reps),
        isEdited: const Value(true),
      ),
    );
  }

  Future<void> deleteWorkoutSet(int id) {
    return (delete(workoutSets)..where((t) => t.id.equals(id))).go();
  }

  /// Inserts a workout set directly (e.g. manual add or resolving a `needs_review` log).
  Future<int> insertManualWorkoutSet({
    required String loggedDate,
    required String exerciseName,
    required int setNumber,
    required double weightKg,
    required int reps,
    int? logId,
  }) {
    return transaction(() async {
      final id = await into(workoutSets).insert(
        WorkoutSetsCompanion.insert(
          logId: Value(logId),
          loggedDate: loggedDate,
          exerciseName: exerciseName.trim(),
          setNumber: setNumber,
          weightKg: weightKg,
          reps: reps,
          isEdited: const Value(true),
        ),
      );
      if (logId != null) {
        await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
          const RawVoiceLogsCompanion(
            parseStatus: Value(VoiceLogStatus.parsed),
            errorNote: Value(null),
          ),
        );
      }
      return id;
    });
  }

  /// Streams all workout sets whose `loggedDate` (`YYYY-MM-DD`) falls in `[startDate, endDate]`.
  Stream<List<WorkoutSet>> watchWorkoutSetsInRange(
    String startDate,
    String endDate,
  ) {
    return (select(workoutSets)
          ..where(
            (t) =>
                t.loggedDate.isBiggerOrEqualValue(startDate) &
                t.loggedDate.isSmallerOrEqualValue(endDate),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  /// Returns the latest `YYYY-MM-DD` date that has either a workout set or diet entry.
  Future<String?> getMostRecentLoggedDate() async {
    final latestWorkout = await (select(workoutSets)
          ..orderBy([(t) => OrderingTerm.desc(t.loggedDate)])
          ..limit(1))
        .getSingleOrNull();
    final latestDiet = await (select(dietEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.loggedDate)])
          ..limit(1))
        .getSingleOrNull();

    final wDate = latestWorkout?.loggedDate;
    final dDate = latestDiet?.loggedDate;
    if (wDate == null) return dDate;
    if (dDate == null) return wDate;
    return wDate.compareTo(dDate) >= 0 ? wDate : dDate;
  }

  // ---------------------------------------------------------------------------
  // Diet Entries CRUD & Deterministic Macro Math
  // ---------------------------------------------------------------------------

  Future<List<DietEntry>> getDietEntriesForDate(String loggedDate) {
    return (select(dietEntries)
          ..where((t) => t.loggedDate.equals(loggedDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  Stream<List<DietEntry>> watchDietEntriesForDate(String loggedDate) {
    return (select(dietEntries)
          ..where((t) => t.loggedDate.equals(loggedDate))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  Future<MacroTotals> getDailyMacroTotals(String loggedDate) async {
    final entries = await getDietEntriesForDate(loggedDate);
    return MacroTotals.fromEntries(entries);
  }

  Future<Map<String, MacroTotals>> getMealSlotMacroTotals(
    String loggedDate,
  ) async {
    final entries = await getDietEntriesForDate(loggedDate);
    final grouped = <String, List<DietEntry>>{
      'breakfast': [],
      'lunch': [],
      'snacks': [],
      'dinner': [],
    };
    for (final e in entries) {
      grouped.putIfAbsent(e.mealSlot, () => []).add(e);
    }
    return grouped.map(
      (slot, list) => MapEntry(slot, MacroTotals.fromEntries(list)),
    );
  }

  Future<void> updateDietEntry({
    required int id,
    required String mealSlot,
    required String itemName,
    required String quantityLabel,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) async {
    await (update(dietEntries)..where((t) => t.id.equals(id))).write(
      DietEntriesCompanion(
        mealSlot: Value(mealSlot),
        itemName: Value(itemName.trim()),
        quantityLabel: Value(quantityLabel.trim()),
        kcal: Value(kcal),
        proteinG: Value(proteinG),
        carbsG: Value(carbsG),
        fatG: Value(fatG),
        isEdited: const Value(true),
      ),
    );
  }

  Future<void> deleteDietEntry(int id) {
    return (delete(dietEntries)..where((t) => t.id.equals(id))).go();
  }

  /// Inserts a diet entry directly (e.g. manual add or resolving a `needs_review` log).
  Future<int> insertManualDietEntry({
    required String loggedDate,
    required String mealSlot,
    required String itemName,
    required String quantityLabel,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    int? logId,
  }) {
    return transaction(() async {
      final id = await into(dietEntries).insert(
        DietEntriesCompanion.insert(
          logId: Value(logId),
          loggedDate: loggedDate,
          mealSlot: mealSlot,
          itemName: itemName.trim(),
          quantityLabel: quantityLabel.trim(),
          kcal: kcal,
          proteinG: proteinG,
          carbsG: carbsG,
          fatG: fatG,
          isEdited: const Value(true),
        ),
      );
      if (logId != null) {
        await (update(rawVoiceLogs)..where((t) => t.id.equals(logId))).write(
          const RawVoiceLogsCompanion(
            parseStatus: Value(VoiceLogStatus.parsed),
            errorNote: Value(null),
          ),
        );
      }
      return id;
    });
  }

  /// Streams all diet entries whose `loggedDate` (`YYYY-MM-DD`) falls in `[startDate, endDate]`.
  Stream<List<DietEntry>> watchDietEntriesInRange(
    String startDate,
    String endDate,
  ) {
    return (select(dietEntries)
          ..where(
            (t) =>
                t.loggedDate.isBiggerOrEqualValue(startDate) &
                t.loggedDate.isSmallerOrEqualValue(endDate),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .watch();
  }

  /// Dismisses a `needs_review` raw voice log permanently.
  Future<void> deleteVoiceLog(int id) {
    return (delete(rawVoiceLogs)..where((t) => t.id.equals(id))).go();
  }

  // ---------------------------------------------------------------------------
  // Personal Staples CRUD (FR-11) -> Prompt Injection
  // ---------------------------------------------------------------------------

  Future<List<PersonalStapleRecord>> getAllPersonalStaples() {
    return (select(personalStaples)
          ..orderBy([(t) => OrderingTerm.asc(t.triggerPhrase)]))
        .get();
  }

  Stream<List<PersonalStapleRecord>> watchPersonalStaples() {
    return (select(personalStaples)
          ..orderBy([(t) => OrderingTerm.asc(t.triggerPhrase)]))
        .watch();
  }

  Future<int> upsertPersonalStaple({
    required String triggerPhrase,
    required String canonicalName,
    required String defaultQuantity,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) {
    final normalized = triggerPhrase.trim().toLowerCase();
    return into(personalStaples).insertOnConflictUpdate(
      PersonalStaplesCompanion.insert(
        triggerPhrase: normalized,
        canonicalName: canonicalName.trim(),
        defaultQuantity: defaultQuantity.trim(),
        kcal: kcal,
        proteinG: proteinG,
        carbsG: carbsG,
        fatG: fatG,
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deletePersonalStaple(int id) {
    return (delete(personalStaples)..where((t) => t.id.equals(id))).go();
  }

  /// Formats stored staples into the exact [PersonalStaple] prompt payload
  /// expected by [GemmaExtractionService].
  Future<List<PersonalStaple>> getPromptStaples() async {
    final rows = await getAllPersonalStaples();
    return rows
        .map(
          (r) => PersonalStaple(
            triggerPhrase: r.triggerPhrase,
            definitionText:
                '${r.canonicalName} (1 serving): '
                '${r.kcal.toStringAsFixed(0)} kcal, '
                '${r.proteinG.toStringAsFixed(1)}g P, '
                '${r.carbsG.toStringAsFixed(1)}g C, '
                '${r.fatG.toStringAsFixed(1)}g F',
          ),
        )
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Key-Value Preferences (Timer Persistence, Queue Mode, Alert Prefs)
  // ---------------------------------------------------------------------------

  Future<String?> getPreference(String key) async {
    final row = await (select(appPreferences)
          ..where((t) => t.prefKey.equals(key)))
        .getSingleOrNull();
    return row?.prefValue;
  }

  Future<void> setPreference(String key, String value) async {
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(prefKey: key, prefValue: value),
    );
  }

  Future<void> deletePreference(String key) async {
    await (delete(appPreferences)..where((t) => t.prefKey.equals(key))).go();
  }

  // ---------------------------------------------------------------------------
  // Body Check-Ins & Lifetime Activity Streams (Profile Growth & Heatmap)
  // ---------------------------------------------------------------------------

  Stream<List<BodyCheckIn>> watchBodyCheckIns() {
    return (select(bodyCheckIns)
          ..orderBy([(t) => OrderingTerm.asc(t.loggedDate)]))
        .watch();
  }

  Future<List<BodyCheckIn>> getAllBodyCheckIns() {
    return (select(bodyCheckIns)
          ..orderBy([(t) => OrderingTerm.asc(t.loggedDate)]))
        .get();
  }

  Future<int> upsertBodyCheckIn({
    required String loggedDate,
    required double weightKg,
    double? bodyFatPct,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final existing = await (select(bodyCheckIns)
          ..where((t) => t.loggedDate.equals(loggedDate)))
        .getSingleOrNull();
    if (existing != null) {
      await (update(bodyCheckIns)..where((t) => t.id.equals(existing.id)))
          .write(
        BodyCheckInsCompanion(
          weightKg: Value(weightKg),
          bodyFatPct: Value(bodyFatPct),
          note: Value(
            trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
          ),
        ),
      );
      return existing.id;
    }
    return into(bodyCheckIns).insert(
      BodyCheckInsCompanion.insert(
        loggedDate: loggedDate,
        weightKg: weightKg,
        bodyFatPct: Value(bodyFatPct),
        note: Value(
          trimmedNote == null || trimmedNote.isEmpty ? null : trimmedNote,
        ),
      ),
    );
  }

  Future<void> deleteBodyCheckIn(int id) {
    return (delete(bodyCheckIns)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<WorkoutSet>> watchAllWorkoutSets() {
    return (select(workoutSets)
          ..orderBy([(t) => OrderingTerm.asc(t.loggedDate)]))
        .watch();
  }

  Stream<List<DietEntry>> watchAllDietEntries() {
    return (select(dietEntries)
          ..orderBy([(t) => OrderingTerm.asc(t.loggedDate)]))
        .watch();
  }
}
