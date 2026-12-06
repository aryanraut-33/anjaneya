"""Unit tests for ephemeral audio buffer and MoonshineSttEngine interface."""

from __future__ import annotations

from pathlib import Path
import numpy as np

from anjaneya.stt import EphemeralAudioBuffer, MoonshineSttEngine


def test_ephemeral_buffer_concatenates_and_wipes_ram() -> None:
    buf = EphemeralAudioBuffer(sample_rate=16_000)
    buf.append(np.ones(8000, dtype=np.float32) * 0.5)
    buf.append(np.ones(8000, dtype=np.float32) * -0.25)
    assert buf.duration_ms == 1000

    out = buf.pop_all_and_wipe()
    assert out.shape == (16_000,)
    assert abs(float(out[0]) - 0.5) < 1e-6
    assert abs(float(out[9000]) + 0.25) < 1e-6
    assert buf.duration_ms == 0


def test_stt_engine_zero_disk_files_and_int16_normalization(tmp_path: Path) -> None:
    seen_shapes: list[tuple[int, float]] = []

    def fake_backend(audio: np.ndarray) -> str:
        seen_shapes.append((audio.size, float(np.max(np.abs(audio)))))
        return "incline dumbell press set one ten kg twelve reps"

    engine = MoonshineSttEngine(backend=fake_backend)
    pcm_i16 = (np.ones(16_000, dtype=np.int16) * 16384)
    before_files = set(tmp_path.iterdir())
    res = engine.transcribe_pcm(pcm_i16)
    after_files = set(tmp_path.iterdir())

    assert before_files == after_files  # zero audio persisted on disk
    assert res.audio_duration_ms == 1000
    assert res.text == "incline dumbell press set one ten kg twelve reps"
    assert seen_shapes[0][0] == 16_000
    assert abs(seen_shapes[0][1] - 0.5) < 1e-3
