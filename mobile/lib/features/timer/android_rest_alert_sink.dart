import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'rest_timer_controller.dart';

/// Android haptic + high-priority notification alert sink for [RestTimerController].
///
/// Delivers staged warning cues and completion alarms even when the screen is
/// locked, and suppresses audio automatically when [RestAlertDelivery.hapticOnly]
/// is active (e.g., while dictating via PTT).
class AndroidRestAlertSink implements RestAlertSink {
  AndroidRestAlertSink({FlutterLocalNotificationsPlugin? notifications})
      : _notifications = notifications ?? FlutterLocalNotificationsPlugin();

  static const int _alarmNotificationId = 4100;
  static const String _channelIdSound = 'anjaneya_rest_timer_sound';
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

  @override
  Future<void> onAlert({
    required RestAlertEvent event,
    required RestAlertDelivery delivery,
    required RestTimerMode mode,
  }) async {
    if (event == RestAlertEvent.alarmStopped) {
      await _notifications.cancel(_alarmNotificationId);
      return;
    }

    switch (event) {
      case RestAlertEvent.cue1Warning:
        await HapticFeedback.mediumImpact();
      case RestAlertEvent.cue2Warning:
        await HapticFeedback.heavyImpact();
      case RestAlertEvent.completionAlarmStart:
        await HapticFeedback.vibrate();
      case RestAlertEvent.alarmStopped:
        break;
    }

    await ensureInitialized();

    final playSound = delivery == RestAlertDelivery.hapticAndSound;
    final vibrationPattern = switch (event) {
      RestAlertEvent.cue1Warning => Int64List.fromList([0, 180]),
      RestAlertEvent.cue2Warning => Int64List.fromList([0, 140, 90, 140]),
      RestAlertEvent.completionAlarmStart =>
        Int64List.fromList([0, 400, 200, 400, 200, 500]),
      RestAlertEvent.alarmStopped => Int64List.fromList([0]),
    };

    final title = switch (event) {
      RestAlertEvent.cue1Warning =>
        '${mode.displayLabel} • ${mode.cue1RemainingSeconds}s left',
      RestAlertEvent.cue2Warning =>
        '${mode.displayLabel} • ${mode.cue2RemainingSeconds}s left',
      RestAlertEvent.completionAlarmStart => 'GO! ${mode.displayLabel} Complete',
      RestAlertEvent.alarmStopped => '',
    };

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        playSound ? _channelIdSound : _channelIdSilent,
        playSound ? 'Rest Timer Alerts' : 'Rest Timer Haptic Cues',
        channelDescription: 'Anjaneya offline gym rest timer cues and alarms',
        importance: Importance.max,
        priority: Priority.high,
        playSound: playSound,
        enableVibration: true,
        vibrationPattern: vibrationPattern,
        onlyAlertOnce: false,
      ),
    );

    await _notifications.show(
      _alarmNotificationId,
      title,
      event == RestAlertEvent.completionAlarmStart
          ? 'Tap to silence or begin your next set'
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
      await _notifications.cancel(_alarmNotificationId);
    }
  }
}
