# Anjaneya Mobile-Only Offline MVP (`v1.0-mobile`) — Testing Strategy

> **Status**: Draft for Review (Mobile-Only Offline Track)  
> **Track**: **Mobile-Only Offline MVP** *(separate from the original handheld + BLE test strategy in [docs/testing-strategy.md](file:///Users/aryan/anjaneya/docs/testing-strategy.md))*  
> **Locked UI Reference**: [Figma — `anjaneya_final` (node `1-968`)](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1)  
> **Companion Docs**: [implementation_plan.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/implementation_plan.md) · [user_flows.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/user_flows.md)

---

## 1. Testing Philosophy & Pyramid

With the handheld device and BLE removed from MVP scope, reliability concentrates on **four mobile-only failure modes**: (1) offline STT accuracy/latency on Indian gym & food speech, (2) rest-timer & alarm reliability under screen-lock/backgrounding, (3) non-blocking `Gemma 4 E2B` extraction without ANRs or dropped logs, and (4) deterministic macro math + UI fidelity.

Testing is organized into four layers:
1. **Layer 1 — Pure Dart Unit & State-Machine Tests**: Deterministic tests for `RestTimerController` (`75s`/`100s` cue intervals, alarm auto-stop, concurrent PTT), `drift` SQLite CRUD & macro summation, `ExtractionQueueService` retry/`needs_review` transitions, and `LlmResponseParser` completeness/schema checks.
2. **Layer 2 — On-Device Offline AI Benchmarks (Moto G54 5G, Airplane Mode)**:
   - **STT Model Bake-Off (`M3A`)**: Compare **Moonshine Base (`int8` ONNX)** vs **Whisper Small (`int8` ONNX)** via `sherpa_onnx` on spoken 20-phrase Indian gym & meal audio.
   - **End-to-End Voice → STT → Gemma 4 E2B Pipeline**: Validate `≥ 95%` (`≥ 19 / 20`) structured accuracy with zero network access.
3. **Layer 3 — On-Device Resilience & Lifecycle Fault Tests (Moto G54 5G)**: Screen-lock/background timer alarm accuracy, mid-recording cue suppression (haptic-only during PTT), app force-kill during active Gemma queue, and missing/corrupt model recovery.
4. **Layer 4 — Real-World Offline Field Acceptance (`M3D`)**: Full `60–90 min` gym workout + full day of Indian meals in **Airplane Mode** with battery/thermal observation.

> **Core Rule (`AGENTS.md`)**: Every bug fix gets a regression test; never claim tests passed without running and observing them.
>
> **Known Host Test Note**: On macOS, `flutter test` against tests importing `flutter_gemma_litertlm` triggers native macOS asset downloads that fail TLS verification. Keep pure Dart unit tests (database, timer, queue, parser, STT interface mocks) decoupled from `flutter_gemma_litertlm` so host `flutter test` runs cleanly, and run `flutter analyze` + on-device Moto G54 5G (`ZD222GDXHR`) integration runs for native LiteRT-LM / Sherpa-ONNX verification.

---

## 2. Test Environments & Tooling

| Layer | Tooling / Runner | Target Device |
| :--- | :--- | :--- |
| **Pure Dart Unit & Widget Tests** | `flutter test` (pure Dart/Flutter mocks), `flutter analyze` | macOS Dev Host |
| **Native Build Verification** | `flutter build apk --debug` / `flutter build apk --release` | Android `arm64-v8a` |
| **On-Device Offline AI & Lifecycle** | `flutter run -d ZD222GDXHR` + In-App Benchmark Runner + ADB `logcat` | **Moto G54 5G (`ZD222GDXHR`, Android 15, Airplane Mode)** |

---

## 3. Component Test Matrix

| Area | What Is Verified | Pass Target | Milestone |
| :--- | :--- | :--- | :--- |
| **PTT Audio Recorder (`ptt_audio_recorder.dart`)** | Mic opens strictly on hold start, closes on release; `< 350ms` tap ignored; `30.0s` safety cap stops cleanly; `0` audio files written to storage. | `0` persisted audio files; cap & short-tap guard `100%` accurate | `M3A` |
| **Offline STT (`SherpaOnnxSttService`)** | Model loads cleanly from app storage; inference runs off UI isolate (no frame drop); Indian gym & meal utterances transcribe accurately. | Median post-release latency `≤ 2.0s`; `0` UI ANRs; winner locked | `M3A` |
| **End-to-End Voice → Gemma (`20-Phrase Corpus`)** | Spoken 20 phrases (`10` gym + `10` Indian meals) → Offline STT → `Gemma 4 E2B` (GPU) with Personal Staples injected. | `≥ 95%` (`≥ 19 / 20`) structured pass rate in **Airplane Mode** | `M3A` |
| **Rest Timer & Alarms (`RestTimerController`)** | `75s` cues at `60s` (`15s` left) & `70s` (`5s` left) + `75s` alarm; `100s` cues at `80s` (`20s` left) & `90s` (`10s` left) + `100s` alarm; `10s` alarm auto-stop; single-tap silence; persists across screen lock & app restart. | Timing drift `< ±0.5s`; cue jitter `< 250ms`; `100%` alarm delivery when locked | `M3B` |
| **Concurrent PTT + Active Timer** | Holding centre mic during an active `75s`/`100s` countdown does not pause/reset timer; timer cue switches to haptic-only during active recording. | Timer uninterrupted; no chime bleed into recorded PCM | `M3B`, `M3C` |
| **`drift` SQLite & Deterministic Math** | `raw_voice_logs`, `workout_sets`, `diet_entries`, `personal_staples` CRUD; exact `SUM(kcal, protein_g, carbs_g, fat_g)` per slot & per day. | Exact arithmetic (`±0.01`); `0` duplicate rows | `M3B` |
| **Non-Blocking Extraction Queue** | Serialized background processing; single repair retry; second failure creates `needs_review` without losing raw transcript; survives app kill. | `0` dropped logs across `10×` force-kill tests | `M3B` |
| **Personal Staples (`FR-11`) & Manual Edits (`FR-12`)** | Adding/editing staples updates subsequent Gemma outputs; editing workout sets or meal macros updates daily totals immediately (`is_edited = true`). | Immediate UI & DB recomputation | `M3C` |
| **Locked Figma UI Fidelity** | Visual & touch-target (`≥ 48dp`) parity against `anjaneya_final` (`Home`, `Workouts`, `Meals`, `Staples`, `Settings`) + new `Capture & Timer` screen. | User visual sign-off on Moto G54 5G | `M3C` |

---

## 4. STT Model Bake-Off Protocol (`M3A`)

To select the optimal offline STT model for Moto G54 5G (`12 GB` RAM):
1. Enable **Airplane Mode** on `ZD222GDXHR`.
2. Speak all **20 phrases** from [benchmark_20_phrases.json](file:///Users/aryan/anjaneya/shared/corpus/benchmark_20_phrases.json) naturally (normal gym/kitchen speaking pace, Indian-English pronunciation) using the PTT button for:
   - **Candidate A**: **Moonshine Base (`int8` ONNX)** via `sherpa_onnx`
   - **Candidate B**: **Whisper Small (`int8` ONNX)** via `sherpa_onnx`
3. Record for each candidate:
   - Cold model load time (`s`) & resident RAM delta (`MB`)
   - Median & P95 post-release STT latency (`ms`)
   - Downstream **`Gemma 4 E2B` end-to-end pass score (`/ 20`)** (the metric that actually matters — minor phonetic typos like `"turdal"` are acceptable if Gemma still extracts `"Toor Dal (cooked)"` cleanly)
4. Lock the candidate that meets **`≥ 19 / 20` end-to-end accuracy** with the **lowest median latency (`≤ 2.0s`)**.

---

## 5. Fault-Injection & Resilience Protocols

### 5.1 Screen-Lock & Background Rest Timer Test (`M3B`)
1. Start **`Set Rest · 75s`** on Moto G54 5G → immediately press hardware power button to lock screen.
2. Verify with a stopwatch:
   - Single haptic/cue fires at `60s ± 0.5s`
   - Double haptic/cue fires at `70s ± 0.5s`
   - Completion alarm fires at `75s ± 0.5s` and auto-stops after `10s` (or immediately on tap)
3. Repeat for **`Exercise Relax · 100s`** (`80s`, `90s`, `100s`) and repeat once while switching to another Android app (e.g., music player).

### 5.2 Queue Crash-Recovery Test (`M3B`)
1. Switch queue to **Manual Batch** (or dictate 3 phrases rapidly in **Auto-Process** mode).
2. While `Gemma 4 E2B` is actively parsing item #1, force-stop the app from Android recents (`am force-stop dev.anjaneya.anjaneya_mobile`).
3. Relaunch app → verify all 3 `raw_voice_logs` remain intact (`processing` row resets cleanly to `pending`), queue resumes automatically, and all 3 entries finish with `0` duplicates and `0` lost logs.

### 5.3 Airplane Mode & Missing-Model Test (`M3D`)
1. Turn **Airplane Mode ON** (Wi-Fi + Cellular + Bluetooth OFF).
2. Dictate 2 workout sets + 2 meals, run a `75s` timer, edit 1 meal item, add 1 Personal Staple, and restart the app.
3. Temporarily rename the `.litertlm` or ONNX model path → verify the app shows a clear recovery banner without crashing and still lets the user browse history and run rest timers.

---

## 6. Milestone Verification & Gate Checklist

- **Gate 3A (`M3A`)**: `flutter analyze` (`0` issues) + `flutter build apk --debug` + Moto G54 5G Airplane Mode STT bake-off (`≤ 2.0s` median STT, `≥ 19 / 20` voice-to-Gemma accuracy).
- **Gate 3B (`M3B`)**: Pure Dart `flutter test` passes (`drift`, macro math, `RestTimerController`, `ExtractionQueueService`) + Moto G54 5G screen-lock timer test + queue force-kill recovery test (`0` lost logs).
- **Gate 3C (`M3C`)**: `flutter analyze` (`0` issues) + widget tests pass + Moto G54 5G manual UI walkthrough approved against locked [Figma `anjaneya_final`](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1).
- **Gate 3D (`M3D` — Mobile MVP `v1.0` Ship Gate)**: `flutter build apk --release` installed on Moto G54 5G + **1 full `60–90 min` offline gym workout & 1 full day of Indian meals** completed with `0` crashes, `0` lost logs, and verified deterministic macro totals.
