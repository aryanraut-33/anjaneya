"""Anjaneya desktop simulator (--sim) and Moonshine Tiny ONNX benchmark runner."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import statistics
import time
from typing import Callable, Optional

import numpy as np

from anjaneya.button import ButtonController, ButtonEventType
from anjaneya.display import DisplaySnapshot, OledRenderer, OledScreenState
from anjaneya.storage import FlashQueueStore
from anjaneya.stt import EphemeralAudioBuffer, MoonshineSttEngine, SAMPLE_RATE_HZ
from anjaneya.timer import HapticCue, RestTimerController, TimerPhase


class HandheldStateMachine:
    """Orchestrates button events, rest timers, ephemeral audio/STT, SQLite queue, and OLED state."""

    OLED_IDLE_SLEEP_S = 15.0

    def __init__(
        self,
        store: FlashQueueStore,
        stt: MoonshineSttEngine,
        *,
        clock_fn: Callable[[], float] = time.monotonic,
        wall_epoch_fn: Callable[[], int] = lambda: int(time.time()),
    ) -> None:
        self.store = store
        self.stt = stt
        self._clock = clock_fn
        self._wall_epoch = wall_epoch_fn

        self.button = ButtonController()
        self.timer = RestTimerController()
        self.audio = EphemeralAudioBuffer(sample_rate=SAMPLE_RATE_HZ)

        self.power_on: bool = True
        self.screen: OledScreenState = OledScreenState.READY
        self.asleep: bool = False
        self.booted_at: float = self._clock()
        self.last_interaction_at: float = self.booted_at
        self.ptt_started_at: float = self.booted_at
        self.transcript_until: float = 0.0
        self.last_snippet: str = ""
        self.last_saved_seq: int = 0
        self.last_latency_ms: float = 0.0
        self.last_haptic: str = HapticCue.OFF.value

    def toggle_power(self, on: Optional[bool] = None) -> None:
        now = self._clock()
        self.power_on = (not self.power_on) if on is None else bool(on)
        self.timer.stop()
        _ = self.audio.pop_all_and_wipe()
        if self.power_on:
            self.booted_at = now
            self.last_interaction_at = now
            self.asleep = False
            self.screen = OledScreenState.READY
        else:
            self.screen = OledScreenState.OFF
            self.asleep = False

    def push_audio_chunk(self, chunk: np.ndarray) -> None:
        if self.power_on and self.button.is_ptt_active:
            self.audio.append(chunk)

    def feed_button(self, pressed: bool) -> None:
        if not self.power_on:
            return
        now = self._clock()
        for ev in self.button.feed_edge(pressed, now):
            self._handle_button_event(ev.kind, now)

    def tick(self) -> DisplaySnapshot:
        now = self._clock()
        if not self.power_on:
            return DisplaySnapshot(screen=OledScreenState.OFF)

        for ev in self.button.tick(now):
            self._handle_button_event(ev.kind, now)

        t_res = self.timer.tick(now)
        if t_res.haptic_cues:
            self.last_haptic = t_res.haptic_cues[-1].value

        if self.button.is_ptt_active:
            self.screen = OledScreenState.RECORDING
            self.asleep = False
        elif t_res.phase == TimerPhase.ALARM:
            self.screen = OledScreenState.TIMER_ALARM
            self.asleep = False
        elif t_res.phase == TimerPhase.RUNNING:
            self.screen = (
                OledScreenState.TIMER_SET_75
                if t_res.total_s == 75
                else OledScreenState.TIMER_EX_100
            )
            self.asleep = False
        elif self.screen == OledScreenState.TRANSCRIPT and now < self.transcript_until:
            self.asleep = False
        else:
            self.screen = OledScreenState.READY
            if (now - self.last_interaction_at) >= self.OLED_IDLE_SLEEP_S:
                self.asleep = True

        return DisplaySnapshot(
            screen=self.screen,
            queued_count=self.store.pending_count(),
            ble_status="ADV",
            session_elapsed_s=int(max(0.0, now - self.booted_at)),
            rec_elapsed_s=max(0.0, now - self.ptt_started_at) if self.button.is_ptt_active else 0.0,
            timer_remaining_s=t_res.remaining_s,
            timer_total_s=t_res.total_s,
            transcript_snippet=self.last_snippet,
            saved_seq_id=self.last_saved_seq,
            asleep=self.asleep,
        )

    def _handle_button_event(self, kind: ButtonEventType, now: float) -> None:
        self.last_interaction_at = now
        self.asleep = False
        if kind == ButtonEventType.SINGLE_CLICK:
            if self.timer.phase == TimerPhase.ALARM:
                cues = self.timer.dismiss_alarm()
                if cues:
                    self.last_haptic = cues[-1].value
            self.screen = OledScreenState.READY
        elif kind == ButtonEventType.DOUBLE_CLICK:
            res = self.timer.start_75(now)
            self.last_haptic = res.haptic_cues[-1].value
        elif kind == ButtonEventType.TRIPLE_CLICK:
            res = self.timer.start_100(now)
            self.last_haptic = res.haptic_cues[-1].value
        elif kind == ButtonEventType.PTT_START:
            _ = self.audio.pop_all_and_wipe()
            self.ptt_started_at = now
            self.screen = OledScreenState.RECORDING
        elif kind in (ButtonEventType.PTT_RELEASE, ButtonEventType.PTT_TIMEOUT_CAP):
            self._finalize_ptt(now)

    def _finalize_ptt(self, now: float) -> None:
        samples = self.audio.pop_all_and_wipe()
        if samples.size == 0:
            self.screen = OledScreenState.READY
            return
        res = self.stt.transcribe_pcm(samples, sample_rate=SAMPLE_RATE_HZ)
        samples.fill(0.0)
        self.last_latency_ms = res.latency_ms
        if res.text:
            rec = self.store.enqueue(
                res.text,
                duration_ms=res.audio_duration_ms,
                created_epoch=self._wall_epoch(),
            )
            self.last_saved_seq = rec.seq_id
            self.last_snippet = rec.raw_text
            self.screen = OledScreenState.TRANSCRIPT
            self.transcript_until = now + 2.5
        else:
            self.screen = OledScreenState.READY


def run_stt_benchmark(runs: int = 5) -> int:
    """Measure Moonshine Tiny ONNX warmup and median/p95 transcription latency on sample audio."""
    os.environ.setdefault("HF_HUB_DISABLE_XET", "1")
    import moonshine_onnx  # noqa: PLC0415

    engine = MoonshineSttEngine(model_name="moonshine/tiny")
    warmup_ms = engine.warmup()
    wav_path = moonshine_onnx.ASSETS_DIR / "beckett.wav"
    audio = moonshine_onnx.load_audio(wav_path)

    latencies = []
    last_text = ""
    for _ in range(max(1, runs)):
        res = engine.transcribe_pcm(audio, sample_rate=SAMPLE_RATE_HZ)
        latencies.append(res.latency_ms)
        last_text = res.text

    med = statistics.median(latencies)
    p95 = max(latencies)
    print(f"Warmup: {warmup_ms:.1f} ms")
    print(f"Inference runs ({len(latencies)}): {[round(x, 1) for x in latencies]}")
    print(f"Median: {med:.1f} ms | Max: {p95:.1f} ms | Transcript: {last_text!r}")
    return 0 if med <= 1500.0 else 1


def run_desktop_sim(db_path: Path) -> int:
    """Launch desktop --sim with Tkinter 128x64 OLED preview, Moonshine Tiny, and mic/sample input."""
    from anjaneya.display import TkOledWindow  # noqa: PLC0415

    os.environ.setdefault("HF_HUB_DISABLE_XET", "1")
    store = FlashQueueStore(db_path)
    stt = MoonshineSttEngine(model_name="moonshine/tiny")
    print("Warming Moonshine Tiny ONNX...")
    print(f"Ready in {stt.warmup():.0f} ms")
    fsm = HandheldStateMachine(store=store, stt=stt)
    renderer = OledRenderer()

    mic_stream = None
    try:
        import sounddevice as sd  # noqa: PLC0415

        def _mic_cb(indata, frames, _t, _status) -> None:  # type: ignore[no-untyped-def]
            fsm.push_audio_chunk(indata[:, 0])

        mic_stream = sd.InputStream(samplerate=SAMPLE_RATE_HZ, channels=1, dtype="float32", callback=_mic_cb)
        mic_stream.start()
    except Exception:
        mic_stream = None

    running = True

    def on_key(kind: str, keysym: str) -> None:
        nonlocal running
        k = keysym.lower()
        if kind == "press":
            if k == "q":
                running = False
            elif k == "p":
                fsm.toggle_power()
            elif k == "1":
                fsm.feed_button(True)
                fsm.feed_button(False)
            elif k == "2":
                now = time.monotonic()
                fsm._handle_button_event(ButtonEventType.DOUBLE_CLICK, now)
            elif k == "3":
                now = time.monotonic()
                fsm._handle_button_event(ButtonEventType.TRIPLE_CLICK, now)
            elif k == "v":
                import moonshine_onnx  # noqa: PLC0415

                audio = moonshine_onnx.load_audio(moonshine_onnx.ASSETS_DIR / "beckett.wav")
                now = time.monotonic()
                fsm._handle_button_event(ButtonEventType.PTT_START, now)
                fsm.push_audio_chunk(audio)
                fsm._handle_button_event(ButtonEventType.PTT_RELEASE, now + 0.5)
            elif k == "space":
                fsm.feed_button(True)
        elif kind == "release" and k == "space":
            fsm.feed_button(False)

    win = TkOledWindow(on_key_event=on_key)

    def _loop() -> None:
        if not running:
            win.root.destroy()
            return
        snap = fsm.tick()
        win.show(renderer.render(snap))
        win.root.after(50, _loop)

    win.root.after(50, _loop)
    try:
        win.root.mainloop()
    finally:
        if mic_stream is not None:
            mic_stream.stop()
            mic_stream.close()
        store.close()
    return 0


def main(argv: Optional[list[str]] = None) -> int:
    parser = argparse.ArgumentParser(prog="anjaneya", description="Anjaneya handheld edge runtime")
    parser.add_argument("--sim", action="store_true", help="Launch macOS desktop OLED & keyboard simulator")
    parser.add_argument("--benchmark-stt", action="store_true", help="Run Moonshine Tiny ONNX latency benchmark")
    parser.add_argument("--db", type=Path, default=Path(".sim_data/logs.db"), help="SQLite queue file path")
    args = parser.parse_args(argv)

    if args.benchmark_stt:
        return run_stt_benchmark()
    if args.sim:
        return run_desktop_sim(args.db)
    parser.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
