"""Staged monotonic rest timer and haptic alert scheduler (75s / 100s modes)."""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import List, Optional, Tuple


class TimerPhase(str, Enum):
    IDLE = "IDLE"
    RUNNING = "RUNNING"
    ALARM = "ALARM"


class HapticCue(str, Enum):
    SINGLE_PULSE = "SINGLE_PULSE"
    DOUBLE_PULSE = "DOUBLE_PULSE"
    ALARM_CONTINUOUS = "ALARM_CONTINUOUS"
    OFF = "OFF"


@dataclass(frozen=True)
class TimerTickResult:
    phase: TimerPhase
    remaining_s: float
    total_s: int
    haptic_cues: Tuple[HapticCue, ...]


class RestTimerController:
    """Monotonic rest timer supporting 75s (set) and 100s (compound) intervals."""

    ALARM_DURATION_S: float = 10.0

    def __init__(self) -> None:
        self._phase: TimerPhase = TimerPhase.IDLE
        self._total_s: int = 75
        self._started_at: float = 0.0
        self._alarm_started_at: Optional[float] = None
        self._cue_early_s: float = 60.0
        self._cue_late_s: float = 70.0
        self._fired_early: bool = False
        self._fired_late: bool = False

    @property
    def phase(self) -> TimerPhase:
        return self._phase

    @property
    def total_s(self) -> int:
        return self._total_s

    def start_75(self, now: float) -> TimerTickResult:
        return self._start(total_s=75, early_s=60.0, late_s=70.0, now=now)

    def start_100(self, now: float) -> TimerTickResult:
        return self._start(total_s=100, early_s=80.0, late_s=90.0, now=now)

    def _start(self, *, total_s: int, early_s: float, late_s: float, now: float) -> TimerTickResult:
        self._phase = TimerPhase.RUNNING
        self._total_s = total_s
        self._started_at = now
        self._alarm_started_at = None
        self._cue_early_s = early_s
        self._cue_late_s = late_s
        self._fired_early = False
        self._fired_late = False
        return TimerTickResult(self._phase, float(total_s), total_s, (HapticCue.SINGLE_PULSE,))

    def dismiss_alarm(self) -> Tuple[HapticCue, ...]:
        """Silence an active alarm via single button click."""
        if self._phase == TimerPhase.ALARM:
            self._phase = TimerPhase.IDLE
            self._alarm_started_at = None
            return (HapticCue.OFF,)
        return ()

    def stop(self) -> None:
        self._phase = TimerPhase.IDLE
        self._alarm_started_at = None

    def tick(self, now: float) -> TimerTickResult:
        """Evaluate elapsed monotonic time and emit exact staged haptic cues."""
        cues: List[HapticCue] = []
        if self._phase == TimerPhase.IDLE:
            return TimerTickResult(TimerPhase.IDLE, 0.0, self._total_s, ())

        if self._phase == TimerPhase.RUNNING:
            elapsed = max(0.0, now - self._started_at)
            if not self._fired_early and elapsed >= self._cue_early_s:
                self._fired_early = True
                cues.append(HapticCue.SINGLE_PULSE)
            if not self._fired_late and elapsed >= self._cue_late_s:
                self._fired_late = True
                cues.append(HapticCue.DOUBLE_PULSE)
            if elapsed >= self._total_s:
                self._phase = TimerPhase.ALARM
                self._alarm_started_at = self._started_at + self._total_s
                cues.append(HapticCue.ALARM_CONTINUOUS)
                # Also check if caller ticked directly past the 10s auto-stop
                if (now - self._alarm_started_at) >= self.ALARM_DURATION_S:
                    self._phase = TimerPhase.IDLE
                    self._alarm_started_at = None
                    cues.append(HapticCue.OFF)
                return TimerTickResult(self._phase, 0.0, self._total_s, tuple(cues))

            remaining = max(0.0, self._total_s - elapsed)
            return TimerTickResult(TimerPhase.RUNNING, remaining, self._total_s, tuple(cues))

        # ALARM phase
        assert self._alarm_started_at is not None
        if (now - self._alarm_started_at) >= self.ALARM_DURATION_S:
            self._phase = TimerPhase.IDLE
            self._alarm_started_at = None
            cues.append(HapticCue.OFF)
        return TimerTickResult(self._phase, 0.0, self._total_s, tuple(cues))
