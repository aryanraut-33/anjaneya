# Anjaneya MVP (`v1.0`) — Iterative Implementation Plan

> **Status**: Approved (Milestone 1 Complete — Awaiting Gate 1 Sign-Off)  
> **Derived From**: [product-requirements.md](file:///Users/aryan/anjaneya/docs/product-requirements.md), [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md), [user-flows.md](file:///Users/aryan/anjaneya/docs/user-flows.md), [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md), and [AGENTS.md](file:///Users/aryan/anjaneya/AGENTS.md)  
> **Testing Companion**: [testing-strategy.md](file:///Users/aryan/anjaneya/docs/testing-strategy.md)  
> **Visual References**: ExcaliFlow [System Architecture](http://127.0.0.1:50427/?diagram=anjaneya-system-arch) and [User Flow & State Transitions](http://127.0.0.1:50427/?diagram=anjaneya-user-flow)

---

## 1. Goal Description
Build **Anjaneya v1.0**, a two-part, 100% offline-first fitness and Indian nutrition assistant:
1. **Anjaneya Handheld (`firmware/` + `hardware/`)**: A `< ₹4,000` DIY pocket device built on **Raspberry Pi Zero 2 W**, **INMP441 I2S mic**, **1.3" SH1106 OLED**, **12mm tactile button**, and **10mm coin haptic motor** powered by a **2000mAh LiPo + SPDT power switch**. It runs a single Python daemon (`anjaneya-daemon`) handling `75s`/`100s` staged haptic rest timers, gated push-to-talk capture, `≤ 1.5s` offline STT (`Moonshine Tiny` ONNX), a crash-safe SQLite flash queue, and a BLE GATT server.
2. **Anjaneya Android Companion (`mobile/`)**: A **Flutter** app for **Motorola G54 5G (12 GB RAM)** using `flutter_blue_plus` for on-demand `"Sync Now"` BLE pulls and `flutter_gemma` (`LiteRT-LM` + **`Gemma 4 E2B`**) for offline transcript cleanup, workout/diet classification, meal sorting, and per-item macro estimation—paired with **Personal Staples**, **Manual Edit (`Needs Review`)**, deterministic Dart macro summation, and `drift` SQLite persistence.

Because physical hardware components are currently being sourced, this plan executes on a **Risk-First Parallel Track** with **strict milestone gates** (requiring explicit user review and sign-off before advancing to each next milestone).

---

## 2. Locked Decisions (From `/grill-me` Interview)

| Decision Area | Confirmed Choice for MVP `v1.0` | Rationale / Impact |
| :--- | :--- | :--- |
| **Execution Track** | **Risk-First Parallel Track** (Software/AI spikes + UI/UX + BOM/Wiring while hardware is sourced) | De-risks `Gemma 4 E2B` JSON accuracy & `Moonshine Tiny` latency before hardware arrives. |
| **UI/UX Workflow** | **Figma First** (AMOLED dark gym-friendly theme + `128×64` OLED frames) → **Interactive HTML/ExcaliFlow spec** → **Flutter Material 3** | Validates ergonomics and information density on both phone and `1.3"` OLED before coding widgets. |
| **MVP `v1.0` Scope** | All `P0` features **+ `FR-11` (Personal Staples) + `FR-12` (Basic Manual Edit / Needs Review)**. Keep `FR-13` (timer cancel/pocket lock) & `FR-14` (BLE-configurable durations) in `v1.1` (`P1`). | Ensures Day-1 Indian meal macro accuracy (`"my protein shake"`, `"1 home chapati"`) and safe recovery from misparses. |
| **Battery Telemetry** | **Omit battery ADC hardware in `v1.0`**; show active session elapsed timer (`PWR OK • 00:14`) on OLED and `battery_mv: null` in `SYNC_STATUS`. | Keeps BOM strictly `< ₹4,000` and avoids extra I2C ADC wiring on Pi Zero 2 W (which has no onboard ADC). |
| **Hard Power-Off Safety** | **Read-Only OverlayFS** on Pi OS rootfs + **dedicated RW `/data` partition** for SQLite `logs.db` (`WAL` + `synchronous=FULL`). | Protects microSD from corruption when flipping the SPDT switch off abruptly after sessions. |
| **Simulators & Mocks** | **Both**: Flutter `FakeBleSyncRepository` (runs on Moto G54 5G) **+** Python `--sim` desktop mode on macOS (keyboard gestures, `128×64` OLED preview, Mac mic + `Moonshine Tiny`). | Enables independent verification of mobile AI and handheld state machine prior to Pi assembly. |
| **Gemma 4 E2B Delivery** | **USB ADB push / local file picker** into app storage for `v1.0` (optional one-time URL downloader in Settings later). | Fastest offline dev iteration for the ~2 GB `.litertlm` model without building resumable CDN downloaders upfront. |
| **BLE Security Staging** | Start with **open GATT + 128-bit UUID** during bench bring-up; enable **BlueZ Just Works / Numeric Comparison bonding** before field-testing. | Isolates GATT packet/MTU debugging from Android pairing-cache quirks. |
| **Enclosure Build** | **Parametric 3D-printed enclosure** (`OpenSCAD`) modeled in Milestone 4 once parts are sourced and caliper-measured. | Avoids guesswork tolerances across generic breakout boards and LiPo pouches (`~₹300–₹450` print cost). |
| **Repo & Governance** | **Monorepo** (`firmware/`, `mobile/`, `hardware/`, `design/`, `shared/`) with **strict milestone gates**. | Single source of truth for BLE GATT schema and 20-phrase benchmark corpus. |

---

## 3. Iterative Milestones & Deliverables

### Milestone 0: Toolchain, Monorepo Scaffold & Shared Contracts (`M0`)
*Goal: Establish a clean monorepo, verify local dev tools, and lock the shared BLE protocol + 20-phrase evaluation benchmark.*

- `shared/protocol/ble_gatt_spec.json` — Canonical 128-bit UUIDs (`ANJANEYA_SYNC_SERVICE`, `SYNC_STATUS`, `TIME_SYNC`, `LOG_STREAM`, `SYNC_CTRL`), MTU chunking header + CRC16 frame format, and `ACK` semantics.
- `shared/corpus/benchmark_20_phrases.json` — The 20-phrase personal test corpus (`10` gym sets + `10` Indian/high-protein meals including phonetic STT noise variants like `"turdal"`, `"dumbell"`, `"chapati"`, `"my protein shake"`) with golden expected structured JSON outputs and seeded Personal Staples.
- `firmware/` — Python `uv` project (`pyproject.toml`, `src/anjaneya/`, `tests/`).
- `mobile/` — Flutter project scaffold (`pubspec.yaml`, `lib/`, `test/`).
- `hardware/` — Final `< ₹4,000` BOM markdown, GPIO pinout wiring table, and `enclosure/` OpenSCAD folder (populated in `M4`).
- `design/` — UI/UX design tokens, interactive HTML prototype, and Figma file reference.
- **Gate 0 Exit Criteria**: `flutter doctor` passes for Android, `uv run pytest` runs clean, `shared/` contracts & 20-phrase corpus approved.

---

### Milestone 1: Figma UI/UX, Interactive Prototypes & Hardware BOM/Wiring (`M1`)
*Goal: Finalize every Android screen, every `128×64` OLED view, and the hardware BOM + wiring spec before writing app/firmware feature code (enclosure CAD deferred to `M4` once parts are in hand).*

- **Figma Design File (`Anjaneya MVP Design` via Figma MCP)**:
  - High-contrast AMOLED dark gym-friendly palette (`#0A0D12` canvas, `#141923` cards, `#10B981` emerald for Macros/Synced, `#F59E0B` amber for Pending/Needs Review, `#38BDF8` sky for Workouts) with `≥ 48dp` touch targets.
  - **Android Companion Screens**:
    1. **Sync & Today Hub**: Connection card (`Anjaneya-Fit` status + `"Sync Now"` primary CTA + LLM batch progress bar), quick summary of Today's Protein/Calories & Sets, and `"Needs Review"` badge if any entry failed strict JSON parse.
    2. **Today's Workouts**: Grouped by exercise (`Incline Dumbbell Press`), showing set rows (`Set 1 • 10 kg × 12`) with inline tap-to-edit sheet (`FR-12`).
    3. **Today's Meals & Macros**: Deterministic macro summary header (`kcal`, `P`, `C`, `F`), collapsible `Breakfast`, `Lunch`, `Dinner`, `Snacks` cards with per-item macros + inline edit/re-slot (`FR-12`).
    4. **Personal Staples (`FR-11`)**: Simple CRUD list mapping trigger phrases (`"my protein shake"`) to exact ingredient/macro definitions injected into the Gemma prompt.
    5. **Device & Model Setup**: `.litertlm` model file status/picker (`Gemma 4 E2B`), last BLE sync timestamp, and `FakeBleSyncRepository` toggle (dev mode).
  - **`128×64` Monochrome OLED State Frames** (pixel-grid verified): `BOOT`, `READY`, `RECORDING`, `TRANSCRIPT`, `TIMER_SET_75`, `TIMER_EX_100`, `TIMER_ALARM`.
- **`design/prototype/index.html` & `design/ui-spec.md`**: Interactive HTML/CSS simulator linking the clickable `128×64` OLED state machine (`1x`, `2x`, `3x`, `Hold`) with the mobile companion screens.
- **`hardware/bom.md` & `hardware/wiring.md`**: Verified `< ₹4,000` India shopping list and full GPIO/I2S/I2C/power wiring spec.
- **Gate 1 Exit Criteria**: User approves Figma designs, interactive HTML prototype, and BOM/wiring spec (ready to purchase parts).

---

### Milestone 2: Risk-First Edge AI & Local LLM Spikes (`M2`)
*Goal: Prove both critical AI components hit latency and accuracy targets before investing in full app/hardware plumbing.*

- **Mobile AI Spike (`mobile/`)**: Minimal Flutter runner on **Moto G54 5G** loading ADB-pushed `Gemma 4 E2B` (`.litertlm`), injecting Personal Staples, and running all 20 phrases from `shared/corpus/benchmark_20_phrases.json` to verify JSON schema validity, phonetic cleanup, macro classification (`≥ 95%`), and batch turnaround (`≤ 30s`).
- **Handheld Desktop Simulator (`firmware/`)**: Python `anjaneya --sim` mode on macOS with debounced button state machine (`button.py`), `time.monotonic()` rest timer (`timer.py`), resident `Moonshine Tiny` ONNX engine (`stt.py`), SQLite `WAL` queue (`storage.py`), and `128×64` OLED window (`display.py`).
- **Gate 2 Exit Criteria**: Python unit tests pass for button/timer/SQLite; `Gemma 4 E2B` achieves `≥ 95%` interpretability in `≤ 30s` on Moto G54 5G; desktop `Moonshine Tiny` baseline runs `≤ 1.5s` median STT.

---

### Milestone 3: Full Android Companion App (`mobile/`) with `FakeBleSyncRepository` (`M3`)
*Goal: Deliver the complete, testable Flutter Android application matching Figma designs, runnable daily on Moto G54 5G using simulated BLE logs.*

- `core/database/` — `drift` SQLite tables (`raw_sync_logs`, `workout_sets`, `diet_entries`, `personal_staples`) + deterministic macro aggregation queries (`SUM(kcal)`, `SUM(protein_g)`, etc. in Dart/SQL—never LLM math).
- `features/sync/` — `BleSyncRepository` abstraction + `FakeBleSyncRepository` + background `Isolate`/async LLM processor with single retry and `"Needs Review"` fallback card.
- `features/workouts/`, `features/diet/`, `features/staples/`, `features/settings/` — Complete Figma-matched Material 3 screens, Personal Staples CRUD (`FR-11`), inline edit sheets (`FR-12`), and `.litertlm` local file picker.
- **Gate 3 Exit Criteria**: `flutter test` passes; manual walkthrough on Moto G54 5G using `FakeBleSyncRepository` approved.

---

### Milestone 4: Hardware Bring-Up, Pi Firmware & Enclosure Fit (`M4`)
*(Executed once ordered hardware parts arrive)*

*Goal: Assemble hardware on bench/perfboard, tune `Moonshine Tiny` & Pi OS boot on Pi Zero 2 W, and validate physical enclosure.*

- Hardware HAL drivers (`gpiod` edge interrupts, GPIO PWM coin motor driver, ALSA `INMP441` I2S DTOverlay capture, `luma.oled` `SH1106` driver).
- `firmware/scripts/setup_pi.sh` & `firmware/systemd/anjaneya.service`: Raspberry Pi OS Lite 64-bit boot trimming (`≤ 15s` cold boot), persistent `/data/logs.db` partition, and `Moonshine Tiny` RAM/latency verification (`< 512 MB` total RSS, `≤ 1.5s` median STT; `Sherpa-ONNX` INT8 fallback if needed).
- Caliper-measure sourced boards, LiPo pouch, and wired stack dimensions, author `hardware/enclosure/anjaneya_case.scad` directly from exact measurements, 3D print, and assemble handheld unit.
- **Gate 4 Exit Criteria**: Spoken 20-phrase `INMP441` test hits `≤ 1.5s` median STT on Pi Zero 2 W; haptic alerts trigger within `< 200ms` jitter; `10×` abrupt SPDT power-cut tests yield `0` lost SQLite entries.

---

### Milestone 5: End-to-End BLE GATT Sync, Security Hardening & Gym Field Validation (`M5`)
*Goal: Connect physical handheld to Moto G54 5G over BLE, enable security + OverlayFS, and pass real-world gym & kitchen acceptance tests.*

- **Pi BlueZ D-Bus GATT Server** (`ble_server.py`) + **Flutter `RealBleSyncRepository`** (`flutter_blue_plus`) implementing `shared/protocol/ble_gatt_spec.json`: `SYNC_STATUS`, `TIME_SYNC`, chunked `LOG_STREAM` + CRC16, two-phase `ACK:<max_seq_id>`.
- **Stage 1 (Open GATT Bring-Up)**: Verify E2E transfer + `10×` simulated mid-sync BLE disconnects (`0` duplicate/lost logs).
- **Stage 2 (Hardening)**: Enable BlueZ **Just Works / Numeric Comparison BLE bonding** + lock Pi OS rootfs into **Read-Only OverlayFS** (`/data` remains persistent RW).
- **Gate 5 (`v1.0` Acceptance Gate)**: Complete a full `60–90 min` phone-free gym workout + full day of Indian meals with the enclosed device, sync over BLE to Moto G54 5G (`≤ 30s` turnaround), and confirm `≥ 20%` battery reserve remaining.

---

## 4. Verification Summary
Full test matrices, automated commands, fault-injection protocols, and field acceptance criteria live in [testing-strategy.md](file:///Users/aryan/anjaneya/docs/testing-strategy.md).
