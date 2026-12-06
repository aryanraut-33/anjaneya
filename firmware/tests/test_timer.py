"""Unit tests for staged monotonic rest timer and haptic alerts."""

from __future__ import annotations

from anjaneya.timer import HapticCue, RestTimerController, TimerPhase


def test_75s_mode_staged_haptic_cues_and_autostop() -> None:
    timer = RestTimerController()
    start_res = timer.start_75(0.0)
    assert start_res.phase == TimerPhase.RUNNING
    assert start_res.remaining_s == 75.0
    assert start_res.haptic_cues == (HapticCue.SINGLE_PULSE,)

    assert timer.tick(59.9).haptic_cues == ()
    assert timer.tick(60.0).haptic_cues == (HapticCue.SINGLE_PULSE,)
    assert timer.tick(70.0).haptic_cues == (HapticCue.DOUBLE_PULSE,)

    alarm_res = timer.tick(75.0)
    assert alarm_res.phase == TimerPhase.ALARM
    assert alarm_res.remaining_s == 0.0
    assert alarm_res.haptic_cues == (HapticCue.ALARM_CONTINUOUS,)

    # Auto-stops after 10s alarm window
    stop_res = timer.tick(85.0)
    assert stop_res.phase == TimerPhase.IDLE
    assert stop_res.haptic_cues == (HapticCue.OFF,)


def test_100s_mode_cues_and_1x_click_dismiss() -> None:
    timer = RestTimerController()
    timer.start_100(10.0)

    assert timer.tick(90.0).haptic_cues == (HapticCue.SINGLE_PULSE,)   # 80s elapsed
    assert timer.tick(100.0).haptic_cues == (HapticCue.DOUBLE_PULSE,)  # 90s elapsed
    alarm = timer.tick(110.0)                                          # 100s elapsed
    assert alarm.phase == TimerPhase.ALARM
    assert alarm.haptic_cues == (HapticCue.ALARM_CONTINUOUS,)

    off = timer.dismiss_alarm()
    assert off == (HapticCue.OFF,)
    assert timer.phase == TimerPhase.IDLE
