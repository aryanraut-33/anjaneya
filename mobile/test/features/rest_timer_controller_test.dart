import 'package:anjaneya_mobile/core/database/app_database.dart';
import 'package:anjaneya_mobile/features/timer/rest_timer_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAlertSink implements RestAlertSink {
  final List<({RestAlertEvent event, RestAlertDelivery delivery, RestTimerMode mode})>
      events = [];

  @override
  Future<void> onAlert({
    required RestAlertEvent event,
    required RestAlertDelivery delivery,
    required RestTimerMode mode,
  }) async {
    events.add((event: event, delivery: delivery, mode: mode));
  }

  @override
  Future<void> syncBackgroundSchedule({
    required RestTimerMode? activeMode,
    required DateTime? endsAt,
  }) async {}
}

void main() {
  test('75s Set Rest fires Cue 1 at 60s, Cue 2 at 70s, Alarm at 75s, and auto-stops at +10s', () async {
    var now = DateTime(2026, 12, 9, 17, 0, 0);
    final sink = _RecordingAlertSink();
    final controller = RestTimerController(
      alertSink: sink,
      clock: () => now,
      tickInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.start(RestTimerMode.set75);
    expect(controller.phase, RestTimerPhase.runningSet75);
    expect(controller.remainingSeconds, 75);

    // 59s elapsed -> no cue yet
    now = now.add(const Duration(seconds: 59));
    controller.evaluateNow();
    expect(sink.events, isEmpty);

    // 60s elapsed (15s left) -> Cue 1
    now = now.add(const Duration(seconds: 1));
    controller.evaluateNow();
    expect(sink.events.length, 1);
    expect(sink.events.last.event, RestAlertEvent.cue1Warning);
    expect(sink.events.last.delivery, RestAlertDelivery.hapticAndSound);

    // 70s elapsed (5s left) -> Cue 2
    now = now.add(const Duration(seconds: 10));
    controller.evaluateNow();
    expect(sink.events.length, 2);
    expect(sink.events.last.event, RestAlertEvent.cue2Warning);

    // 75s elapsed (0s left) -> Completion Alarm
    now = now.add(const Duration(seconds: 5));
    controller.evaluateNow();
    expect(controller.phase, RestTimerPhase.alarmRinging);
    expect(sink.events.length, 3);
    expect(sink.events.last.event, RestAlertEvent.completionAlarmStart);

    // +10s after alarm -> Auto-stop
    now = now.add(const Duration(seconds: 10));
    controller.evaluateNow();
    await pumpEventQueue();
    expect(controller.phase, RestTimerPhase.idle);
    expect(sink.events.last.event, RestAlertEvent.alarmStopped);
  });

  test('100s Exercise Relax fires cues at 80s & 90s and switches to haptic-only during PTT recording', () async {
    var now = DateTime(2026, 12, 9, 17, 10, 0);
    final sink = _RecordingAlertSink();
    final controller = RestTimerController(
      alertSink: sink,
      clock: () => now,
      tickInterval: const Duration(hours: 1),
    );
    addTearDown(controller.dispose);

    await controller.start(RestTimerMode.exercise100);
    expect(controller.phase, RestTimerPhase.runningEx100);

    // Hold PTT mic during Cue 1 (80s elapsed / 20s left) -> must stay running & hapticOnly
    controller.setMicRecording(true);
    now = now.add(const Duration(seconds: 80));
    controller.evaluateNow();
    expect(controller.phase, RestTimerPhase.runningEx100);
    expect(sink.events.length, 1);
    expect(sink.events.last.event, RestAlertEvent.cue1Warning);
    expect(sink.events.last.delivery, RestAlertDelivery.hapticOnly);

    // Release mic before Cue 2 (90s elapsed / 10s left) -> hapticAndSound restored
    controller.setMicRecording(false);
    now = now.add(const Duration(seconds: 10));
    controller.evaluateNow();
    expect(sink.events.length, 2);
    expect(sink.events.last.event, RestAlertEvent.cue2Warning);
    expect(sink.events.last.delivery, RestAlertDelivery.hapticAndSound);

    // 100s elapsed -> alarm, then manual single-tap stopAlarm
    now = now.add(const Duration(seconds: 10));
    controller.evaluateNow();
    expect(controller.isAlarmRinging, isTrue);
    await controller.stopAlarm();
    expect(controller.phase, RestTimerPhase.idle);
  });

  test('persisted timer restores remaining countdown cleanly after simulated app restart', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    var now = DateTime(2026, 12, 9, 17, 20, 0);
    final first = RestTimerController(
      database: db,
      clock: () => now,
      tickInterval: const Duration(hours: 1),
    );
    await first.start(RestTimerMode.set75);
    first.dispose();

    // Advance 30s while app was closed/backgrounded
    now = now.add(const Duration(seconds: 30));

    final restored = RestTimerController(
      database: db,
      clock: () => now,
      tickInterval: const Duration(hours: 1),
    );
    addTearDown(restored.dispose);

    await restored.restorePersistedTimer();
    expect(restored.phase, RestTimerPhase.runningSet75);
    expect(restored.remainingSeconds, 45);
  });
}
