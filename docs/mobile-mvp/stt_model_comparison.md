# Mobile Offline STT Comparison — Anjaneya MVP (`v1.0-mobile`)

> **Target Device**: Motorola G54 5G (`arm64-v8a`, `12 GB` RAM, Android 15, 100% offline)  
> **Workload Profile**: Short (`2–6s`) Push-to-Talk utterances in noisy gym & Indian kitchen environments, piped into **Gemma 4 E2B** for phonetic cleanup + JSON extraction.  
> **Companion Docs**: [implementation_plan.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/implementation_plan.md) · [testing-strategy.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/testing-strategy.md)

---

## 1. Architectural Distinction (Important Before Comparing)

| Candidate | What It Actually Is | Acoustic Models Supported | Official Flutter Support |
| :--- | :--- | :--- | :--- |
| **Moonshine** *(Useful Sensors)* | **Model Family** (Encoder–Decoder with RoPE, variable-length input) | `Moonshine Tiny` (`~27.1M`), `Moonshine Base` (`~61.5M`) | Via **`sherpa_onnx`** (recommended) or custom FFI / ONNX Runtime |
| **`whisper.cpp`** *(ggerganov)* | **C/C++ Inference Engine** (`ggml`, ARM NEON / Vulkan) | **OpenAI Whisper only** (`tiny`, `base`, `small`, `q5_0`/`q8_0`) | Community wrappers (`whisper_ggml_plus`, `whisper_cpp_flutter_plus`) |
| **`sherpa_onnx`** *(k2-fsa)* | **Unified ONNX Inference Framework** (`onnxruntime` + Silero VAD) | **Moonshine**, **Whisper**, **Zipformer**, **SenseVoice**, **Paraformer** | Official **`sherpa_onnx`** package on `pub.dev` |

---

## 2. Head-to-Head Metrics Table

| Metric | Moonshine (`Tiny` / `Base` via ONNX) | `whisper.cpp` (Whisper `Base` / `Small` GGML) | `sherpa_onnx` — **Zipformer** (`int8` ONNX) | `sherpa_onnx` — **Whisper** (`Base` / `Small` `int8`) |
| :--- | :--- | :--- | :--- | :--- |
| **Parameter Count** | Tiny: `~27.1M` · Base: `~61.5M` | Base: `~72.6M` · Small: `~244M` | `~30M–70M` (architecture-dependent) | Base: `~72.6M` · Small: `~244M` |
| **On-Disk Model Size** | Tiny: `~55 MB` · Base: `~120 MB` *(smaller in `int8`)* | Base `q5_0`: `~57 MiB` · `q8_0`: `~78 MiB`<br>Small `q5_0`: `~181 MiB` · `q8_0`: `~252 MiB` | `~30–100 MB` (`int8`) | Base `int8`: `~140–150 MB` · Small `fp16/int8`: `~250–460+ MB` |
| **Runtime RAM Footprint** | Low (`~120–250 MB` estimate alongside ONNX) | Base `q5_0`: `~250–300 MB`<br>Small `q5_0`: `~400–500 MB` | Low (`~100–200 MB`) | Base: `~250–350 MB` · Small: `~500–700 MB` |
| **Coexistence with `Gemma 4 E2B` (`~2 GB` RAM)** | **Excellent** (minimal memory pressure on `12 GB` RAM) | **Good** (`Base`/`Small q5_0`); watch peak memory if kept resident with Gemma | **Excellent** (lightest runtime footprint) | **Good** (`Base`) / **Moderate** (`Small`, better unloaded/isolated) |
| **Audio Windowing & Padding** | **Variable-length (RoPE)** — processes only actual `2–6s` spoken audio | **Fixed `30s` window** — pads `3s` clip with `27s` of zeros | **Chunked / Variable-length** — no 30s padding | **Fixed `30s` window** — pads short clips to `30s` |
| **Short-Utterance Latency (`2–6s` PTT)** | **Fastest** (up to `~5×` faster than Whisper on short clips; typically `< 1s`) | **Slower** (`~1.5–4s+` for `Small q5_0` on mobile CPU due to `30s` padding) | **Ultra-fast** (`< 0.5–1.0s`, real-time factor `< 0.1–0.2×`) | **Slower** (same `30s` window overhead as `whisper.cpp`) |
| **Streaming Support (Live Words)** | **No** (utterance-level on release) | **No** (chunk/utterance-level) | **Yes** (true token-by-token streaming) | **No** (utterance-level) |
| **English Benchmark WER** | Matches or slightly beats Whisper `tiny.en` / `base.en` | Strong baseline; `Small` noticeably beats `Base`/`Tiny` on noisy audio | Very low WER on standard English (`LibriSpeech` / `GigaSpeech`) | Identical underlying Whisper accuracy (slight quantization delta) |
| **Indian-English & Hindi Food Vocabulary** *(`toor dal`, `chapati`, `bhurji`, `chilla`)* | **Good** when paired with `Gemma 4 E2B` cleanup; English-only phonetic spelling | **Strongest** (`Small` multilingual/English handles Indian accents & loanwords best out-of-the-box) | **Moderate** (trained mainly on US/UK English; weak on Hindi food nouns) | **Strong** (`Base`/`Small` handles accents & Indian dishes well) |
| **Short-Clip Edge Case (`< 1s` audio)** | Occasional repetition-loop quirk on `< 1s` clips *(mitigated by our `≥ 350ms` PTT guard)* | Stable on short clips (padded to `30s`) | Stable on short clips | Stable on short clips |
| **Built-in VAD (Silence Filtering)** | Not built-in (needs external VAD if open-mic; optional for PTT) | Optional via `whisper.cpp` VAD flags | **Built-in `Silero VAD`** in `sherpa_onnx` | **Built-in `Silero VAD`** in `sherpa_onnx` |
| **Android `16 KB` Page Size & `arm64-v8a` Maturity** | High via `sherpa_onnx` | Requires verifying wrapper (`whisper_ggml_plus` supports 16 KB pages) | **High** (official `sherpa_onnx` Android AAR / FFI) | **High** (official `sherpa_onnx` Android AAR / FFI) |
| **License** | MIT (`Moonshine` code/weights; verify specific v2 weights if used) | MIT | Apache-2.0 (`sherpa-onnx`) + model license | Apache-2.0 (`sherpa-onnx`) + MIT (Whisper) |

---

## 3. Decision Matrix for Anjaneya (`2–6s` PTT + `Gemma 4 E2B`)

| Priority Criterion | Winner | Why |
| :--- | :--- | :--- |
| **Snappiest Gym-Floor PTT (`< 1s` post-release)** | **Moonshine Base (via `sherpa_onnx`)** | Zero `30s` padding; computes only on the `2–6s` clip you actually spoke. |
| **Best Raw Spelling of Indian Dishes & Accents** | **Whisper Small (`q5_0` via `whisper.cpp` or `int8` via `sherpa_onnx`)** | Larger multilingual training corpus recognizes Indian-English accents and dish names natively. |
| **Lowest Integration & Maintenance Risk in Flutter** | **`sherpa_onnx` (running Moonshine OR Whisper)** | One official `pub.dev` package lets you swap between **Moonshine Base** and **Whisper** without changing app/recorder code. |
| **Live Word-by-Word Streaming While Holding Mic** | **Zipformer (via `sherpa_onnx`)** | Only option with native low-latency streaming, though weaker on Hindi food nouns. |

---

## 4. Locked Decision for `M3A`

> **Locked Choice (`2026-12-09`)**: **`sherpa_onnx` + Moonshine Base (`int8` ONNX)** as primary, with **Whisper (`int8` ONNX)** as fallback.

1. **Runtime (`sherpa_onnx`)**: Single Flutter runtime (`SherpaOnnxSttService`) running natively on Android `arm64-v8a` in a worker `Isolate`, supporting both Moonshine and Whisper behind one interface.
2. **Primary Model — `Moonshine Base (int8 / ONNX)`**: Because `Gemma 4 E2B` already passed **`20 / 20`** on noisy phonetic spellings (`"turdal"`, `"dumbell"`, `"barbel"`, `"panir burji"`), Anjaneya prioritizes **sub-second STT turnaround** and **low RAM/thermal overhead** between gym sets without `30s` zero-padding.
3. **Fallback Model — `Whisper (Base / Small int8 ONNX)`**: Kept ready as a drop-in fallback via `sherpa_onnx` only if `M3A`’s spoken 20-phrase Airplane Mode verification drops below `19 / 20` end-to-end accuracy.
