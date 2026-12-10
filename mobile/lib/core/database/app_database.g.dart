// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RawVoiceLogsTable extends RawVoiceLogs
    with TableInfo<$RawVoiceLogsTable, RawVoiceLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RawVoiceLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<DateTime> capturedAt = GeneratedColumn<DateTime>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawTranscriptMeta = const VerificationMeta(
    'rawTranscript',
  );
  @override
  late final GeneratedColumn<String> rawTranscript = GeneratedColumn<String>(
    'raw_transcript',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sttModelMeta = const VerificationMeta(
    'sttModel',
  );
  @override
  late final GeneratedColumn<String> sttModel = GeneratedColumn<String>(
    'stt_model',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sttLatencyMsMeta = const VerificationMeta(
    'sttLatencyMs',
  );
  @override
  late final GeneratedColumn<int> sttLatencyMs = GeneratedColumn<int>(
    'stt_latency_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _parseStatusMeta = const VerificationMeta(
    'parseStatus',
  );
  @override
  late final GeneratedColumn<String> parseStatus = GeneratedColumn<String>(
    'parse_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(VoiceLogStatus.pending),
  );
  static const VerificationMeta _errorNoteMeta = const VerificationMeta(
    'errorNote',
  );
  @override
  late final GeneratedColumn<String> errorNote = GeneratedColumn<String>(
    'error_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    uuid,
    capturedAt,
    rawTranscript,
    sttModel,
    sttLatencyMs,
    parseStatus,
    errorNote,
    retryCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'raw_voice_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<RawVoiceLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    } else if (isInserting) {
      context.missing(_uuidMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('raw_transcript')) {
      context.handle(
        _rawTranscriptMeta,
        rawTranscript.isAcceptableOrUnknown(
          data['raw_transcript']!,
          _rawTranscriptMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rawTranscriptMeta);
    }
    if (data.containsKey('stt_model')) {
      context.handle(
        _sttModelMeta,
        sttModel.isAcceptableOrUnknown(data['stt_model']!, _sttModelMeta),
      );
    } else if (isInserting) {
      context.missing(_sttModelMeta);
    }
    if (data.containsKey('stt_latency_ms')) {
      context.handle(
        _sttLatencyMsMeta,
        sttLatencyMs.isAcceptableOrUnknown(
          data['stt_latency_ms']!,
          _sttLatencyMsMeta,
        ),
      );
    }
    if (data.containsKey('parse_status')) {
      context.handle(
        _parseStatusMeta,
        parseStatus.isAcceptableOrUnknown(
          data['parse_status']!,
          _parseStatusMeta,
        ),
      );
    }
    if (data.containsKey('error_note')) {
      context.handle(
        _errorNoteMeta,
        errorNote.isAcceptableOrUnknown(data['error_note']!, _errorNoteMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RawVoiceLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RawVoiceLog(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}captured_at'],
      )!,
      rawTranscript: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_transcript'],
      )!,
      sttModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stt_model'],
      )!,
      sttLatencyMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}stt_latency_ms'],
      )!,
      parseStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parse_status'],
      )!,
      errorNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_note'],
      ),
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
    );
  }

  @override
  $RawVoiceLogsTable createAlias(String alias) {
    return $RawVoiceLogsTable(attachedDatabase, alias);
  }
}

class RawVoiceLog extends DataClass implements Insertable<RawVoiceLog> {
  final int id;
  final String uuid;
  final DateTime capturedAt;
  final String rawTranscript;
  final String sttModel;
  final int sttLatencyMs;
  final String parseStatus;
  final String? errorNote;
  final int retryCount;
  const RawVoiceLog({
    required this.id,
    required this.uuid,
    required this.capturedAt,
    required this.rawTranscript,
    required this.sttModel,
    required this.sttLatencyMs,
    required this.parseStatus,
    this.errorNote,
    required this.retryCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['uuid'] = Variable<String>(uuid);
    map['captured_at'] = Variable<DateTime>(capturedAt);
    map['raw_transcript'] = Variable<String>(rawTranscript);
    map['stt_model'] = Variable<String>(sttModel);
    map['stt_latency_ms'] = Variable<int>(sttLatencyMs);
    map['parse_status'] = Variable<String>(parseStatus);
    if (!nullToAbsent || errorNote != null) {
      map['error_note'] = Variable<String>(errorNote);
    }
    map['retry_count'] = Variable<int>(retryCount);
    return map;
  }

  RawVoiceLogsCompanion toCompanion(bool nullToAbsent) {
    return RawVoiceLogsCompanion(
      id: Value(id),
      uuid: Value(uuid),
      capturedAt: Value(capturedAt),
      rawTranscript: Value(rawTranscript),
      sttModel: Value(sttModel),
      sttLatencyMs: Value(sttLatencyMs),
      parseStatus: Value(parseStatus),
      errorNote: errorNote == null && nullToAbsent
          ? const Value.absent()
          : Value(errorNote),
      retryCount: Value(retryCount),
    );
  }

  factory RawVoiceLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RawVoiceLog(
      id: serializer.fromJson<int>(json['id']),
      uuid: serializer.fromJson<String>(json['uuid']),
      capturedAt: serializer.fromJson<DateTime>(json['capturedAt']),
      rawTranscript: serializer.fromJson<String>(json['rawTranscript']),
      sttModel: serializer.fromJson<String>(json['sttModel']),
      sttLatencyMs: serializer.fromJson<int>(json['sttLatencyMs']),
      parseStatus: serializer.fromJson<String>(json['parseStatus']),
      errorNote: serializer.fromJson<String?>(json['errorNote']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'uuid': serializer.toJson<String>(uuid),
      'capturedAt': serializer.toJson<DateTime>(capturedAt),
      'rawTranscript': serializer.toJson<String>(rawTranscript),
      'sttModel': serializer.toJson<String>(sttModel),
      'sttLatencyMs': serializer.toJson<int>(sttLatencyMs),
      'parseStatus': serializer.toJson<String>(parseStatus),
      'errorNote': serializer.toJson<String?>(errorNote),
      'retryCount': serializer.toJson<int>(retryCount),
    };
  }

  RawVoiceLog copyWith({
    int? id,
    String? uuid,
    DateTime? capturedAt,
    String? rawTranscript,
    String? sttModel,
    int? sttLatencyMs,
    String? parseStatus,
    Value<String?> errorNote = const Value.absent(),
    int? retryCount,
  }) => RawVoiceLog(
    id: id ?? this.id,
    uuid: uuid ?? this.uuid,
    capturedAt: capturedAt ?? this.capturedAt,
    rawTranscript: rawTranscript ?? this.rawTranscript,
    sttModel: sttModel ?? this.sttModel,
    sttLatencyMs: sttLatencyMs ?? this.sttLatencyMs,
    parseStatus: parseStatus ?? this.parseStatus,
    errorNote: errorNote.present ? errorNote.value : this.errorNote,
    retryCount: retryCount ?? this.retryCount,
  );
  RawVoiceLog copyWithCompanion(RawVoiceLogsCompanion data) {
    return RawVoiceLog(
      id: data.id.present ? data.id.value : this.id,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      rawTranscript: data.rawTranscript.present
          ? data.rawTranscript.value
          : this.rawTranscript,
      sttModel: data.sttModel.present ? data.sttModel.value : this.sttModel,
      sttLatencyMs: data.sttLatencyMs.present
          ? data.sttLatencyMs.value
          : this.sttLatencyMs,
      parseStatus: data.parseStatus.present
          ? data.parseStatus.value
          : this.parseStatus,
      errorNote: data.errorNote.present ? data.errorNote.value : this.errorNote,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RawVoiceLog(')
          ..write('id: $id, ')
          ..write('uuid: $uuid, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('rawTranscript: $rawTranscript, ')
          ..write('sttModel: $sttModel, ')
          ..write('sttLatencyMs: $sttLatencyMs, ')
          ..write('parseStatus: $parseStatus, ')
          ..write('errorNote: $errorNote, ')
          ..write('retryCount: $retryCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    uuid,
    capturedAt,
    rawTranscript,
    sttModel,
    sttLatencyMs,
    parseStatus,
    errorNote,
    retryCount,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RawVoiceLog &&
          other.id == this.id &&
          other.uuid == this.uuid &&
          other.capturedAt == this.capturedAt &&
          other.rawTranscript == this.rawTranscript &&
          other.sttModel == this.sttModel &&
          other.sttLatencyMs == this.sttLatencyMs &&
          other.parseStatus == this.parseStatus &&
          other.errorNote == this.errorNote &&
          other.retryCount == this.retryCount);
}

class RawVoiceLogsCompanion extends UpdateCompanion<RawVoiceLog> {
  final Value<int> id;
  final Value<String> uuid;
  final Value<DateTime> capturedAt;
  final Value<String> rawTranscript;
  final Value<String> sttModel;
  final Value<int> sttLatencyMs;
  final Value<String> parseStatus;
  final Value<String?> errorNote;
  final Value<int> retryCount;
  const RawVoiceLogsCompanion({
    this.id = const Value.absent(),
    this.uuid = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.rawTranscript = const Value.absent(),
    this.sttModel = const Value.absent(),
    this.sttLatencyMs = const Value.absent(),
    this.parseStatus = const Value.absent(),
    this.errorNote = const Value.absent(),
    this.retryCount = const Value.absent(),
  });
  RawVoiceLogsCompanion.insert({
    this.id = const Value.absent(),
    required String uuid,
    required DateTime capturedAt,
    required String rawTranscript,
    required String sttModel,
    this.sttLatencyMs = const Value.absent(),
    this.parseStatus = const Value.absent(),
    this.errorNote = const Value.absent(),
    this.retryCount = const Value.absent(),
  }) : uuid = Value(uuid),
       capturedAt = Value(capturedAt),
       rawTranscript = Value(rawTranscript),
       sttModel = Value(sttModel);
  static Insertable<RawVoiceLog> custom({
    Expression<int>? id,
    Expression<String>? uuid,
    Expression<DateTime>? capturedAt,
    Expression<String>? rawTranscript,
    Expression<String>? sttModel,
    Expression<int>? sttLatencyMs,
    Expression<String>? parseStatus,
    Expression<String>? errorNote,
    Expression<int>? retryCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (uuid != null) 'uuid': uuid,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (rawTranscript != null) 'raw_transcript': rawTranscript,
      if (sttModel != null) 'stt_model': sttModel,
      if (sttLatencyMs != null) 'stt_latency_ms': sttLatencyMs,
      if (parseStatus != null) 'parse_status': parseStatus,
      if (errorNote != null) 'error_note': errorNote,
      if (retryCount != null) 'retry_count': retryCount,
    });
  }

  RawVoiceLogsCompanion copyWith({
    Value<int>? id,
    Value<String>? uuid,
    Value<DateTime>? capturedAt,
    Value<String>? rawTranscript,
    Value<String>? sttModel,
    Value<int>? sttLatencyMs,
    Value<String>? parseStatus,
    Value<String?>? errorNote,
    Value<int>? retryCount,
  }) {
    return RawVoiceLogsCompanion(
      id: id ?? this.id,
      uuid: uuid ?? this.uuid,
      capturedAt: capturedAt ?? this.capturedAt,
      rawTranscript: rawTranscript ?? this.rawTranscript,
      sttModel: sttModel ?? this.sttModel,
      sttLatencyMs: sttLatencyMs ?? this.sttLatencyMs,
      parseStatus: parseStatus ?? this.parseStatus,
      errorNote: errorNote ?? this.errorNote,
      retryCount: retryCount ?? this.retryCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<DateTime>(capturedAt.value);
    }
    if (rawTranscript.present) {
      map['raw_transcript'] = Variable<String>(rawTranscript.value);
    }
    if (sttModel.present) {
      map['stt_model'] = Variable<String>(sttModel.value);
    }
    if (sttLatencyMs.present) {
      map['stt_latency_ms'] = Variable<int>(sttLatencyMs.value);
    }
    if (parseStatus.present) {
      map['parse_status'] = Variable<String>(parseStatus.value);
    }
    if (errorNote.present) {
      map['error_note'] = Variable<String>(errorNote.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RawVoiceLogsCompanion(')
          ..write('id: $id, ')
          ..write('uuid: $uuid, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('rawTranscript: $rawTranscript, ')
          ..write('sttModel: $sttModel, ')
          ..write('sttLatencyMs: $sttLatencyMs, ')
          ..write('parseStatus: $parseStatus, ')
          ..write('errorNote: $errorNote, ')
          ..write('retryCount: $retryCount')
          ..write(')'))
        .toString();
  }
}

class $WorkoutSetsTable extends WorkoutSets
    with TableInfo<$WorkoutSetsTable, WorkoutSet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorkoutSetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _logIdMeta = const VerificationMeta('logId');
  @override
  late final GeneratedColumn<int> logId = GeneratedColumn<int>(
    'log_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedDateMeta = const VerificationMeta(
    'loggedDate',
  );
  @override
  late final GeneratedColumn<String> loggedDate = GeneratedColumn<String>(
    'logged_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _exerciseNameMeta = const VerificationMeta(
    'exerciseName',
  );
  @override
  late final GeneratedColumn<String> exerciseName = GeneratedColumn<String>(
    'exercise_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _setNumberMeta = const VerificationMeta(
    'setNumber',
  );
  @override
  late final GeneratedColumn<int> setNumber = GeneratedColumn<int>(
    'set_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta(
    'weightKg',
  );
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isEditedMeta = const VerificationMeta(
    'isEdited',
  );
  @override
  late final GeneratedColumn<bool> isEdited = GeneratedColumn<bool>(
    'is_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    logId,
    loggedDate,
    exerciseName,
    setNumber,
    weightKg,
    reps,
    isEdited,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'workout_sets';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorkoutSet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('log_id')) {
      context.handle(
        _logIdMeta,
        logId.isAcceptableOrUnknown(data['log_id']!, _logIdMeta),
      );
    }
    if (data.containsKey('logged_date')) {
      context.handle(
        _loggedDateMeta,
        loggedDate.isAcceptableOrUnknown(data['logged_date']!, _loggedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedDateMeta);
    }
    if (data.containsKey('exercise_name')) {
      context.handle(
        _exerciseNameMeta,
        exerciseName.isAcceptableOrUnknown(
          data['exercise_name']!,
          _exerciseNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exerciseNameMeta);
    }
    if (data.containsKey('set_number')) {
      context.handle(
        _setNumberMeta,
        setNumber.isAcceptableOrUnknown(data['set_number']!, _setNumberMeta),
      );
    } else if (isInserting) {
      context.missing(_setNumberMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(
        _weightKgMeta,
        weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta),
      );
    } else if (isInserting) {
      context.missing(_weightKgMeta);
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    } else if (isInserting) {
      context.missing(_repsMeta);
    }
    if (data.containsKey('is_edited')) {
      context.handle(
        _isEditedMeta,
        isEdited.isAcceptableOrUnknown(data['is_edited']!, _isEditedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WorkoutSet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorkoutSet(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      logId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}log_id'],
      ),
      loggedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logged_date'],
      )!,
      exerciseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_name'],
      )!,
      setNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}set_number'],
      )!,
      weightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_kg'],
      )!,
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      isEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_edited'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $WorkoutSetsTable createAlias(String alias) {
    return $WorkoutSetsTable(attachedDatabase, alias);
  }
}

class WorkoutSet extends DataClass implements Insertable<WorkoutSet> {
  final int id;
  final int? logId;
  final String loggedDate;
  final String exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;
  final bool isEdited;
  final DateTime createdAt;
  const WorkoutSet({
    required this.id,
    this.logId,
    required this.loggedDate,
    required this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    required this.isEdited,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || logId != null) {
      map['log_id'] = Variable<int>(logId);
    }
    map['logged_date'] = Variable<String>(loggedDate);
    map['exercise_name'] = Variable<String>(exerciseName);
    map['set_number'] = Variable<int>(setNumber);
    map['weight_kg'] = Variable<double>(weightKg);
    map['reps'] = Variable<int>(reps);
    map['is_edited'] = Variable<bool>(isEdited);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  WorkoutSetsCompanion toCompanion(bool nullToAbsent) {
    return WorkoutSetsCompanion(
      id: Value(id),
      logId: logId == null && nullToAbsent
          ? const Value.absent()
          : Value(logId),
      loggedDate: Value(loggedDate),
      exerciseName: Value(exerciseName),
      setNumber: Value(setNumber),
      weightKg: Value(weightKg),
      reps: Value(reps),
      isEdited: Value(isEdited),
      createdAt: Value(createdAt),
    );
  }

  factory WorkoutSet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorkoutSet(
      id: serializer.fromJson<int>(json['id']),
      logId: serializer.fromJson<int?>(json['logId']),
      loggedDate: serializer.fromJson<String>(json['loggedDate']),
      exerciseName: serializer.fromJson<String>(json['exerciseName']),
      setNumber: serializer.fromJson<int>(json['setNumber']),
      weightKg: serializer.fromJson<double>(json['weightKg']),
      reps: serializer.fromJson<int>(json['reps']),
      isEdited: serializer.fromJson<bool>(json['isEdited']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'logId': serializer.toJson<int?>(logId),
      'loggedDate': serializer.toJson<String>(loggedDate),
      'exerciseName': serializer.toJson<String>(exerciseName),
      'setNumber': serializer.toJson<int>(setNumber),
      'weightKg': serializer.toJson<double>(weightKg),
      'reps': serializer.toJson<int>(reps),
      'isEdited': serializer.toJson<bool>(isEdited),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  WorkoutSet copyWith({
    int? id,
    Value<int?> logId = const Value.absent(),
    String? loggedDate,
    String? exerciseName,
    int? setNumber,
    double? weightKg,
    int? reps,
    bool? isEdited,
    DateTime? createdAt,
  }) => WorkoutSet(
    id: id ?? this.id,
    logId: logId.present ? logId.value : this.logId,
    loggedDate: loggedDate ?? this.loggedDate,
    exerciseName: exerciseName ?? this.exerciseName,
    setNumber: setNumber ?? this.setNumber,
    weightKg: weightKg ?? this.weightKg,
    reps: reps ?? this.reps,
    isEdited: isEdited ?? this.isEdited,
    createdAt: createdAt ?? this.createdAt,
  );
  WorkoutSet copyWithCompanion(WorkoutSetsCompanion data) {
    return WorkoutSet(
      id: data.id.present ? data.id.value : this.id,
      logId: data.logId.present ? data.logId.value : this.logId,
      loggedDate: data.loggedDate.present
          ? data.loggedDate.value
          : this.loggedDate,
      exerciseName: data.exerciseName.present
          ? data.exerciseName.value
          : this.exerciseName,
      setNumber: data.setNumber.present ? data.setNumber.value : this.setNumber,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      reps: data.reps.present ? data.reps.value : this.reps,
      isEdited: data.isEdited.present ? data.isEdited.value : this.isEdited,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSet(')
          ..write('id: $id, ')
          ..write('logId: $logId, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('exerciseName: $exerciseName, ')
          ..write('setNumber: $setNumber, ')
          ..write('weightKg: $weightKg, ')
          ..write('reps: $reps, ')
          ..write('isEdited: $isEdited, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    logId,
    loggedDate,
    exerciseName,
    setNumber,
    weightKg,
    reps,
    isEdited,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorkoutSet &&
          other.id == this.id &&
          other.logId == this.logId &&
          other.loggedDate == this.loggedDate &&
          other.exerciseName == this.exerciseName &&
          other.setNumber == this.setNumber &&
          other.weightKg == this.weightKg &&
          other.reps == this.reps &&
          other.isEdited == this.isEdited &&
          other.createdAt == this.createdAt);
}

class WorkoutSetsCompanion extends UpdateCompanion<WorkoutSet> {
  final Value<int> id;
  final Value<int?> logId;
  final Value<String> loggedDate;
  final Value<String> exerciseName;
  final Value<int> setNumber;
  final Value<double> weightKg;
  final Value<int> reps;
  final Value<bool> isEdited;
  final Value<DateTime> createdAt;
  const WorkoutSetsCompanion({
    this.id = const Value.absent(),
    this.logId = const Value.absent(),
    this.loggedDate = const Value.absent(),
    this.exerciseName = const Value.absent(),
    this.setNumber = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.reps = const Value.absent(),
    this.isEdited = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  WorkoutSetsCompanion.insert({
    this.id = const Value.absent(),
    this.logId = const Value.absent(),
    required String loggedDate,
    required String exerciseName,
    required int setNumber,
    required double weightKg,
    required int reps,
    this.isEdited = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : loggedDate = Value(loggedDate),
       exerciseName = Value(exerciseName),
       setNumber = Value(setNumber),
       weightKg = Value(weightKg),
       reps = Value(reps);
  static Insertable<WorkoutSet> custom({
    Expression<int>? id,
    Expression<int>? logId,
    Expression<String>? loggedDate,
    Expression<String>? exerciseName,
    Expression<int>? setNumber,
    Expression<double>? weightKg,
    Expression<int>? reps,
    Expression<bool>? isEdited,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (logId != null) 'log_id': logId,
      if (loggedDate != null) 'logged_date': loggedDate,
      if (exerciseName != null) 'exercise_name': exerciseName,
      if (setNumber != null) 'set_number': setNumber,
      if (weightKg != null) 'weight_kg': weightKg,
      if (reps != null) 'reps': reps,
      if (isEdited != null) 'is_edited': isEdited,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  WorkoutSetsCompanion copyWith({
    Value<int>? id,
    Value<int?>? logId,
    Value<String>? loggedDate,
    Value<String>? exerciseName,
    Value<int>? setNumber,
    Value<double>? weightKg,
    Value<int>? reps,
    Value<bool>? isEdited,
    Value<DateTime>? createdAt,
  }) {
    return WorkoutSetsCompanion(
      id: id ?? this.id,
      logId: logId ?? this.logId,
      loggedDate: loggedDate ?? this.loggedDate,
      exerciseName: exerciseName ?? this.exerciseName,
      setNumber: setNumber ?? this.setNumber,
      weightKg: weightKg ?? this.weightKg,
      reps: reps ?? this.reps,
      isEdited: isEdited ?? this.isEdited,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (logId.present) {
      map['log_id'] = Variable<int>(logId.value);
    }
    if (loggedDate.present) {
      map['logged_date'] = Variable<String>(loggedDate.value);
    }
    if (exerciseName.present) {
      map['exercise_name'] = Variable<String>(exerciseName.value);
    }
    if (setNumber.present) {
      map['set_number'] = Variable<int>(setNumber.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (isEdited.present) {
      map['is_edited'] = Variable<bool>(isEdited.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorkoutSetsCompanion(')
          ..write('id: $id, ')
          ..write('logId: $logId, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('exerciseName: $exerciseName, ')
          ..write('setNumber: $setNumber, ')
          ..write('weightKg: $weightKg, ')
          ..write('reps: $reps, ')
          ..write('isEdited: $isEdited, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $DietEntriesTable extends DietEntries
    with TableInfo<$DietEntriesTable, DietEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DietEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _logIdMeta = const VerificationMeta('logId');
  @override
  late final GeneratedColumn<int> logId = GeneratedColumn<int>(
    'log_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _loggedDateMeta = const VerificationMeta(
    'loggedDate',
  );
  @override
  late final GeneratedColumn<String> loggedDate = GeneratedColumn<String>(
    'logged_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mealSlotMeta = const VerificationMeta(
    'mealSlot',
  );
  @override
  late final GeneratedColumn<String> mealSlot = GeneratedColumn<String>(
    'meal_slot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityLabelMeta = const VerificationMeta(
    'quantityLabel',
  );
  @override
  late final GeneratedColumn<String> quantityLabel = GeneratedColumn<String>(
    'quantity_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  @override
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  @override
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  @override
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isEditedMeta = const VerificationMeta(
    'isEdited',
  );
  @override
  late final GeneratedColumn<bool> isEdited = GeneratedColumn<bool>(
    'is_edited',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_edited" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    logId,
    loggedDate,
    mealSlot,
    itemName,
    quantityLabel,
    kcal,
    proteinG,
    carbsG,
    fatG,
    isEdited,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'diet_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<DietEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('log_id')) {
      context.handle(
        _logIdMeta,
        logId.isAcceptableOrUnknown(data['log_id']!, _logIdMeta),
      );
    }
    if (data.containsKey('logged_date')) {
      context.handle(
        _loggedDateMeta,
        loggedDate.isAcceptableOrUnknown(data['logged_date']!, _loggedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedDateMeta);
    }
    if (data.containsKey('meal_slot')) {
      context.handle(
        _mealSlotMeta,
        mealSlot.isAcceptableOrUnknown(data['meal_slot']!, _mealSlotMeta),
      );
    } else if (isInserting) {
      context.missing(_mealSlotMeta);
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('quantity_label')) {
      context.handle(
        _quantityLabelMeta,
        quantityLabel.isAcceptableOrUnknown(
          data['quantity_label']!,
          _quantityLabelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_quantityLabelMeta);
    }
    if (data.containsKey('kcal')) {
      context.handle(
        _kcalMeta,
        kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta),
      );
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    } else if (isInserting) {
      context.missing(_carbsGMeta);
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    } else if (isInserting) {
      context.missing(_fatGMeta);
    }
    if (data.containsKey('is_edited')) {
      context.handle(
        _isEditedMeta,
        isEdited.isAcceptableOrUnknown(data['is_edited']!, _isEditedMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DietEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DietEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      logId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}log_id'],
      ),
      loggedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logged_date'],
      )!,
      mealSlot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meal_slot'],
      )!,
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      quantityLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quantity_label'],
      )!,
      kcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kcal'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      )!,
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      )!,
      isEdited: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_edited'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DietEntriesTable createAlias(String alias) {
    return $DietEntriesTable(attachedDatabase, alias);
  }
}

class DietEntry extends DataClass implements Insertable<DietEntry> {
  final int id;
  final int? logId;
  final String loggedDate;
  final String mealSlot;
  final String itemName;
  final String quantityLabel;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool isEdited;
  final DateTime createdAt;
  const DietEntry({
    required this.id,
    this.logId,
    required this.loggedDate,
    required this.mealSlot,
    required this.itemName,
    required this.quantityLabel,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.isEdited,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || logId != null) {
      map['log_id'] = Variable<int>(logId);
    }
    map['logged_date'] = Variable<String>(loggedDate);
    map['meal_slot'] = Variable<String>(mealSlot);
    map['item_name'] = Variable<String>(itemName);
    map['quantity_label'] = Variable<String>(quantityLabel);
    map['kcal'] = Variable<double>(kcal);
    map['protein_g'] = Variable<double>(proteinG);
    map['carbs_g'] = Variable<double>(carbsG);
    map['fat_g'] = Variable<double>(fatG);
    map['is_edited'] = Variable<bool>(isEdited);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DietEntriesCompanion toCompanion(bool nullToAbsent) {
    return DietEntriesCompanion(
      id: Value(id),
      logId: logId == null && nullToAbsent
          ? const Value.absent()
          : Value(logId),
      loggedDate: Value(loggedDate),
      mealSlot: Value(mealSlot),
      itemName: Value(itemName),
      quantityLabel: Value(quantityLabel),
      kcal: Value(kcal),
      proteinG: Value(proteinG),
      carbsG: Value(carbsG),
      fatG: Value(fatG),
      isEdited: Value(isEdited),
      createdAt: Value(createdAt),
    );
  }

  factory DietEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DietEntry(
      id: serializer.fromJson<int>(json['id']),
      logId: serializer.fromJson<int?>(json['logId']),
      loggedDate: serializer.fromJson<String>(json['loggedDate']),
      mealSlot: serializer.fromJson<String>(json['mealSlot']),
      itemName: serializer.fromJson<String>(json['itemName']),
      quantityLabel: serializer.fromJson<String>(json['quantityLabel']),
      kcal: serializer.fromJson<double>(json['kcal']),
      proteinG: serializer.fromJson<double>(json['proteinG']),
      carbsG: serializer.fromJson<double>(json['carbsG']),
      fatG: serializer.fromJson<double>(json['fatG']),
      isEdited: serializer.fromJson<bool>(json['isEdited']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'logId': serializer.toJson<int?>(logId),
      'loggedDate': serializer.toJson<String>(loggedDate),
      'mealSlot': serializer.toJson<String>(mealSlot),
      'itemName': serializer.toJson<String>(itemName),
      'quantityLabel': serializer.toJson<String>(quantityLabel),
      'kcal': serializer.toJson<double>(kcal),
      'proteinG': serializer.toJson<double>(proteinG),
      'carbsG': serializer.toJson<double>(carbsG),
      'fatG': serializer.toJson<double>(fatG),
      'isEdited': serializer.toJson<bool>(isEdited),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DietEntry copyWith({
    int? id,
    Value<int?> logId = const Value.absent(),
    String? loggedDate,
    String? mealSlot,
    String? itemName,
    String? quantityLabel,
    double? kcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
    bool? isEdited,
    DateTime? createdAt,
  }) => DietEntry(
    id: id ?? this.id,
    logId: logId.present ? logId.value : this.logId,
    loggedDate: loggedDate ?? this.loggedDate,
    mealSlot: mealSlot ?? this.mealSlot,
    itemName: itemName ?? this.itemName,
    quantityLabel: quantityLabel ?? this.quantityLabel,
    kcal: kcal ?? this.kcal,
    proteinG: proteinG ?? this.proteinG,
    carbsG: carbsG ?? this.carbsG,
    fatG: fatG ?? this.fatG,
    isEdited: isEdited ?? this.isEdited,
    createdAt: createdAt ?? this.createdAt,
  );
  DietEntry copyWithCompanion(DietEntriesCompanion data) {
    return DietEntry(
      id: data.id.present ? data.id.value : this.id,
      logId: data.logId.present ? data.logId.value : this.logId,
      loggedDate: data.loggedDate.present
          ? data.loggedDate.value
          : this.loggedDate,
      mealSlot: data.mealSlot.present ? data.mealSlot.value : this.mealSlot,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      quantityLabel: data.quantityLabel.present
          ? data.quantityLabel.value
          : this.quantityLabel,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      isEdited: data.isEdited.present ? data.isEdited.value : this.isEdited,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DietEntry(')
          ..write('id: $id, ')
          ..write('logId: $logId, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('mealSlot: $mealSlot, ')
          ..write('itemName: $itemName, ')
          ..write('quantityLabel: $quantityLabel, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('isEdited: $isEdited, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    logId,
    loggedDate,
    mealSlot,
    itemName,
    quantityLabel,
    kcal,
    proteinG,
    carbsG,
    fatG,
    isEdited,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DietEntry &&
          other.id == this.id &&
          other.logId == this.logId &&
          other.loggedDate == this.loggedDate &&
          other.mealSlot == this.mealSlot &&
          other.itemName == this.itemName &&
          other.quantityLabel == this.quantityLabel &&
          other.kcal == this.kcal &&
          other.proteinG == this.proteinG &&
          other.carbsG == this.carbsG &&
          other.fatG == this.fatG &&
          other.isEdited == this.isEdited &&
          other.createdAt == this.createdAt);
}

class DietEntriesCompanion extends UpdateCompanion<DietEntry> {
  final Value<int> id;
  final Value<int?> logId;
  final Value<String> loggedDate;
  final Value<String> mealSlot;
  final Value<String> itemName;
  final Value<String> quantityLabel;
  final Value<double> kcal;
  final Value<double> proteinG;
  final Value<double> carbsG;
  final Value<double> fatG;
  final Value<bool> isEdited;
  final Value<DateTime> createdAt;
  const DietEntriesCompanion({
    this.id = const Value.absent(),
    this.logId = const Value.absent(),
    this.loggedDate = const Value.absent(),
    this.mealSlot = const Value.absent(),
    this.itemName = const Value.absent(),
    this.quantityLabel = const Value.absent(),
    this.kcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.isEdited = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DietEntriesCompanion.insert({
    this.id = const Value.absent(),
    this.logId = const Value.absent(),
    required String loggedDate,
    required String mealSlot,
    required String itemName,
    required String quantityLabel,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    this.isEdited = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : loggedDate = Value(loggedDate),
       mealSlot = Value(mealSlot),
       itemName = Value(itemName),
       quantityLabel = Value(quantityLabel),
       kcal = Value(kcal),
       proteinG = Value(proteinG),
       carbsG = Value(carbsG),
       fatG = Value(fatG);
  static Insertable<DietEntry> custom({
    Expression<int>? id,
    Expression<int>? logId,
    Expression<String>? loggedDate,
    Expression<String>? mealSlot,
    Expression<String>? itemName,
    Expression<String>? quantityLabel,
    Expression<double>? kcal,
    Expression<double>? proteinG,
    Expression<double>? carbsG,
    Expression<double>? fatG,
    Expression<bool>? isEdited,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (logId != null) 'log_id': logId,
      if (loggedDate != null) 'logged_date': loggedDate,
      if (mealSlot != null) 'meal_slot': mealSlot,
      if (itemName != null) 'item_name': itemName,
      if (quantityLabel != null) 'quantity_label': quantityLabel,
      if (kcal != null) 'kcal': kcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (fatG != null) 'fat_g': fatG,
      if (isEdited != null) 'is_edited': isEdited,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DietEntriesCompanion copyWith({
    Value<int>? id,
    Value<int?>? logId,
    Value<String>? loggedDate,
    Value<String>? mealSlot,
    Value<String>? itemName,
    Value<String>? quantityLabel,
    Value<double>? kcal,
    Value<double>? proteinG,
    Value<double>? carbsG,
    Value<double>? fatG,
    Value<bool>? isEdited,
    Value<DateTime>? createdAt,
  }) {
    return DietEntriesCompanion(
      id: id ?? this.id,
      logId: logId ?? this.logId,
      loggedDate: loggedDate ?? this.loggedDate,
      mealSlot: mealSlot ?? this.mealSlot,
      itemName: itemName ?? this.itemName,
      quantityLabel: quantityLabel ?? this.quantityLabel,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      isEdited: isEdited ?? this.isEdited,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (logId.present) {
      map['log_id'] = Variable<int>(logId.value);
    }
    if (loggedDate.present) {
      map['logged_date'] = Variable<String>(loggedDate.value);
    }
    if (mealSlot.present) {
      map['meal_slot'] = Variable<String>(mealSlot.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (quantityLabel.present) {
      map['quantity_label'] = Variable<String>(quantityLabel.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (isEdited.present) {
      map['is_edited'] = Variable<bool>(isEdited.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DietEntriesCompanion(')
          ..write('id: $id, ')
          ..write('logId: $logId, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('mealSlot: $mealSlot, ')
          ..write('itemName: $itemName, ')
          ..write('quantityLabel: $quantityLabel, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('isEdited: $isEdited, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $PersonalStaplesTable extends PersonalStaples
    with TableInfo<$PersonalStaplesTable, PersonalStapleRecord> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonalStaplesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _triggerPhraseMeta = const VerificationMeta(
    'triggerPhrase',
  );
  @override
  late final GeneratedColumn<String> triggerPhrase = GeneratedColumn<String>(
    'trigger_phrase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _canonicalNameMeta = const VerificationMeta(
    'canonicalName',
  );
  @override
  late final GeneratedColumn<String> canonicalName = GeneratedColumn<String>(
    'canonical_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defaultQuantityMeta = const VerificationMeta(
    'defaultQuantity',
  );
  @override
  late final GeneratedColumn<String> defaultQuantity = GeneratedColumn<String>(
    'default_quantity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kcalMeta = const VerificationMeta('kcal');
  @override
  late final GeneratedColumn<double> kcal = GeneratedColumn<double>(
    'kcal',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _proteinGMeta = const VerificationMeta(
    'proteinG',
  );
  @override
  late final GeneratedColumn<double> proteinG = GeneratedColumn<double>(
    'protein_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _carbsGMeta = const VerificationMeta('carbsG');
  @override
  late final GeneratedColumn<double> carbsG = GeneratedColumn<double>(
    'carbs_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fatGMeta = const VerificationMeta('fatG');
  @override
  late final GeneratedColumn<double> fatG = GeneratedColumn<double>(
    'fat_g',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    triggerPhrase,
    canonicalName,
    defaultQuantity,
    kcal,
    proteinG,
    carbsG,
    fatG,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'personal_staples';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonalStapleRecord> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('trigger_phrase')) {
      context.handle(
        _triggerPhraseMeta,
        triggerPhrase.isAcceptableOrUnknown(
          data['trigger_phrase']!,
          _triggerPhraseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_triggerPhraseMeta);
    }
    if (data.containsKey('canonical_name')) {
      context.handle(
        _canonicalNameMeta,
        canonicalName.isAcceptableOrUnknown(
          data['canonical_name']!,
          _canonicalNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_canonicalNameMeta);
    }
    if (data.containsKey('default_quantity')) {
      context.handle(
        _defaultQuantityMeta,
        defaultQuantity.isAcceptableOrUnknown(
          data['default_quantity']!,
          _defaultQuantityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_defaultQuantityMeta);
    }
    if (data.containsKey('kcal')) {
      context.handle(
        _kcalMeta,
        kcal.isAcceptableOrUnknown(data['kcal']!, _kcalMeta),
      );
    } else if (isInserting) {
      context.missing(_kcalMeta);
    }
    if (data.containsKey('protein_g')) {
      context.handle(
        _proteinGMeta,
        proteinG.isAcceptableOrUnknown(data['protein_g']!, _proteinGMeta),
      );
    } else if (isInserting) {
      context.missing(_proteinGMeta);
    }
    if (data.containsKey('carbs_g')) {
      context.handle(
        _carbsGMeta,
        carbsG.isAcceptableOrUnknown(data['carbs_g']!, _carbsGMeta),
      );
    } else if (isInserting) {
      context.missing(_carbsGMeta);
    }
    if (data.containsKey('fat_g')) {
      context.handle(
        _fatGMeta,
        fatG.isAcceptableOrUnknown(data['fat_g']!, _fatGMeta),
      );
    } else if (isInserting) {
      context.missing(_fatGMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersonalStapleRecord map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonalStapleRecord(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      triggerPhrase: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger_phrase'],
      )!,
      canonicalName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}canonical_name'],
      )!,
      defaultQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_quantity'],
      )!,
      kcal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}kcal'],
      )!,
      proteinG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}protein_g'],
      )!,
      carbsG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}carbs_g'],
      )!,
      fatG: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}fat_g'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $PersonalStaplesTable createAlias(String alias) {
    return $PersonalStaplesTable(attachedDatabase, alias);
  }
}

class PersonalStapleRecord extends DataClass
    implements Insertable<PersonalStapleRecord> {
  final int id;
  final String triggerPhrase;
  final String canonicalName;
  final String defaultQuantity;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final DateTime updatedAt;
  const PersonalStapleRecord({
    required this.id,
    required this.triggerPhrase,
    required this.canonicalName,
    required this.defaultQuantity,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['trigger_phrase'] = Variable<String>(triggerPhrase);
    map['canonical_name'] = Variable<String>(canonicalName);
    map['default_quantity'] = Variable<String>(defaultQuantity);
    map['kcal'] = Variable<double>(kcal);
    map['protein_g'] = Variable<double>(proteinG);
    map['carbs_g'] = Variable<double>(carbsG);
    map['fat_g'] = Variable<double>(fatG);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  PersonalStaplesCompanion toCompanion(bool nullToAbsent) {
    return PersonalStaplesCompanion(
      id: Value(id),
      triggerPhrase: Value(triggerPhrase),
      canonicalName: Value(canonicalName),
      defaultQuantity: Value(defaultQuantity),
      kcal: Value(kcal),
      proteinG: Value(proteinG),
      carbsG: Value(carbsG),
      fatG: Value(fatG),
      updatedAt: Value(updatedAt),
    );
  }

  factory PersonalStapleRecord.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonalStapleRecord(
      id: serializer.fromJson<int>(json['id']),
      triggerPhrase: serializer.fromJson<String>(json['triggerPhrase']),
      canonicalName: serializer.fromJson<String>(json['canonicalName']),
      defaultQuantity: serializer.fromJson<String>(json['defaultQuantity']),
      kcal: serializer.fromJson<double>(json['kcal']),
      proteinG: serializer.fromJson<double>(json['proteinG']),
      carbsG: serializer.fromJson<double>(json['carbsG']),
      fatG: serializer.fromJson<double>(json['fatG']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'triggerPhrase': serializer.toJson<String>(triggerPhrase),
      'canonicalName': serializer.toJson<String>(canonicalName),
      'defaultQuantity': serializer.toJson<String>(defaultQuantity),
      'kcal': serializer.toJson<double>(kcal),
      'proteinG': serializer.toJson<double>(proteinG),
      'carbsG': serializer.toJson<double>(carbsG),
      'fatG': serializer.toJson<double>(fatG),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  PersonalStapleRecord copyWith({
    int? id,
    String? triggerPhrase,
    String? canonicalName,
    String? defaultQuantity,
    double? kcal,
    double? proteinG,
    double? carbsG,
    double? fatG,
    DateTime? updatedAt,
  }) => PersonalStapleRecord(
    id: id ?? this.id,
    triggerPhrase: triggerPhrase ?? this.triggerPhrase,
    canonicalName: canonicalName ?? this.canonicalName,
    defaultQuantity: defaultQuantity ?? this.defaultQuantity,
    kcal: kcal ?? this.kcal,
    proteinG: proteinG ?? this.proteinG,
    carbsG: carbsG ?? this.carbsG,
    fatG: fatG ?? this.fatG,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  PersonalStapleRecord copyWithCompanion(PersonalStaplesCompanion data) {
    return PersonalStapleRecord(
      id: data.id.present ? data.id.value : this.id,
      triggerPhrase: data.triggerPhrase.present
          ? data.triggerPhrase.value
          : this.triggerPhrase,
      canonicalName: data.canonicalName.present
          ? data.canonicalName.value
          : this.canonicalName,
      defaultQuantity: data.defaultQuantity.present
          ? data.defaultQuantity.value
          : this.defaultQuantity,
      kcal: data.kcal.present ? data.kcal.value : this.kcal,
      proteinG: data.proteinG.present ? data.proteinG.value : this.proteinG,
      carbsG: data.carbsG.present ? data.carbsG.value : this.carbsG,
      fatG: data.fatG.present ? data.fatG.value : this.fatG,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonalStapleRecord(')
          ..write('id: $id, ')
          ..write('triggerPhrase: $triggerPhrase, ')
          ..write('canonicalName: $canonicalName, ')
          ..write('defaultQuantity: $defaultQuantity, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    triggerPhrase,
    canonicalName,
    defaultQuantity,
    kcal,
    proteinG,
    carbsG,
    fatG,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonalStapleRecord &&
          other.id == this.id &&
          other.triggerPhrase == this.triggerPhrase &&
          other.canonicalName == this.canonicalName &&
          other.defaultQuantity == this.defaultQuantity &&
          other.kcal == this.kcal &&
          other.proteinG == this.proteinG &&
          other.carbsG == this.carbsG &&
          other.fatG == this.fatG &&
          other.updatedAt == this.updatedAt);
}

class PersonalStaplesCompanion extends UpdateCompanion<PersonalStapleRecord> {
  final Value<int> id;
  final Value<String> triggerPhrase;
  final Value<String> canonicalName;
  final Value<String> defaultQuantity;
  final Value<double> kcal;
  final Value<double> proteinG;
  final Value<double> carbsG;
  final Value<double> fatG;
  final Value<DateTime> updatedAt;
  const PersonalStaplesCompanion({
    this.id = const Value.absent(),
    this.triggerPhrase = const Value.absent(),
    this.canonicalName = const Value.absent(),
    this.defaultQuantity = const Value.absent(),
    this.kcal = const Value.absent(),
    this.proteinG = const Value.absent(),
    this.carbsG = const Value.absent(),
    this.fatG = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  PersonalStaplesCompanion.insert({
    this.id = const Value.absent(),
    required String triggerPhrase,
    required String canonicalName,
    required String defaultQuantity,
    required double kcal,
    required double proteinG,
    required double carbsG,
    required double fatG,
    this.updatedAt = const Value.absent(),
  }) : triggerPhrase = Value(triggerPhrase),
       canonicalName = Value(canonicalName),
       defaultQuantity = Value(defaultQuantity),
       kcal = Value(kcal),
       proteinG = Value(proteinG),
       carbsG = Value(carbsG),
       fatG = Value(fatG);
  static Insertable<PersonalStapleRecord> custom({
    Expression<int>? id,
    Expression<String>? triggerPhrase,
    Expression<String>? canonicalName,
    Expression<String>? defaultQuantity,
    Expression<double>? kcal,
    Expression<double>? proteinG,
    Expression<double>? carbsG,
    Expression<double>? fatG,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (triggerPhrase != null) 'trigger_phrase': triggerPhrase,
      if (canonicalName != null) 'canonical_name': canonicalName,
      if (defaultQuantity != null) 'default_quantity': defaultQuantity,
      if (kcal != null) 'kcal': kcal,
      if (proteinG != null) 'protein_g': proteinG,
      if (carbsG != null) 'carbs_g': carbsG,
      if (fatG != null) 'fat_g': fatG,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  PersonalStaplesCompanion copyWith({
    Value<int>? id,
    Value<String>? triggerPhrase,
    Value<String>? canonicalName,
    Value<String>? defaultQuantity,
    Value<double>? kcal,
    Value<double>? proteinG,
    Value<double>? carbsG,
    Value<double>? fatG,
    Value<DateTime>? updatedAt,
  }) {
    return PersonalStaplesCompanion(
      id: id ?? this.id,
      triggerPhrase: triggerPhrase ?? this.triggerPhrase,
      canonicalName: canonicalName ?? this.canonicalName,
      defaultQuantity: defaultQuantity ?? this.defaultQuantity,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      carbsG: carbsG ?? this.carbsG,
      fatG: fatG ?? this.fatG,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (triggerPhrase.present) {
      map['trigger_phrase'] = Variable<String>(triggerPhrase.value);
    }
    if (canonicalName.present) {
      map['canonical_name'] = Variable<String>(canonicalName.value);
    }
    if (defaultQuantity.present) {
      map['default_quantity'] = Variable<String>(defaultQuantity.value);
    }
    if (kcal.present) {
      map['kcal'] = Variable<double>(kcal.value);
    }
    if (proteinG.present) {
      map['protein_g'] = Variable<double>(proteinG.value);
    }
    if (carbsG.present) {
      map['carbs_g'] = Variable<double>(carbsG.value);
    }
    if (fatG.present) {
      map['fat_g'] = Variable<double>(fatG.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonalStaplesCompanion(')
          ..write('id: $id, ')
          ..write('triggerPhrase: $triggerPhrase, ')
          ..write('canonicalName: $canonicalName, ')
          ..write('defaultQuantity: $defaultQuantity, ')
          ..write('kcal: $kcal, ')
          ..write('proteinG: $proteinG, ')
          ..write('carbsG: $carbsG, ')
          ..write('fatG: $fatG, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $AppPreferencesTable extends AppPreferences
    with TableInfo<$AppPreferencesTable, AppPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _prefKeyMeta = const VerificationMeta(
    'prefKey',
  );
  @override
  late final GeneratedColumn<String> prefKey = GeneratedColumn<String>(
    'pref_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prefValueMeta = const VerificationMeta(
    'prefValue',
  );
  @override
  late final GeneratedColumn<String> prefValue = GeneratedColumn<String>(
    'pref_value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [prefKey, prefValue];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('pref_key')) {
      context.handle(
        _prefKeyMeta,
        prefKey.isAcceptableOrUnknown(data['pref_key']!, _prefKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_prefKeyMeta);
    }
    if (data.containsKey('pref_value')) {
      context.handle(
        _prefValueMeta,
        prefValue.isAcceptableOrUnknown(data['pref_value']!, _prefValueMeta),
      );
    } else if (isInserting) {
      context.missing(_prefValueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {prefKey};
  @override
  AppPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppPreference(
      prefKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pref_key'],
      )!,
      prefValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pref_value'],
      )!,
    );
  }

  @override
  $AppPreferencesTable createAlias(String alias) {
    return $AppPreferencesTable(attachedDatabase, alias);
  }
}

class AppPreference extends DataClass implements Insertable<AppPreference> {
  final String prefKey;
  final String prefValue;
  const AppPreference({required this.prefKey, required this.prefValue});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['pref_key'] = Variable<String>(prefKey);
    map['pref_value'] = Variable<String>(prefValue);
    return map;
  }

  AppPreferencesCompanion toCompanion(bool nullToAbsent) {
    return AppPreferencesCompanion(
      prefKey: Value(prefKey),
      prefValue: Value(prefValue),
    );
  }

  factory AppPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppPreference(
      prefKey: serializer.fromJson<String>(json['prefKey']),
      prefValue: serializer.fromJson<String>(json['prefValue']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'prefKey': serializer.toJson<String>(prefKey),
      'prefValue': serializer.toJson<String>(prefValue),
    };
  }

  AppPreference copyWith({String? prefKey, String? prefValue}) => AppPreference(
    prefKey: prefKey ?? this.prefKey,
    prefValue: prefValue ?? this.prefValue,
  );
  AppPreference copyWithCompanion(AppPreferencesCompanion data) {
    return AppPreference(
      prefKey: data.prefKey.present ? data.prefKey.value : this.prefKey,
      prefValue: data.prefValue.present ? data.prefValue.value : this.prefValue,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppPreference(')
          ..write('prefKey: $prefKey, ')
          ..write('prefValue: $prefValue')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(prefKey, prefValue);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppPreference &&
          other.prefKey == this.prefKey &&
          other.prefValue == this.prefValue);
}

class AppPreferencesCompanion extends UpdateCompanion<AppPreference> {
  final Value<String> prefKey;
  final Value<String> prefValue;
  final Value<int> rowid;
  const AppPreferencesCompanion({
    this.prefKey = const Value.absent(),
    this.prefValue = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppPreferencesCompanion.insert({
    required String prefKey,
    required String prefValue,
    this.rowid = const Value.absent(),
  }) : prefKey = Value(prefKey),
       prefValue = Value(prefValue);
  static Insertable<AppPreference> custom({
    Expression<String>? prefKey,
    Expression<String>? prefValue,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (prefKey != null) 'pref_key': prefKey,
      if (prefValue != null) 'pref_value': prefValue,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppPreferencesCompanion copyWith({
    Value<String>? prefKey,
    Value<String>? prefValue,
    Value<int>? rowid,
  }) {
    return AppPreferencesCompanion(
      prefKey: prefKey ?? this.prefKey,
      prefValue: prefValue ?? this.prefValue,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (prefKey.present) {
      map['pref_key'] = Variable<String>(prefKey.value);
    }
    if (prefValue.present) {
      map['pref_value'] = Variable<String>(prefValue.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferencesCompanion(')
          ..write('prefKey: $prefKey, ')
          ..write('prefValue: $prefValue, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $BodyCheckInsTable extends BodyCheckIns
    with TableInfo<$BodyCheckInsTable, BodyCheckIn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BodyCheckInsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _loggedDateMeta = const VerificationMeta(
    'loggedDate',
  );
  @override
  late final GeneratedColumn<String> loggedDate = GeneratedColumn<String>(
    'logged_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta(
    'weightKg',
  );
  @override
  late final GeneratedColumn<double> weightKg = GeneratedColumn<double>(
    'weight_kg',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyFatPctMeta = const VerificationMeta(
    'bodyFatPct',
  );
  @override
  late final GeneratedColumn<double> bodyFatPct = GeneratedColumn<double>(
    'body_fat_pct',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    loggedDate,
    weightKg,
    bodyFatPct,
    note,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'body_check_ins';
  @override
  VerificationContext validateIntegrity(
    Insertable<BodyCheckIn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('logged_date')) {
      context.handle(
        _loggedDateMeta,
        loggedDate.isAcceptableOrUnknown(data['logged_date']!, _loggedDateMeta),
      );
    } else if (isInserting) {
      context.missing(_loggedDateMeta);
    }
    if (data.containsKey('weight_kg')) {
      context.handle(
        _weightKgMeta,
        weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta),
      );
    } else if (isInserting) {
      context.missing(_weightKgMeta);
    }
    if (data.containsKey('body_fat_pct')) {
      context.handle(
        _bodyFatPctMeta,
        bodyFatPct.isAcceptableOrUnknown(
          data['body_fat_pct']!,
          _bodyFatPctMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BodyCheckIn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BodyCheckIn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      loggedDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logged_date'],
      )!,
      weightKg: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_kg'],
      )!,
      bodyFatPct: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}body_fat_pct'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $BodyCheckInsTable createAlias(String alias) {
    return $BodyCheckInsTable(attachedDatabase, alias);
  }
}

class BodyCheckIn extends DataClass implements Insertable<BodyCheckIn> {
  final int id;
  final String loggedDate;
  final double weightKg;
  final double? bodyFatPct;
  final String? note;
  final DateTime createdAt;
  const BodyCheckIn({
    required this.id,
    required this.loggedDate,
    required this.weightKg,
    this.bodyFatPct,
    this.note,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['logged_date'] = Variable<String>(loggedDate);
    map['weight_kg'] = Variable<double>(weightKg);
    if (!nullToAbsent || bodyFatPct != null) {
      map['body_fat_pct'] = Variable<double>(bodyFatPct);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  BodyCheckInsCompanion toCompanion(bool nullToAbsent) {
    return BodyCheckInsCompanion(
      id: Value(id),
      loggedDate: Value(loggedDate),
      weightKg: Value(weightKg),
      bodyFatPct: bodyFatPct == null && nullToAbsent
          ? const Value.absent()
          : Value(bodyFatPct),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
    );
  }

  factory BodyCheckIn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BodyCheckIn(
      id: serializer.fromJson<int>(json['id']),
      loggedDate: serializer.fromJson<String>(json['loggedDate']),
      weightKg: serializer.fromJson<double>(json['weightKg']),
      bodyFatPct: serializer.fromJson<double?>(json['bodyFatPct']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'loggedDate': serializer.toJson<String>(loggedDate),
      'weightKg': serializer.toJson<double>(weightKg),
      'bodyFatPct': serializer.toJson<double?>(bodyFatPct),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  BodyCheckIn copyWith({
    int? id,
    String? loggedDate,
    double? weightKg,
    Value<double?> bodyFatPct = const Value.absent(),
    Value<String?> note = const Value.absent(),
    DateTime? createdAt,
  }) => BodyCheckIn(
    id: id ?? this.id,
    loggedDate: loggedDate ?? this.loggedDate,
    weightKg: weightKg ?? this.weightKg,
    bodyFatPct: bodyFatPct.present ? bodyFatPct.value : this.bodyFatPct,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
  );
  BodyCheckIn copyWithCompanion(BodyCheckInsCompanion data) {
    return BodyCheckIn(
      id: data.id.present ? data.id.value : this.id,
      loggedDate: data.loggedDate.present
          ? data.loggedDate.value
          : this.loggedDate,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      bodyFatPct: data.bodyFatPct.present
          ? data.bodyFatPct.value
          : this.bodyFatPct,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BodyCheckIn(')
          ..write('id: $id, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('weightKg: $weightKg, ')
          ..write('bodyFatPct: $bodyFatPct, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, loggedDate, weightKg, bodyFatPct, note, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BodyCheckIn &&
          other.id == this.id &&
          other.loggedDate == this.loggedDate &&
          other.weightKg == this.weightKg &&
          other.bodyFatPct == this.bodyFatPct &&
          other.note == this.note &&
          other.createdAt == this.createdAt);
}

class BodyCheckInsCompanion extends UpdateCompanion<BodyCheckIn> {
  final Value<int> id;
  final Value<String> loggedDate;
  final Value<double> weightKg;
  final Value<double?> bodyFatPct;
  final Value<String?> note;
  final Value<DateTime> createdAt;
  const BodyCheckInsCompanion({
    this.id = const Value.absent(),
    this.loggedDate = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.bodyFatPct = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  BodyCheckInsCompanion.insert({
    this.id = const Value.absent(),
    required String loggedDate,
    required double weightKg,
    this.bodyFatPct = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : loggedDate = Value(loggedDate),
       weightKg = Value(weightKg);
  static Insertable<BodyCheckIn> custom({
    Expression<int>? id,
    Expression<String>? loggedDate,
    Expression<double>? weightKg,
    Expression<double>? bodyFatPct,
    Expression<String>? note,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (loggedDate != null) 'logged_date': loggedDate,
      if (weightKg != null) 'weight_kg': weightKg,
      if (bodyFatPct != null) 'body_fat_pct': bodyFatPct,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  BodyCheckInsCompanion copyWith({
    Value<int>? id,
    Value<String>? loggedDate,
    Value<double>? weightKg,
    Value<double?>? bodyFatPct,
    Value<String?>? note,
    Value<DateTime>? createdAt,
  }) {
    return BodyCheckInsCompanion(
      id: id ?? this.id,
      loggedDate: loggedDate ?? this.loggedDate,
      weightKg: weightKg ?? this.weightKg,
      bodyFatPct: bodyFatPct ?? this.bodyFatPct,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (loggedDate.present) {
      map['logged_date'] = Variable<String>(loggedDate.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<double>(weightKg.value);
    }
    if (bodyFatPct.present) {
      map['body_fat_pct'] = Variable<double>(bodyFatPct.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BodyCheckInsCompanion(')
          ..write('id: $id, ')
          ..write('loggedDate: $loggedDate, ')
          ..write('weightKg: $weightKg, ')
          ..write('bodyFatPct: $bodyFatPct, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RawVoiceLogsTable rawVoiceLogs = $RawVoiceLogsTable(this);
  late final $WorkoutSetsTable workoutSets = $WorkoutSetsTable(this);
  late final $DietEntriesTable dietEntries = $DietEntriesTable(this);
  late final $PersonalStaplesTable personalStaples = $PersonalStaplesTable(
    this,
  );
  late final $AppPreferencesTable appPreferences = $AppPreferencesTable(this);
  late final $BodyCheckInsTable bodyCheckIns = $BodyCheckInsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    rawVoiceLogs,
    workoutSets,
    dietEntries,
    personalStaples,
    appPreferences,
    bodyCheckIns,
  ];
}

typedef $$RawVoiceLogsTableCreateCompanionBuilder =
    RawVoiceLogsCompanion Function({
      Value<int> id,
      required String uuid,
      required DateTime capturedAt,
      required String rawTranscript,
      required String sttModel,
      Value<int> sttLatencyMs,
      Value<String> parseStatus,
      Value<String?> errorNote,
      Value<int> retryCount,
    });
typedef $$RawVoiceLogsTableUpdateCompanionBuilder =
    RawVoiceLogsCompanion Function({
      Value<int> id,
      Value<String> uuid,
      Value<DateTime> capturedAt,
      Value<String> rawTranscript,
      Value<String> sttModel,
      Value<int> sttLatencyMs,
      Value<String> parseStatus,
      Value<String?> errorNote,
      Value<int> retryCount,
    });

class $$RawVoiceLogsTableFilterComposer
    extends Composer<_$AppDatabase, $RawVoiceLogsTable> {
  $$RawVoiceLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawTranscript => $composableBuilder(
    column: $table.rawTranscript,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sttModel => $composableBuilder(
    column: $table.sttModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sttLatencyMs => $composableBuilder(
    column: $table.sttLatencyMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorNote => $composableBuilder(
    column: $table.errorNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RawVoiceLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $RawVoiceLogsTable> {
  $$RawVoiceLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawTranscript => $composableBuilder(
    column: $table.rawTranscript,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sttModel => $composableBuilder(
    column: $table.sttModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sttLatencyMs => $composableBuilder(
    column: $table.sttLatencyMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorNote => $composableBuilder(
    column: $table.errorNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RawVoiceLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RawVoiceLogsTable> {
  $$RawVoiceLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawTranscript => $composableBuilder(
    column: $table.rawTranscript,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sttModel =>
      $composableBuilder(column: $table.sttModel, builder: (column) => column);

  GeneratedColumn<int> get sttLatencyMs => $composableBuilder(
    column: $table.sttLatencyMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get parseStatus => $composableBuilder(
    column: $table.parseStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorNote =>
      $composableBuilder(column: $table.errorNote, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );
}

class $$RawVoiceLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RawVoiceLogsTable,
          RawVoiceLog,
          $$RawVoiceLogsTableFilterComposer,
          $$RawVoiceLogsTableOrderingComposer,
          $$RawVoiceLogsTableAnnotationComposer,
          $$RawVoiceLogsTableCreateCompanionBuilder,
          $$RawVoiceLogsTableUpdateCompanionBuilder,
          (
            RawVoiceLog,
            BaseReferences<_$AppDatabase, $RawVoiceLogsTable, RawVoiceLog>,
          ),
          RawVoiceLog,
          PrefetchHooks Function()
        > {
  $$RawVoiceLogsTableTableManager(_$AppDatabase db, $RawVoiceLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RawVoiceLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RawVoiceLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RawVoiceLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> uuid = const Value.absent(),
                Value<DateTime> capturedAt = const Value.absent(),
                Value<String> rawTranscript = const Value.absent(),
                Value<String> sttModel = const Value.absent(),
                Value<int> sttLatencyMs = const Value.absent(),
                Value<String> parseStatus = const Value.absent(),
                Value<String?> errorNote = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
              }) => RawVoiceLogsCompanion(
                id: id,
                uuid: uuid,
                capturedAt: capturedAt,
                rawTranscript: rawTranscript,
                sttModel: sttModel,
                sttLatencyMs: sttLatencyMs,
                parseStatus: parseStatus,
                errorNote: errorNote,
                retryCount: retryCount,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String uuid,
                required DateTime capturedAt,
                required String rawTranscript,
                required String sttModel,
                Value<int> sttLatencyMs = const Value.absent(),
                Value<String> parseStatus = const Value.absent(),
                Value<String?> errorNote = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
              }) => RawVoiceLogsCompanion.insert(
                id: id,
                uuid: uuid,
                capturedAt: capturedAt,
                rawTranscript: rawTranscript,
                sttModel: sttModel,
                sttLatencyMs: sttLatencyMs,
                parseStatus: parseStatus,
                errorNote: errorNote,
                retryCount: retryCount,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RawVoiceLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RawVoiceLogsTable,
      RawVoiceLog,
      $$RawVoiceLogsTableFilterComposer,
      $$RawVoiceLogsTableOrderingComposer,
      $$RawVoiceLogsTableAnnotationComposer,
      $$RawVoiceLogsTableCreateCompanionBuilder,
      $$RawVoiceLogsTableUpdateCompanionBuilder,
      (
        RawVoiceLog,
        BaseReferences<_$AppDatabase, $RawVoiceLogsTable, RawVoiceLog>,
      ),
      RawVoiceLog,
      PrefetchHooks Function()
    >;
typedef $$WorkoutSetsTableCreateCompanionBuilder =
    WorkoutSetsCompanion Function({
      Value<int> id,
      Value<int?> logId,
      required String loggedDate,
      required String exerciseName,
      required int setNumber,
      required double weightKg,
      required int reps,
      Value<bool> isEdited,
      Value<DateTime> createdAt,
    });
typedef $$WorkoutSetsTableUpdateCompanionBuilder =
    WorkoutSetsCompanion Function({
      Value<int> id,
      Value<int?> logId,
      Value<String> loggedDate,
      Value<String> exerciseName,
      Value<int> setNumber,
      Value<double> weightKg,
      Value<int> reps,
      Value<bool> isEdited,
      Value<DateTime> createdAt,
    });

class $$WorkoutSetsTableFilterComposer
    extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get logId => $composableBuilder(
    column: $table.logId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseName => $composableBuilder(
    column: $table.exerciseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get setNumber => $composableBuilder(
    column: $table.setNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEdited => $composableBuilder(
    column: $table.isEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WorkoutSetsTableOrderingComposer
    extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get logId => $composableBuilder(
    column: $table.logId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseName => $composableBuilder(
    column: $table.exerciseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get setNumber => $composableBuilder(
    column: $table.setNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEdited => $composableBuilder(
    column: $table.isEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorkoutSetsTableAnnotationComposer
    extends Composer<_$AppDatabase, $WorkoutSetsTable> {
  $$WorkoutSetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get logId =>
      $composableBuilder(column: $table.logId, builder: (column) => column);

  GeneratedColumn<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get exerciseName => $composableBuilder(
    column: $table.exerciseName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get setNumber =>
      $composableBuilder(column: $table.setNumber, builder: (column) => column);

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<bool> get isEdited =>
      $composableBuilder(column: $table.isEdited, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$WorkoutSetsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WorkoutSetsTable,
          WorkoutSet,
          $$WorkoutSetsTableFilterComposer,
          $$WorkoutSetsTableOrderingComposer,
          $$WorkoutSetsTableAnnotationComposer,
          $$WorkoutSetsTableCreateCompanionBuilder,
          $$WorkoutSetsTableUpdateCompanionBuilder,
          (
            WorkoutSet,
            BaseReferences<_$AppDatabase, $WorkoutSetsTable, WorkoutSet>,
          ),
          WorkoutSet,
          PrefetchHooks Function()
        > {
  $$WorkoutSetsTableTableManager(_$AppDatabase db, $WorkoutSetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorkoutSetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorkoutSetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorkoutSetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> logId = const Value.absent(),
                Value<String> loggedDate = const Value.absent(),
                Value<String> exerciseName = const Value.absent(),
                Value<int> setNumber = const Value.absent(),
                Value<double> weightKg = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<bool> isEdited = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WorkoutSetsCompanion(
                id: id,
                logId: logId,
                loggedDate: loggedDate,
                exerciseName: exerciseName,
                setNumber: setNumber,
                weightKg: weightKg,
                reps: reps,
                isEdited: isEdited,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> logId = const Value.absent(),
                required String loggedDate,
                required String exerciseName,
                required int setNumber,
                required double weightKg,
                required int reps,
                Value<bool> isEdited = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => WorkoutSetsCompanion.insert(
                id: id,
                logId: logId,
                loggedDate: loggedDate,
                exerciseName: exerciseName,
                setNumber: setNumber,
                weightKg: weightKg,
                reps: reps,
                isEdited: isEdited,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WorkoutSetsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WorkoutSetsTable,
      WorkoutSet,
      $$WorkoutSetsTableFilterComposer,
      $$WorkoutSetsTableOrderingComposer,
      $$WorkoutSetsTableAnnotationComposer,
      $$WorkoutSetsTableCreateCompanionBuilder,
      $$WorkoutSetsTableUpdateCompanionBuilder,
      (
        WorkoutSet,
        BaseReferences<_$AppDatabase, $WorkoutSetsTable, WorkoutSet>,
      ),
      WorkoutSet,
      PrefetchHooks Function()
    >;
typedef $$DietEntriesTableCreateCompanionBuilder =
    DietEntriesCompanion Function({
      Value<int> id,
      Value<int?> logId,
      required String loggedDate,
      required String mealSlot,
      required String itemName,
      required String quantityLabel,
      required double kcal,
      required double proteinG,
      required double carbsG,
      required double fatG,
      Value<bool> isEdited,
      Value<DateTime> createdAt,
    });
typedef $$DietEntriesTableUpdateCompanionBuilder =
    DietEntriesCompanion Function({
      Value<int> id,
      Value<int?> logId,
      Value<String> loggedDate,
      Value<String> mealSlot,
      Value<String> itemName,
      Value<String> quantityLabel,
      Value<double> kcal,
      Value<double> proteinG,
      Value<double> carbsG,
      Value<double> fatG,
      Value<bool> isEdited,
      Value<DateTime> createdAt,
    });

class $$DietEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $DietEntriesTable> {
  $$DietEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get logId => $composableBuilder(
    column: $table.logId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mealSlot => $composableBuilder(
    column: $table.mealSlot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEdited => $composableBuilder(
    column: $table.isEdited,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DietEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $DietEntriesTable> {
  $$DietEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get logId => $composableBuilder(
    column: $table.logId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mealSlot => $composableBuilder(
    column: $table.mealSlot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEdited => $composableBuilder(
    column: $table.isEdited,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DietEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $DietEntriesTable> {
  $$DietEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get logId =>
      $composableBuilder(column: $table.logId, builder: (column) => column);

  GeneratedColumn<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mealSlot =>
      $composableBuilder(column: $table.mealSlot, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get quantityLabel => $composableBuilder(
    column: $table.quantityLabel,
    builder: (column) => column,
  );

  GeneratedColumn<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<bool> get isEdited =>
      $composableBuilder(column: $table.isEdited, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$DietEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DietEntriesTable,
          DietEntry,
          $$DietEntriesTableFilterComposer,
          $$DietEntriesTableOrderingComposer,
          $$DietEntriesTableAnnotationComposer,
          $$DietEntriesTableCreateCompanionBuilder,
          $$DietEntriesTableUpdateCompanionBuilder,
          (
            DietEntry,
            BaseReferences<_$AppDatabase, $DietEntriesTable, DietEntry>,
          ),
          DietEntry,
          PrefetchHooks Function()
        > {
  $$DietEntriesTableTableManager(_$AppDatabase db, $DietEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DietEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DietEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DietEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> logId = const Value.absent(),
                Value<String> loggedDate = const Value.absent(),
                Value<String> mealSlot = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String> quantityLabel = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<double> carbsG = const Value.absent(),
                Value<double> fatG = const Value.absent(),
                Value<bool> isEdited = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DietEntriesCompanion(
                id: id,
                logId: logId,
                loggedDate: loggedDate,
                mealSlot: mealSlot,
                itemName: itemName,
                quantityLabel: quantityLabel,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                isEdited: isEdited,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> logId = const Value.absent(),
                required String loggedDate,
                required String mealSlot,
                required String itemName,
                required String quantityLabel,
                required double kcal,
                required double proteinG,
                required double carbsG,
                required double fatG,
                Value<bool> isEdited = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DietEntriesCompanion.insert(
                id: id,
                logId: logId,
                loggedDate: loggedDate,
                mealSlot: mealSlot,
                itemName: itemName,
                quantityLabel: quantityLabel,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                isEdited: isEdited,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DietEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DietEntriesTable,
      DietEntry,
      $$DietEntriesTableFilterComposer,
      $$DietEntriesTableOrderingComposer,
      $$DietEntriesTableAnnotationComposer,
      $$DietEntriesTableCreateCompanionBuilder,
      $$DietEntriesTableUpdateCompanionBuilder,
      (DietEntry, BaseReferences<_$AppDatabase, $DietEntriesTable, DietEntry>),
      DietEntry,
      PrefetchHooks Function()
    >;
typedef $$PersonalStaplesTableCreateCompanionBuilder =
    PersonalStaplesCompanion Function({
      Value<int> id,
      required String triggerPhrase,
      required String canonicalName,
      required String defaultQuantity,
      required double kcal,
      required double proteinG,
      required double carbsG,
      required double fatG,
      Value<DateTime> updatedAt,
    });
typedef $$PersonalStaplesTableUpdateCompanionBuilder =
    PersonalStaplesCompanion Function({
      Value<int> id,
      Value<String> triggerPhrase,
      Value<String> canonicalName,
      Value<String> defaultQuantity,
      Value<double> kcal,
      Value<double> proteinG,
      Value<double> carbsG,
      Value<double> fatG,
      Value<DateTime> updatedAt,
    });

class $$PersonalStaplesTableFilterComposer
    extends Composer<_$AppDatabase, $PersonalStaplesTable> {
  $$PersonalStaplesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get triggerPhrase => $composableBuilder(
    column: $table.triggerPhrase,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get canonicalName => $composableBuilder(
    column: $table.canonicalName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultQuantity => $composableBuilder(
    column: $table.defaultQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PersonalStaplesTableOrderingComposer
    extends Composer<_$AppDatabase, $PersonalStaplesTable> {
  $$PersonalStaplesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get triggerPhrase => $composableBuilder(
    column: $table.triggerPhrase,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get canonicalName => $composableBuilder(
    column: $table.canonicalName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultQuantity => $composableBuilder(
    column: $table.defaultQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get kcal => $composableBuilder(
    column: $table.kcal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get proteinG => $composableBuilder(
    column: $table.proteinG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get carbsG => $composableBuilder(
    column: $table.carbsG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get fatG => $composableBuilder(
    column: $table.fatG,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PersonalStaplesTableAnnotationComposer
    extends Composer<_$AppDatabase, $PersonalStaplesTable> {
  $$PersonalStaplesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get triggerPhrase => $composableBuilder(
    column: $table.triggerPhrase,
    builder: (column) => column,
  );

  GeneratedColumn<String> get canonicalName => $composableBuilder(
    column: $table.canonicalName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get defaultQuantity => $composableBuilder(
    column: $table.defaultQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<double> get kcal =>
      $composableBuilder(column: $table.kcal, builder: (column) => column);

  GeneratedColumn<double> get proteinG =>
      $composableBuilder(column: $table.proteinG, builder: (column) => column);

  GeneratedColumn<double> get carbsG =>
      $composableBuilder(column: $table.carbsG, builder: (column) => column);

  GeneratedColumn<double> get fatG =>
      $composableBuilder(column: $table.fatG, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PersonalStaplesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PersonalStaplesTable,
          PersonalStapleRecord,
          $$PersonalStaplesTableFilterComposer,
          $$PersonalStaplesTableOrderingComposer,
          $$PersonalStaplesTableAnnotationComposer,
          $$PersonalStaplesTableCreateCompanionBuilder,
          $$PersonalStaplesTableUpdateCompanionBuilder,
          (
            PersonalStapleRecord,
            BaseReferences<
              _$AppDatabase,
              $PersonalStaplesTable,
              PersonalStapleRecord
            >,
          ),
          PersonalStapleRecord,
          PrefetchHooks Function()
        > {
  $$PersonalStaplesTableTableManager(
    _$AppDatabase db,
    $PersonalStaplesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonalStaplesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonalStaplesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonalStaplesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> triggerPhrase = const Value.absent(),
                Value<String> canonicalName = const Value.absent(),
                Value<String> defaultQuantity = const Value.absent(),
                Value<double> kcal = const Value.absent(),
                Value<double> proteinG = const Value.absent(),
                Value<double> carbsG = const Value.absent(),
                Value<double> fatG = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => PersonalStaplesCompanion(
                id: id,
                triggerPhrase: triggerPhrase,
                canonicalName: canonicalName,
                defaultQuantity: defaultQuantity,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String triggerPhrase,
                required String canonicalName,
                required String defaultQuantity,
                required double kcal,
                required double proteinG,
                required double carbsG,
                required double fatG,
                Value<DateTime> updatedAt = const Value.absent(),
              }) => PersonalStaplesCompanion.insert(
                id: id,
                triggerPhrase: triggerPhrase,
                canonicalName: canonicalName,
                defaultQuantity: defaultQuantity,
                kcal: kcal,
                proteinG: proteinG,
                carbsG: carbsG,
                fatG: fatG,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PersonalStaplesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PersonalStaplesTable,
      PersonalStapleRecord,
      $$PersonalStaplesTableFilterComposer,
      $$PersonalStaplesTableOrderingComposer,
      $$PersonalStaplesTableAnnotationComposer,
      $$PersonalStaplesTableCreateCompanionBuilder,
      $$PersonalStaplesTableUpdateCompanionBuilder,
      (
        PersonalStapleRecord,
        BaseReferences<
          _$AppDatabase,
          $PersonalStaplesTable,
          PersonalStapleRecord
        >,
      ),
      PersonalStapleRecord,
      PrefetchHooks Function()
    >;
typedef $$AppPreferencesTableCreateCompanionBuilder =
    AppPreferencesCompanion Function({
      required String prefKey,
      required String prefValue,
      Value<int> rowid,
    });
typedef $$AppPreferencesTableUpdateCompanionBuilder =
    AppPreferencesCompanion Function({
      Value<String> prefKey,
      Value<String> prefValue,
      Value<int> rowid,
    });

class $$AppPreferencesTableFilterComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get prefKey => $composableBuilder(
    column: $table.prefKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prefValue => $composableBuilder(
    column: $table.prefValue,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppPreferencesTableOrderingComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get prefKey => $composableBuilder(
    column: $table.prefKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prefValue => $composableBuilder(
    column: $table.prefValue,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppPreferencesTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get prefKey =>
      $composableBuilder(column: $table.prefKey, builder: (column) => column);

  GeneratedColumn<String> get prefValue =>
      $composableBuilder(column: $table.prefValue, builder: (column) => column);
}

class $$AppPreferencesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppPreferencesTable,
          AppPreference,
          $$AppPreferencesTableFilterComposer,
          $$AppPreferencesTableOrderingComposer,
          $$AppPreferencesTableAnnotationComposer,
          $$AppPreferencesTableCreateCompanionBuilder,
          $$AppPreferencesTableUpdateCompanionBuilder,
          (
            AppPreference,
            BaseReferences<_$AppDatabase, $AppPreferencesTable, AppPreference>,
          ),
          AppPreference,
          PrefetchHooks Function()
        > {
  $$AppPreferencesTableTableManager(
    _$AppDatabase db,
    $AppPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppPreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> prefKey = const Value.absent(),
                Value<String> prefValue = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AppPreferencesCompanion(
                prefKey: prefKey,
                prefValue: prefValue,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String prefKey,
                required String prefValue,
                Value<int> rowid = const Value.absent(),
              }) => AppPreferencesCompanion.insert(
                prefKey: prefKey,
                prefValue: prefValue,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppPreferencesTable,
      AppPreference,
      $$AppPreferencesTableFilterComposer,
      $$AppPreferencesTableOrderingComposer,
      $$AppPreferencesTableAnnotationComposer,
      $$AppPreferencesTableCreateCompanionBuilder,
      $$AppPreferencesTableUpdateCompanionBuilder,
      (
        AppPreference,
        BaseReferences<_$AppDatabase, $AppPreferencesTable, AppPreference>,
      ),
      AppPreference,
      PrefetchHooks Function()
    >;
typedef $$BodyCheckInsTableCreateCompanionBuilder =
    BodyCheckInsCompanion Function({
      Value<int> id,
      required String loggedDate,
      required double weightKg,
      Value<double?> bodyFatPct,
      Value<String?> note,
      Value<DateTime> createdAt,
    });
typedef $$BodyCheckInsTableUpdateCompanionBuilder =
    BodyCheckInsCompanion Function({
      Value<int> id,
      Value<String> loggedDate,
      Value<double> weightKg,
      Value<double?> bodyFatPct,
      Value<String?> note,
      Value<DateTime> createdAt,
    });

class $$BodyCheckInsTableFilterComposer
    extends Composer<_$AppDatabase, $BodyCheckInsTable> {
  $$BodyCheckInsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$BodyCheckInsTableOrderingComposer
    extends Composer<_$AppDatabase, $BodyCheckInsTable> {
  $$BodyCheckInsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weightKg => $composableBuilder(
    column: $table.weightKg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$BodyCheckInsTableAnnotationComposer
    extends Composer<_$AppDatabase, $BodyCheckInsTable> {
  $$BodyCheckInsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get loggedDate => $composableBuilder(
    column: $table.loggedDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<double> get bodyFatPct => $composableBuilder(
    column: $table.bodyFatPct,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$BodyCheckInsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $BodyCheckInsTable,
          BodyCheckIn,
          $$BodyCheckInsTableFilterComposer,
          $$BodyCheckInsTableOrderingComposer,
          $$BodyCheckInsTableAnnotationComposer,
          $$BodyCheckInsTableCreateCompanionBuilder,
          $$BodyCheckInsTableUpdateCompanionBuilder,
          (
            BodyCheckIn,
            BaseReferences<_$AppDatabase, $BodyCheckInsTable, BodyCheckIn>,
          ),
          BodyCheckIn,
          PrefetchHooks Function()
        > {
  $$BodyCheckInsTableTableManager(_$AppDatabase db, $BodyCheckInsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$BodyCheckInsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$BodyCheckInsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$BodyCheckInsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> loggedDate = const Value.absent(),
                Value<double> weightKg = const Value.absent(),
                Value<double?> bodyFatPct = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BodyCheckInsCompanion(
                id: id,
                loggedDate: loggedDate,
                weightKg: weightKg,
                bodyFatPct: bodyFatPct,
                note: note,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String loggedDate,
                required double weightKg,
                Value<double?> bodyFatPct = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => BodyCheckInsCompanion.insert(
                id: id,
                loggedDate: loggedDate,
                weightKg: weightKg,
                bodyFatPct: bodyFatPct,
                note: note,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BodyCheckInsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $BodyCheckInsTable,
      BodyCheckIn,
      $$BodyCheckInsTableFilterComposer,
      $$BodyCheckInsTableOrderingComposer,
      $$BodyCheckInsTableAnnotationComposer,
      $$BodyCheckInsTableCreateCompanionBuilder,
      $$BodyCheckInsTableUpdateCompanionBuilder,
      (
        BodyCheckIn,
        BaseReferences<_$AppDatabase, $BodyCheckInsTable, BodyCheckIn>,
      ),
      BodyCheckIn,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RawVoiceLogsTableTableManager get rawVoiceLogs =>
      $$RawVoiceLogsTableTableManager(_db, _db.rawVoiceLogs);
  $$WorkoutSetsTableTableManager get workoutSets =>
      $$WorkoutSetsTableTableManager(_db, _db.workoutSets);
  $$DietEntriesTableTableManager get dietEntries =>
      $$DietEntriesTableTableManager(_db, _db.dietEntries);
  $$PersonalStaplesTableTableManager get personalStaples =>
      $$PersonalStaplesTableTableManager(_db, _db.personalStaples);
  $$AppPreferencesTableTableManager get appPreferences =>
      $$AppPreferencesTableTableManager(_db, _db.appPreferences);
  $$BodyCheckInsTableTableManager get bodyCheckIns =>
      $$BodyCheckInsTableTableManager(_db, _db.bodyCheckIns);
}
