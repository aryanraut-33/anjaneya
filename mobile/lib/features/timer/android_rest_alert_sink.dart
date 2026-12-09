import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'rest_timer_controller.dart';

/// Android native alarm audio + haptic + lockscreen alert sink for [RestTimerController].
///
/// Plays real alarm-stream audio via `dev.anjaneya/rest_alarm` (`RingtoneManager.TYPE_ALARM`
/// for completion alarm + `ToneGenerator` chimes for 60s/70s & 80s/90s cues), paired with
/// haptics and lockscreen backup notifications. Automatically switches to haptic-only
/// while dictating via PTT or when sound is disabled in Settings.
class AndroidRestAlertSink implements RestAlertSink {
  AndroidRestAlertSink({FlutterLocalNotificationsPlugin? notifications})
      : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const MethodChannel _alarmChannel =
      MethodChannel('dev.anjaneya/rest_alarm');
  static const int _alarmNotificationId = 4100;
  static const String _channelIdSilent = 'anjaneya_rest_timer_haptic';

  final FlutterLocalNotificationsPlugin _notifications;
  bool _initialized = false;

  Future<void> ensureInitialized() async {
    if (_initialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notifications.initialize(initSettings);

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    _initialized = true;
  }

  Future<void> _invokeAlarmChannel(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      await _alarmChannel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Headless unit/widget tests without Android platform channel.
    } on PlatformException {
      // Gracefully ignore platform audio errors.
    }
  }

  @override
  Future<void> onAlert({
    required RestAlertEvent event,
    required RestAlertDelivery delivery,
    required RestTimerMode mode,
  }) async {
    if (event == RestAlertEvent.alarmStopped) {
      await _invokeAlarmChannel('stopAlarm');
      await _notifications.cancel(_alarmNotificationId);
      return;
    }

    final playSound = delivery == RestAlertDelivery.hapticAndSound;

    switch (event) {
      case RestAlertEvent.cue1Warning:
        await HapticFeedback.mediumImpact();
        if (playSound) {
          await _invokeAlarmChannel('playCue', {'step': 1});
        }
      case RestAlertEvent.cue2Warning:
        await HapticFeedback.heavyImpact();
        if (playSound) {
          await _invokeAlarmChannel('playCue', {'step': 2});
        }
      case RestAlertEvent.completionAlarmStart:
        await HapticFeedback.vibrate();
        if (playSound) {
          await _invokeAlarmChannel('startAlarm');
        }
      case RestAlertEvent.alarmStopped:
        break;
    }

    // Also post a silent lockscreen heads-up banner with vibration so the user
    // can see which rest timer completed while the real alarm stream rings.
    await ensureInitialized();

    final vibrationPattern = switch (event) {
      RestAlertEvent.cue1Warning => Int64List.fromList([0, 180]),
      RestAlertEvent.cue2Warning => Int64List.fromList([0, 140, 90, 140]),
      RestAlertEvent.completionAlarmStart =>
        Int64List.fromList([0, 400, 200, 400, 200, 500]),
      RestAlertEvent.alarmStopped => Int64List.fromList([0]),
    };

    final title = switch (event) {
      RestAlertEvent.cue1Warning =>
        '${mode.displayLabel} · ${mode.cue1RemainingSeconds}s left',
      RestAlertEvent.cue2Warning =>
        '${mode.displayLabel} · ${mode.cue2RemainingSeconds}s left',
      RestAlertEvent.completionAlarmStart => 'GO! ${mode.displayLabel} Complete',
      RestAlertEvent.alarmStopped => '',
    };

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelIdSilent,
        'Rest Timer Alerts',
        channelDescription: 'Anjaneya offline gym rest timer status',
        importance: Importance.high,
        priority: Priority.high,
        playSound: false,
        enableVibration: true,
        vibrationPattern: vibrationPattern,
        onlyAlertOnce: false,
      ),
    );

    await _notifications.show(
      _alarmNotificationId,
      title,
      event == RestAlertEvent.completionAlarmStart
          ? 'Open Anjaneya to silence or begin your next set'
          : 'Get ready for your next set',
      details,
    );
  }

  @override
  Future<void> syncBackgroundSchedule({
    required RestTimerMode? activeMode,
    required DateTime? endsAt,
  }) async {
    if (activeMode == null || endsAt == null) {
      await _invokeAlarmChannel('stopAlarm');
      await _notifications.cancel(_alarmNotificationId);
    }
  }
}
