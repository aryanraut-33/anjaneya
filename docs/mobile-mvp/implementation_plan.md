# Anjaneya Mobile-Only Offline MVP (`v1.0-mobile`) — Implementation Plan

> **Status**: Draft for Review (Starting Post-Milestone 2, UI Locked)  
> **Track**: **Mobile-Only Offline MVP** *(separate from the original handheld + BLE plan in [docs/implementation-plan.md](file:///Users/aryan/anjaneya/docs/implementation-plan.md))*  
> **Locked UI Reference**: [Figma — `anjaneya_final` (node `1-968`)](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1) · Local snapshot: [design/figma-locked/README.md](file:///Users/aryan/anjaneya/design/figma-locked/README.md)  
> **Companion Docs**: [user_flows.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/user_flows.md) · [testing-strategy.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/testing-strategy.md)

---

## 1. Goal & Scope Shift

Deliver **Anjaneya Mobile-Only MVP (`v1.0-mobile`)**: a **100% offline Android Flutter application** running on **Motorola G54 5G (12 GB RAM, `arm64-v8a`, Android 15)** with **no external handheld hardware and no BLE dependency**.

All voice capture, speech-to-text (STT), rest-timer countdowns/alarms, structured LLM extraction, macro math, and SQLite persistence run locally on the phone:
1. **New Capture & Rest Timer Screen**:
   - **Centre Tap-and-Hold Push-to-Talk (PTT) Button**: Gated microphone recording strictly while held (`30s` safety cap, zero raw audio saved to disk) → immediate on-device offline STT.
   - **Quick Rest Timer Buttons**:
     - **Set Rest (`75s`)**: Staged cues at `60s` elapsed (`15s` left) and `70s` elapsed (`5s` left) + completion alarm at `0s` (`75s` elapsed, max `10s` or one-tap silence).
     - **Exercise Relax (`100s`)**: Staged cues at `80s` elapsed (`20s` left) and `90s` elapsed (`10s` left) + completion alarm at `0s` (`100s` elapsed, max `10s` or one-tap silence).
2. **Upgraded On-Device Offline STT**: Because STT runs on the phone (`12 GB` RAM) instead of a constrained MCU (`32 MB` PSRAM), we replace `esp32-pie-asr` with **`sherpa_onnx`** running a higher-accuracy quantized ONNX model (**Whisper Small `int8`** vs **Moonshine Base `int8`**, benchmarked in `M3A`).
3. **Verified On-Device LLM (`Gemma 4 E2B`)**: Reuses the already-verified `flutter_gemma` (`LiteRT-LM` GPU) extraction pipeline from Milestone 2 (`20 / 20` pass rate on `ZD222GDXHR`), executed through a **non-blocking local queue** so dictation and rest timers never freeze on the gym floor.
4. **Full Locked UI + Local Data Layer**: Implements the locked Figma screens (`anjaneya_final`), `drift` SQLite persistence, deterministic Dart/SQL macro summation, **Personal Staples (`FR-11`)**, and **Manual Edit / Needs Review (`FR-12`)**.

---

## 2. Verified Baseline (Inherited — Already Complete)

| Completed Stage | Verified Deliverable | Status |
| :--- | :--- | :--- |
| **M0 — Scaffold & Corpus** | Flutter app in `mobile/` + 20-phrase Indian nutrition & gym benchmark (`shared/corpus/benchmark_20_phrases.json`). | Complete |
| **M1 — UI/UX Locked** | Finalized visual system & screens in [Figma `anjaneya_final`](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1). | Locked |
| **M2 — On-Device Gemma 4 E2B** | `Gemma 4 E2B` (`.litertlm`, GPU delegate, speculative decoding off, streaming async, domain-scoped repair, 1-to-1 clause coverage) passed **`20 / 20` (`100%`)** in `575.58s` on Moto G54 5G (`ZD222GDXHR`) with zero ANRs. | Complete |

---

## 3. Architectural Decisions (Mobile-Only MVP)

| Area | Decision | Rationale |
| :--- | :--- | :--- |
| **Offline STT Engine** | `sherpa_onnx` (`OfflineRecognizer`) + `record` (`16 kHz` mono PCM16 in-memory stream) | Proven C++/ONNX FFI on Android `arm64-v8a`; zero cloud calls; supports both Moonshine and Whisper behind one Dart interface (`LocalSttService`). |
| **STT Model Selection (KED)** | **KED — Finalized Default**: **`sherpa_onnx` + Whisper Base EN (`int8` ONNX)** | Key Engineering Decision locked after live Moto G54 5G testing against Moonshine Base (removed) and Qwen3-ASR 0.6B; Whisper Base EN (`int8`, ~153 MB) delivers the best balance of Indian-English/food accuracy, offline reliability, and RAM headroom alongside `Gemma 4 E2B`. |
| **Model Storage** | App-external files dir (`/sdcard/Android/data/dev.anjaneya.anjaneya_mobile/files/`) via ADB push or local file picker | Consistent with existing `Gemma 4 E2B` `.litertlm` setup; keeps APK small and 100% offline. |
| **Non-Blocking AI Queue** | Decouple **Capture (`≤ 1.5s` STT)** from **LLM Structuring (`~20–45s` Gemma)** via `raw_voice_logs` SQLite queue | User finishes a set, dictates in 3s, sees raw transcript in ~1s, and starts the 75s rest timer immediately while Gemma parses in the background (or on-demand when user taps `"Process Queue"`). |
| **Rest Timer Reliability** | Monotonic/wall-clock target timestamp (`endsAt`) + Android Foreground Service / Local Notifications + `Vibration` / `AudioPlayer` | Guarantees `< ±0.5s` accuracy and reliable `60s`/`70s`/`75s` and `80s`/`90s`/`100s` alerts even when screen locks or user switches tabs. |
| **Persistence & Math** | `drift` SQLite (`raw_voice_logs`, `workout_sets`, `diet_entries`, `personal_staples`) + deterministic Dart/SQL `SUM()` | Zero LLM arithmetic drift; survives app kills and phone reboots with zero lost entries. |
| **UI Navigation Adjustment** | Replace the former centre `"SYNC"` dock action with the **Capture & Timer** screen entry point | Eliminates BLE sync UX while keeping single-thumb gym ergonomics on the centre dock button. |

---

## 4. Iterative Milestones (Post-M2 Forward Path)

### Milestone 3A: On-Device Offline STT & Push-to-Talk Spike (`M3A`)
*Goal: Prove fast, accurate, 100% offline speech recognition on Moto G54 5G for Indian gym & meal dictation and lock the STT model.*

- **Deliverables**:
  - `mobile/lib/stt/local_stt_service.dart` — Abstract `LocalSttService` interface + `SherpaOnnxSttService` implementation (runs inference off the UI isolate via `Isolate.run` / worker isolate so UI never janks).
  - `mobile/lib/stt/ptt_audio_recorder.dart` — `record` PCM16 `16 kHz` mono in-memory buffer with strict press-and-hold gating, `30s` max safety cap, minimum-duration guard (`< 350ms` ignored as accidental tap), and zero disk writes.
  - Extend `mobile/lib/features/benchmark/` with a **Live Spoken STT Benchmark** tab to compare **Moonshine Base (`int8`)** vs **Whisper Small (`int8`)** on Moto G54 5G against all 20 phrases (spoken aloud in Airplane Mode) and pipe transcripts directly into `GemmaExtractionService`.
- **Gate 3A Exit Criteria**:
  - `flutter analyze` passes (`0` issues) and APK builds cleanly.
  - Winner STT model locked with median post-release latency **`≤ 2.0s`** on Moto G54 5G.
  - End-to-end **Spoken Voice → Offline STT → Gemma 4 E2B** achieves **`≥ 95%` (`≥ 19 / 20`)** structured accuracy in **Airplane Mode**.

---

### Milestone 3B: Local `drift` Database, Extraction Queue & Rest Timer Engine (`M3B`)
*Goal: Build the crash-safe local data layer, background Gemma queue, and rock-solid `75s`/`100s` rest timer engine.*

- **Deliverables**:
  - `mobile/lib/core/database/app_database.dart` (`drift` SQLite):
    - `raw_voice_logs` (`id`, `uuid`, `captured_at`, `raw_transcript`, `stt_model`, `stt_latency_ms`, `parse_status` [`pending` | `processing` | `parsed` | `needs_review`], `error_note`, `retry_count`).
    - `workout_sets` (`id`, `log_id`, `logged_date`, `exercise_name`, `set_number`, `weight_kg`, `reps`, `is_edited`).
    - `diet_entries` (`id`, `log_id`, `logged_date`, `meal_slot`, `item_name`, `quantity_label`, `kcal`, `protein_g`, `carbs_g`, `fat_g`, `is_edited`).
    - `personal_staples` (`id`, `trigger_phrase`, `canonical_name`, `default_quantity`, `kcal`, `protein_g`, `carbs_g`, `fat_g`, `updated_at`).
    - Deterministic SQL/Dart aggregate queries for daily totals, meal-slot totals, and 7-day history.
  - `mobile/lib/features/queue/extraction_queue_service.dart`:
    - Serialized single-worker queue reading `pending` rows from `raw_voice_logs`, injecting current `personal_staples` into `GemmaExtractionService`, writing parsed rows atomically in a `drift` transaction.
    - Single automatic repair retry; second failure marks row `needs_review` without losing the raw transcript.
    - Configurable queue mode: **Auto-Process** (runs automatically after dictation) or **Manual Batch** (queues transcripts during gym session to save battery/thermals, processes all on tap).
  - `mobile/lib/features/timer/rest_timer_controller.dart`:
    - State machine: `IDLE` → `RUNNING_SET_75` / `RUNNING_EX_100` → `ALARM_RINGING` → `IDLE`.
    - Exact cue schedule:
      - `75s` Set Rest: cue at `60s` elapsed (`15s` left), cue at `70s` elapsed (`5s` left), alarm at `75s` (`0s` left).
      - `100s` Exercise Relax: cue at `80s` elapsed (`20s` left), cue at `90s` elapsed (`10s` left), alarm at `100s` (`0s` left).
    - Alarm auto-stops after `10s` or immediately on single tap; Android foreground service + vibration pattern + local audio chime ensures alerts fire when screen is locked.
- **Gate 3B Exit Criteria**:
  - Pure Dart unit tests pass for `drift` CRUD, deterministic macro sums, queue retry/`needs_review` transitions, and `RestTimerController` state/cue timing.
  - On-device verification on Moto G54 5G: `75s` & `100s` cues and completion alarms fire within `< ±0.5s` drift with screen locked; killing the app mid-queue loses `0` `raw_voice_logs`.

---

### Milestone 3C: Locked Figma UI & Capture/Timer Screen (`M3C`)
*Goal: Deliver the complete Flutter UI matching the locked Figma `anjaneya_final` design plus the new offline Capture & Rest Timer screen.*

- **Deliverables**:
  - **Design System & Theme (`mobile/lib/core/theme/`)**: Tokens, typography, spacing, and components matching [Figma `anjaneya_final`](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1).
  - **New Screen — Capture & Rest Timer (`mobile/lib/features/capture/`)**:
    - Centre **Tap & Hold** microphone puck (haptic tick on press, live elapsed timer + subtle audio level ring while held, `30s` safety cap, instant STT transcript toast/card on release).
    - Quick **`Set · 75s`** and **`Exercise · 100s`** buttons with active countdown ring, next-cue badge (`Cue at 15s` / `Cue at 5s`), and one-tap **Stop Alarm / Reset**.
    - Simultaneous operation: user can Tap & Hold to dictate a set while a rest timer is actively counting down.
    - Compact queue indicator (`Pending: N` / `Parsing...` / `Needs Review: N`).
  - **Core App Screens (from Locked Figma)**:
    1. **Home Dashboard**: Daily readiness/macro ring, 7-day trend, recent workout/diet logs, pending/needs-review pill.
    2. **Workouts**: Date stepper + History Calendar modal, grouped exercise cards, inline **Edit Workout Set** bottom sheet (`FR-12`).
    3. **Meals & Macros**: Date stepper, deterministic macro summary (`kcal`, `P`, `C`, `F`), Breakfast / Lunch / Dinner / Snacks sections, inline **Edit / Resolve Meal** sheet (`FR-12`).
    4. **Personal Staples (`FR-11`)**: CRUD list + **Add / Edit Staple** sheet dynamically bound to `GemmaExtractionService`.
    5. **Settings & Offline Models**: Local `.litertlm` (`Gemma 4 E2B`) + ONNX STT model status/picker, GPU/CPU toggle, Auto vs Manual Queue toggle, timer alert mode (Vibrate + Chime / Vibrate Only), and Benchmark launcher.
- **Gate 3C Exit Criteria**:
  - `flutter analyze` (`0` issues) + widget tests pass.
  - Side-by-side visual & ergonomic walkthrough on Moto G54 5G approved by user against locked Figma `anjaneya_final`.

---

### Milestone 3D: Offline Field Hardening & Gym/Kitchen Acceptance (`M3D` — Ship Gate)
*Goal: Validate real-world daily reliability, battery/thermal behavior, and edge cases in 100% Airplane Mode.*

- **Deliverables**:
  - End-to-end **Airplane Mode** audit (verify zero network permissions/calls required).
  - Model-missing / corrupt-file graceful empty states & recovery prompts.
  - Thermal & battery profiling on Moto G54 5G over a full gym session + full day of meals.
  - Release-profile (`flutter build apk --release`) performance check (startup time, STT latency, Gemma GPU stability).
- **Gate 3D (Mobile MVP `v1.0` Ship Gate) Exit Criteria**:
  - `1` complete real `60–90 min` gym workout + `1` full day of Indian meals logged strictly offline on Moto G54 5G with `0` lost logs, `0` ANRs/crashes, accurate rest-timer alerts, and clean deterministic daily macro totals.

---

## 5. Repo Structure Changes (Mobile-Only Focus)

Existing `firmware/` and `hardware/` directories remain untouched in the repository as archived reference for future hardware iterations. Active MVP development occurs exclusively under `mobile/`:

```text
mobile/lib/
├── main.dart
├── core/
│   ├── database/          # drift tables, DAOs, deterministic macro queries
│   ├── theme/             # tokens & styles from locked Figma anjaneya_final
│   └── services/          # model paths, local notifications, audio/haptics
├── ai/                    # (Verified M2) Gemma 4 E2B engine, prompts, parser
├── stt/                   # (M3A) LocalSttService, SherpaOnnxSttService, PTT recorder
└── features/
    ├── capture/           # (M3C) New Tap-and-Hold Mic + 75s/100s Rest Timer screen
    ├── timer/             # (M3B) RestTimerController + foreground service alerts
    ├── queue/             # (M3B) Non-blocking Gemma extraction queue
    ├── home/              # (M3C) Dashboard (locked Figma)
    ├── workouts/          # (M3C) Workouts log + edit sheet + history calendar
    ├── meals/             # (M3C) Meals & Macros + edit/resolve sheet
    ├── staples/           # (M3C) Personal Staples CRUD (FR-11)
    ├── settings/          # (M3C) Offline model paths, queue & alert prefs
    └── benchmark/         # (M2 + M3A) 20-phrase LLM & live spoken STT runner
```
