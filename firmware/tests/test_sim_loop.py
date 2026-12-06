"""End-to-end integration tests for display renderer and HandheldStateMachine simulator."""

from __future__ import annotations

from pathlib import Path
import numpy as np

from anjaneya.display import OledRenderer, OledScreenState
from anjaneya.sim import HandheldStateMachine
from anjaneya.storage import FlashQueueStore
from anjaneya.stt import MoonshineSttEngine


class FakeClock:
    def __init__(self, start: float = 100.0) -> None:
        self.t = start

    def __call__(self) -> float:
        return self.t

    def advance(self, delta: float) -> float:
        self.t += delta
        return self.t


def test_full_ptt_timer_and_oled_rendering(tmp_path: Path) -> None:
    clock = FakeClock(100.0)
    store = FlashQueueStore(tmp_path / "sim.db")
    stt = MoonshineSttEngine(backend=lambda _a: "barbel bench press set 1 sixty kg eight reps")
    fsm = HandheldStateMachine(store=store, stt=stt, clock_fn=clock, wall_epoch_fn=lambda: 1765000000)
    renderer = OledRenderer()

    # Hold button >= 450ms -> PTT_START
    fsm.feed_button(True)
    clock.advance(0.5)
    snap_rec = fsm.tick()
    assert snap_rec.screen == OledScreenState.RECORDING
    assert renderer.render(snap_rec).size == (128, 64)

    # Stream audio chunk in RAM and release -> queued to SQLite + TRANSCRIPT screen
    fsm.push_audio_chunk(np.ones(16_000, dtype=np.float32) * 0.1)
    fsm.feed_button(False)
    clock.advance(0.025)
    snap_tx = fsm.tick()
    assert snap_tx.screen == OledScreenState.TRANSCRIPT
    assert snap_tx.queued_count == 1
    assert store.pending()[0].raw_text == "barbel bench press set 1 sixty kg eight reps"
    assert renderer.render(snap_tx).size == (128, 64)

    # Double click -> 75s rest timer -> reaches alarm at +75s -> 1x dismisses
    clock.advance(3.0)
    for _ in range(2):
        fsm.feed_button(True)
        clock.advance(0.05)
        fsm.feed_button(False)
        clock.advance(0.05)
    clock.advance(0.45)
    snap_75 = fsm.tick()
    assert snap_75.screen == OledScreenState.TIMER_SET_75
    assert renderer.render(snap_75).size == (128, 64)

    clock.advance(75.0)
    snap_alarm = fsm.tick()
    assert snap_alarm.screen == OledScreenState.TIMER_ALARM
    assert renderer.render(snap_alarm).size == (128, 64)

    # Single click silences alarm back to READY
    fsm.feed_button(True)
    clock.advance(0.05)
    fsm.feed_button(False)
    clock.advance(0.45)
    snap_ready = fsm.tick()
    assert snap_ready.screen == OledScreenState.READY
    store.close()
