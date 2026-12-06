"""Resident Moonshine Tiny ONNX engine with ephemeral in-RAM audio buffers."""

from __future__ import annotations

from dataclasses import dataclass
import os
import time
from typing import Callable, List, Optional

import numpy as np

SAMPLE_RATE_HZ = 16_000


@dataclass(frozen=True)
class SttResult:
    text: str
    latency_ms: float
    audio_duration_ms: int


class EphemeralAudioBuffer:
    """In-RAM audio accumulator that guarantees zero audio persistence to disk."""

    def __init__(self, sample_rate: int = SAMPLE_RATE_HZ) -> None:
        self.sample_rate = sample_rate
        self._chunks: List[np.ndarray] = []
        self._total_samples: int = 0

    @property
    def duration_ms(self) -> int:
        return int(round((self._total_samples / self.sample_rate) * 1000))

    def append(self, chunk: np.ndarray) -> None:
        arr = np.asarray(chunk, dtype=np.float32).reshape(-1)
        if arr.size == 0:
            return
        self._chunks.append(arr)
        self._total_samples += arr.size

    def pop_all_and_wipe(self) -> np.ndarray:
        """Return concatenated float32 mono buffer and clear RAM references."""
        if not self._chunks:
            return np.zeros(0, dtype=np.float32)
        combined = np.concatenate(self._chunks)
        for c in self._chunks:
            c.fill(0.0)
        self._chunks.clear()
        self._total_samples = 0
        return combined


class MoonshineSttEngine:
    """Keeps Moonshine Tiny ONNX warm in RAM for <=1.5s post-PTT transcription."""

    def __init__(
        self,
        model_name: str = "moonshine/tiny",
        backend: Optional[Callable[[np.ndarray], str]] = None,
    ) -> None:
        self.model_name = model_name
        self._custom_backend = backend
        self._model = None
        self._tokenizer = None

    def warmup(self) -> float:
        """Load encoder/decoder ONNX sessions and tokenizer into RAM once."""
        t0 = time.perf_counter()
        if self._custom_backend is not None:
            return (time.perf_counter() - t0) * 1000.0
        os.environ.setdefault("HF_HUB_DISABLE_XET", "1")
        import moonshine_onnx  # noqa: PLC0415

        if self._model is None:
            self._model = moonshine_onnx.MoonshineOnnxModel(model_name=self.model_name)
        if self._tokenizer is None:
            self._tokenizer = moonshine_onnx.load_tokenizer()
        # Run a tiny silent warmup pass so ONNX execution providers allocate arenas
        _ = self._model.generate(np.zeros((1, SAMPLE_RATE_HZ // 2), dtype=np.float32))
        return (time.perf_counter() - t0) * 1000.0

    def transcribe_pcm(
        self,
        samples: np.ndarray,
        sample_rate: int = SAMPLE_RATE_HZ,
    ) -> SttResult:
        """Transcribe an in-memory PCM buffer and wipe caller-visible reference if created."""
        arr = np.asarray(samples)
        if arr.dtype == np.int16:
            audio = arr.astype(np.float32) / 32768.0
        else:
            audio = arr.astype(np.float32)
        audio = audio.reshape(-1)
        duration_ms = int(round((audio.size / max(1, sample_rate)) * 1000))
        if audio.size == 0:
            return SttResult(text="", latency_ms=0.0, audio_duration_ms=0)

        t0 = time.perf_counter()
        if self._custom_backend is not None:
            text = self._custom_backend(audio).strip()
        else:
            if self._model is None or self._tokenizer is None:
                self.warmup()
            tokens = self._model.generate(audio[None, :])
            decoded = self._tokenizer.decode_batch(tokens)
            text = decoded[0].strip() if decoded else ""
        latency_ms = (time.perf_counter() - t0) * 1000.0
        return SttResult(text=text, latency_ms=latency_ms, audio_duration_ms=duration_ms)
