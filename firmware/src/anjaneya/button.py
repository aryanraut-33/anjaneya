"""Deterministic debounced button, multi-click, and gated PTT controller."""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import List, Optional


class ButtonEventType(str, Enum):
    SINGLE_CLICK = "SINGLE_CLICK"
    DOUBLE_CLICK = "DOUBLE_CLICK"
    TRIPLE_CLICK = "TRIPLE_CLICK"
    PTT_START = "PTT_START"
    PTT_RELEASE = "PTT_RELEASE"
    PTT_TIMEOUT_CAP = "PTT_TIMEOUT_CAP"


@dataclass(frozen=True)
class ButtonEvent:
    kind: ButtonEventType
    timestamp: float
    duration_s: float = 0.0


class ButtonController:
    """Handles hardware switch bounce, 1x/2x/3x disambiguation, and gated PTT holds."""

    DEBOUNCE_S: float = 0.020
    MULTI_CLICK_WINDOW_S: float = 0.400
    HOLD_THRESHOLD_S: float = 0.450
    MAX_PTT_DURATION_S: float = 30.0

    def __init__(self) -> None:
        self._stable_pressed: bool = False
        self._pending_state: Optional[bool] = None
        self._pending_since: float = 0.0

        self._press_start: Optional[float] = None
        self._ptt_active: bool = False
        self._ptt_timed_out: bool = False
        self._ptt_started_at: float = 0.0

        self._click_count: int = 0
        self._last_release_at: Optional[float] = None

    @property
    def is_ptt_active(self) -> bool:
        return self._ptt_active

    def feed_edge(self, pressed: bool, now: float) -> List[ButtonEvent]:
        """Record a raw GPIO edge sample at monotonic time `now`."""
        events = self.tick(now)
        if pressed == self._stable_pressed:
            self._pending_state = None
            return events
        if self._pending_state != pressed:
            self._pending_state = pressed
            self._pending_since = now
        return events

    def tick(self, now: float) -> List[ButtonEvent]:
        """Advance debounce, hold detection, multi-click flush, and 30s PTT safety cap."""
        events: List[ButtonEvent] = []

        # 1. Resolve pending debounce transition if stable >= 20ms.
        if self._pending_state is not None and (now - self._pending_since) >= self.DEBOUNCE_S:
            transition_time = self._pending_since + self.DEBOUNCE_S
            new_state = self._pending_state
            self._pending_state = None
            if new_state != self._stable_pressed:
                self._stable_pressed = new_state
                if new_state:
                    self._on_press(transition_time)
                else:
                    events.extend(self._on_release(transition_time))

        # 2. Check hold -> PTT start (while still pressed).
        if (
            self._stable_pressed
            and not self._ptt_active
            and not self._ptt_timed_out
            and self._press_start is not None
            and (now - self._press_start) >= self.HOLD_THRESHOLD_S
        ):
            self._flush_clicks_if_any(events, now)
            self._ptt_active = True
            self._ptt_started_at = self._press_start + self.HOLD_THRESHOLD_S
            events.append(ButtonEvent(ButtonEventType.PTT_START, self._ptt_started_at))

        # 3. Enforce 30s stuck-button cap.
        if self._ptt_active and (now - self._ptt_started_at) >= self.MAX_PTT_DURATION_S:
            cap_at = self._ptt_started_at + self.MAX_PTT_DURATION_S
            self._ptt_active = False
            self._ptt_timed_out = True
            events.append(
                ButtonEvent(
                    ButtonEventType.PTT_TIMEOUT_CAP,
                    cap_at,
                    duration_s=self.MAX_PTT_DURATION_S,
                )
            )

        # 4. Flush multi-click burst after quiet window.
        if (
            self._click_count > 0
            and not self._stable_pressed
            and self._last_release_at is not None
            and (now - self._last_release_at) >= self.MULTI_CLICK_WINDOW_S
        ):
            self._flush_clicks_if_any(events, self._last_release_at + self.MULTI_CLICK_WINDOW_S)

        return events

    def _on_press(self, at: float) -> None:
        self._press_start = at
        self._ptt_timed_out = False

    def _on_release(self, at: float) -> List[ButtonEvent]:
        events: List[ButtonEvent] = []
        if self._ptt_active:
            dur = max(0.0, at - self._ptt_started_at)
            self._ptt_active = False
            self._press_start = None
            events.append(ButtonEvent(ButtonEventType.PTT_RELEASE, at, duration_s=dur))
            return events

        if self._ptt_timed_out:
            self._ptt_timed_out = False
            self._press_start = None
            return events

        self._press_start = None
        self._click_count = min(3, self._click_count + 1)
        self._last_release_at = at
        return events

    def _flush_clicks_if_any(self, events: List[ButtonEvent], at: float) -> None:
        if self._click_count <= 0:
            return
        mapping = {
            1: ButtonEventType.SINGLE_CLICK,
            2: ButtonEventType.DOUBLE_CLICK,
            3: ButtonEventType.TRIPLE_CLICK,
        }
        events.append(ButtonEvent(mapping[min(3, self._click_count)], at))
        self._click_count = 0
        self._last_release_at = None
