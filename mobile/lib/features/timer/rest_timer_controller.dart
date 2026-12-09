import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/database/app_database.dart';

enum RestTimerMode {
  /// 75s Set Rest: Cue 1 at 60s elapsed (15s left), Cue 2 at 70s elapsed (5s left), Alarm at 75s.
  set75,

  /// 100s Exercise Relax: Cue 1 at 80s elapsed (20s left), Cue 2 at 90s elapsed (10s left), Alarm at 100s.
  exercise100,
}

extension RestTimerModeSpec on RestTimerMode {
  int get totalSeconds => switch (this) {
        RestTimerMode.set75 => 75,
        RestTimerMode.exercise100 => 100,
      };

  /// Remaining seconds when Cue 1 fires.
  int get cue1RemainingSeconds => switch (this) {
        RestTimerMode.set75 => 15,
        RestTimerMode.exercise100 => 20,
      };

  /// Remaining seconds when Cue 2 fires.
  int get cue2RemainingSeconds => switch (this) {
        RestTimerMode.set75 => 5,
        RestTimerMode.exercise100 => 10,
      };

  String get displayLabel => switch (this) {
        RestTimerMode.set75 => 'SET REST',
        RestTimerMode.exercise100 => 'EXERCISE RELAX',
      };
}

enum RestTimerPhase {
  idle,
  runningSet75,
  runningEx100,
  alarmRinging,
}

enum RestAlertEvent {
  cue1Warning,
  cue2Warning,
  completionAlarmStart,
  alarmStopped,
}

enum RestAlertDelivery {
  hapticAndSound,
  hapticOnly,
}

/// Pluggable sink for firing haptic/audio/notification alerts.
abstract class RestAlertSink {
  Future<void> onAlert({
    required RestAlertEvent event,
    required RestAlertDelivery delivery,
    required RestTimerMode mode,
  });

  /// Schedules/updates OS-level background alert notifications for lockscreen reliability.
  Future<void> syncBackgroundSchedule({
    required RestTimerMode? activeMode,
    required DateTime? endsAt,
  });
}

class NoopRestAlertSink implements RestAlertSink {
  const NoopRestAlertSink();

  @override
  Future<void> onAlert({
    required RestAlertEvent event,
    required RestAlertDelivery delivery,
    required RestTimerMode mode,
  }) async {}

  @override
  Future<void> syncBackgroundSchedule({
    required RestTimerMode? activeMode,
    required DateTime? endsAt,
  }) async {}
}

/// Deterministic rest timer engine preserving exact Anjaneya intervals:
/// - Set Rest (`75s`): cues at `60s` (`15s` left) & `70s` (`5s` left), alarm at `75s`.
/// - Exercise Relax (`100s`): cues at `80s` (`20s` left) & `90s` (`10s` left), alarm at `100s`.
/// - Completion alarm auto-stops after `10s` max or immediately on [stopAlarm].
/// - Uses wall-clock [endsAt] persistence so countdown stays accurate (`< ±0.5s`) across
///   screen lock, app switch, and cold restart.
class RestTimerController extends ChangeNotifier {
  RestTimerController({
    RestAlertSink? alertSink,
    AppDatabase? database,
    DateTime Function()? clock,
    this.alarmAutoStopDuration = const Duration(seconds: 10),
    this.tickInterval = const Duration(milliseconds: 200),
  })  : _alertSink = alertSink ?? const NoopRestAlertSink(),
        _db = database,
        _clock = clock ?? DateTime.now;

  static const String _prefEndsAtMs = 'rest_timer_ends_at_ms';
  static const String _prefMode = 'rest_timer_mode';

  final RestAlertSink _alertSink;
  final AppDatabase? _db;
  final DateTime Function() _clock;
  final Duration alarmAutoStopDuration;
  final Duration tickInterval;

  RestTimerPhase _phase = RestTimerPhase.idle;
  RestTimerMode? _activeMode;
  DateTime? _endsAt;
  DateTime? _alarmStartedAt;
  bool _cue1Fired = false;
  bool _cue2Fired = false;
  bool _isMicRecording = false;
  bool _soundEnabled = true;
  Timer? _ticker;

  RestTimerPhase get phase => _phase;
  RestTimerMode? get activeMode => _activeMode;
  DateTime? get endsAt => _endsAt;
  bool get isRunning =>
      _phase == RestTimerPhase.runningSet75 ||
      _phase == RestTimerPhase.runningEx100;
  bool get isAlarmRinging => _phase == RestTimerPhase.alarmRinging;
  bool get isMicRecording => _isMicRecording;
  bool get soundEnabled => _soundEnabled;

  /// Remaining whole seconds (clamped to `[0, totalSeconds]`).
  int get remainingSeconds {
    if (!isRunning || _endsAt == null) return 0;
    final diffMs = _endsAt!.difference(_clock()).inMilliseconds;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000.0).ceil();
  }

  /// Fractional progress in `[0.0, 1.0]` for the circular ring UI.
  double get progress {
    final mode = _activeMode;
    if (mode == null) return 0.0;
    if (_phase == RestTimerPhase.alarmRinging) return 1.0;
    if (!isRunning || _endsAt == null) return 0.0;
    final totalMs = mode.totalSeconds * 1000.0;
    final leftMs = _endsAt!.difference(_clock()).inMilliseconds.clamp(0, totalMs);
    return (1.0 - (leftMs / totalMs)).clamp(0.0, 1.0);
  }

  /// Called by PTT mic UI so timer alerts switch to haptic-only while recording
  /// without ever pausing or cancelling the countdown.
  void setMicRecording(bool recording) {
    if (_isMicRecording == recording) return;
    _isMicRecording = recording;
    notifyListeners();
  }

  void setSoundEnabled(bool enabled) {
    if (_soundEnabled == enabled) return;
    _soundEnabled = enabled;
    notifyListeners();
  }

  RestAlertDelivery get _currentDelivery =>
      (_isMicRecording || !_soundEnabled)
          ? RestAlertDelivery.hapticOnly
          : RestAlertDelivery.hapticAndSound;

  Future<void> start(RestTimerMode mode) async {
    _ticker?.cancel();
    _activeMode = mode;
    _endsAt = _clock().add(Duration(seconds: mode.totalSeconds));
    _alarmStartedAt = null;
    _cue1Fired = false;
    _cue2Fired = false;
    _phase = mode == RestTimerMode.set75
        ? RestTimerPhase.runningSet75
        : RestTimerPhase.runningEx100;

    await _persistTimerState();
    await _alertSink.syncBackgroundSchedule(activeMode: mode, endsAt: _endsAt);

    _startTicker();
    notifyListeners();
  }

  /// Restores an in-flight rest timer after app relaunch or process death.
  Future<void> restorePersistedTimer() async {
    final db = _db;
    if (db == null) return;
    final rawMs = await db.getPreference(_prefEndsAtMs);
    final rawMode = await db.getPreference(_prefMode);
    if (rawMs == null || rawMode == null) return;

    final endsAtMs = int.tryParse(rawMs);
    if (endsAtMs == null) return;

    final mode = rawMode == RestTimerMode.exercise100.name
        ? RestTimerMode.exercise100
        : RestTimerMode.set75;
    final restoredEndsAt = DateTime.fromMillisecondsSinceEpoch(endsAtMs);
    final now = _clock();

    if (restoredEndsAt.isBefore(now)) {
      await _clearPersistedTimerState();
      return;
    }

    _activeMode = mode;
    _endsAt = restoredEndsAt;
    _alarmStartedAt = null;
    final leftSec = restoredEndsAt.difference(now).inSeconds;
    _cue1Fired = leftSec <= mode.cue1RemainingSeconds;
    _cue2Fired = leftSec <= mode.cue2RemainingSeconds;
    _phase = mode == RestTimerMode.set75
        ? RestTimerPhase.runningSet75
        : RestTimerPhase.runningEx100;

    _startTicker();
    notifyListeners();
  }

  Future<void> stopAlarm() async {
    if (_phase != RestTimerPhase.alarmRinging) return;
    final mode = _activeMode ?? RestTimerMode.set75;
    _ticker?.cancel();
    _ticker = null;
    _phase = RestTimerPhase.idle;
    _endsAt = null;
    _alarmStartedAt = null;
    _cue1Fired = false;
    _cue2Fired = false;

    await _clearPersistedTimerState();
    await _alertSink.syncBackgroundSchedule(activeMode: null, endsAt: null);
    await _alertSink.onAlert(
      event: RestAlertEvent.alarmStopped,
      delivery: _currentDelivery,
      mode: mode,
    );
    notifyListeners();
  }

  Future<void> cancel() async {
    if (_phase == RestTimerPhase.idle) return;
    if (_phase == RestTimerPhase.alarmRinging) {
      await stopAlarm();
      return;
    }
    _ticker?.cancel();
    _ticker = null;
    _phase = RestTimerPhase.idle;
    _endsAt = null;
    _alarmStartedAt = null;
    _cue1Fired = false;
    _cue2Fired = false;

    await _clearPersistedTimerState();
    await _alertSink.syncBackgroundSchedule(activeMode: null, endsAt: null);
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(tickInterval, (_) => evaluateNow());
  }

  /// Deterministic tick evaluator (also directly callable from unit tests with a fake clock).
  void evaluateNow() {
    final now = _clock();

    if (_phase == RestTimerPhase.alarmRinging) {
      final started = _alarmStartedAt;
      if (started != null && now.difference(started) >= alarmAutoStopDuration) {
        unawaited(stopAlarm());
      }
      return;
    }

    if (!isRunning || _endsAt == null || _activeMode == null) return;

    final mode = _activeMode!;
    final remainingMs = _endsAt!.difference(now).inMilliseconds;

    if (remainingMs <= 0) {
      _phase = RestTimerPhase.alarmRinging;
      _alarmStartedAt = now;
      unawaited(_clearPersistedTimerState());
      unawaited(
        _alertSink.onAlert(
          event: RestAlertEvent.completionAlarmStart,
          delivery: _currentDelivery,
          mode: mode,
        ),
      );
      notifyListeners();
      return;
    }

    final remainingSec = remainingMs / 1000.0;

    if (!_cue1Fired && remainingSec <= mode.cue1RemainingSeconds) {
      _cue1Fired = true;
      unawaited(
        _alertSink.onAlert(
          event: RestAlertEvent.cue1Warning,
          delivery: _currentDelivery,
          mode: mode,
        ),
      );
    }

    if (!_cue2Fired && remainingSec <= mode.cue2RemainingSeconds) {
      _cue2Fired = true;
      unawaited(
        _alertSink.onAlert(
          event: RestAlertEvent.cue2Warning,
          delivery: _currentDelivery,
          mode: mode,
        ),
      );
    }

    notifyListeners();
  }

  Future<void> _persistTimerState() async {
    final db = _db;
    if (db == null || _endsAt == null || _activeMode == null) return;
    await db.setPreference(
      _prefEndsAtMs,
      _endsAt!.millisecondsSinceEpoch.toString(),
    );
    await db.setPreference(_prefMode, _activeMode!.name);
  }

  Future<void> _clearPersistedTimerState() async {
    final db = _db;
    if (db == null) return;
    await db.deletePreference(_prefEndsAtMs);
    await db.deletePreference(_prefMode);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
