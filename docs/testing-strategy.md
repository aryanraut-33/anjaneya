# Anjaneya MVP (`v1.0`) — Testing Strategy

> **Status**: Approved Baseline (Synced with Milestone 0)  
> **Derived From**: [product-requirements.md](file:///Users/aryan/anjaneya/docs/product-requirements.md), [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md), [user-flows.md](file:///Users/aryan/anjaneya/docs/user-flows.md), [implementation-plan.md](file:///Users/aryan/anjaneya/docs/implementation-plan.md), and [AGENTS.md](file:///Users/aryan/anjaneya/AGENTS.md)

---

## 1. Testing Philosophy & Pyramid
Anjaneya spans **embedded ESP32-P4 hardware + Edge STT + BLE GATT + mobile Flutter UI + on-device LLM inference**. Because hardware arrives mid-project and field failures (lost gym logs, corrupted microSD cards, inaccurate meal macros) erode daily trust, testing is structured into four progressive layers:

1. **Layer 1 — Pure Unit & State-Machine Tests (CI / Local Mac)**: Fast, deterministic tests for button debounce/disambiguation, `time.monotonic()` / `esp_timer` rest timers, crash-safe queue semantics, BLE CRC16 packet framing, Dart `drift` macro arithmetic, and LLM JSON parser/fallback logic.
2. **Layer 2 — On-Device Edge AI & LLM Corpus Benchmarks (`shared/corpus/benchmark_20_phrases.json`)**: Quantitative validation of handheld STT latency/intelligibility (`--sim` baseline + `esp32-pie-asr` hardware check) and `Gemma 4 E2B` structured extraction + Personal Staples injection across a 20-phrase Indian nutrition & lifting corpus.
3. **Layer 3 — Hardware-in-the-Loop & Fault-Injection Tests (FireBeetle 2 ESP32-P4 + Moto G54 5G)**: Real PDM/I2S, I2C OLED, GPIO/haptic verification, abrupt SPDT power-loss survival (`10×`) on the **4 GB HIKVISION microSDHC**, and mid-transfer BLE drop recovery (`10×`).
4. **Layer 4 — End-to-End Field Acceptance Trial**: Real `60–90 min` phone-free gym workout + full day of Indian home-cooked meals with battery reserve check.

> **Core Rule (`AGENTS.md`)**: Every bug fix gets a regression test, and no milestone gate passes without executing and observing actual test runs.

---

## 2. Test Environments & Tooling

| Component | Test Runner / Tooling | Mocked / Simulated Mode | Real Hardware Mode |
| :--- | :--- | :--- | :--- |
| **Handheld Firmware (`firmware/`)** | `uv run pytest` / `idf.py` | `anjaneya --sim` (macOS keyboard, Pillow/Tk OLED window, Mac mic / WAV fixtures) | **FireBeetle 2 ESP32-P4 (`DFR1172`)** (`ESP-IDF` + onboard PDM mic, `SH1106`, `4 GB` HIKVISION microSDHC, `ESP32-C6` NimBLE) |
| **Android Companion (`mobile/`)** | `flutter test`, `flutter drive` / ADB | `FakeBleSyncRepository` on Moto G54 5G / Android Emulator | `RealBleSyncRepository` (`flutter_blue_plus`) + `Gemma 4 E2B` on Moto G54 5G |
| **Shared Contract (`shared/`)** | Schema & Golden Corpus checks | JSON Schema + CRC16 round-trip cross-checks between Python and Dart | End-to-end BLE GATT transfer over `ESP32-C6` NimBLE ↔ Android |

---

## 3. Component Test Matrix

### 3.1 Handheld Firmware (`firmware/tests/`)
| Area | What Is Verified | Pass Target | Milestone |
| :--- | :--- | :--- | :--- |
| **Button Controller** (`FR-1`) | `20ms` debounce; `1x`, `2x`, `3x` within `400ms` window; `Hold > 450ms`; ignore spurious bounce/chatter. | `100%` state-transition accuracy across simulated edge sequences | `M2` |
| **Gated PTT Capture** (`FR-2`) | Mic opens strictly on `Hold` start, closes on release, enforces `30s` stuck-button safety cap, discards raw PCM from RAM post-STT. | `0` audio files persisted on disk; cap triggers cleanly at `30.0s` | `M2`, `M4` |
| **Rest Timer & Haptics** (`FR-5`) | `75s` mode triggers cues at `60s` & `70s` + `0s` alarm; `100s` mode at `80s` & `90s` + `0s` alarm; `1x` cancels alarm; `10s` auto-stop. | Drift `< ±0.5s` over `100s`; haptic trigger jitter `< 200ms` | `M2`, `M4` |
| **SQLite Flash Queue** (`FR-6`) | Atomic insert (`WAL` + `synchronous=FULL`), `uuid` uniqueness, pending query order (`seq_id ASC`), purge only on `ACK:<max_seq_id>`. | Capacity `≥ 500` entries; `0` corruption or lost rows | `M2`, `M4` |
| **BLE GATT Framing** (`FR-7`) | `SYNC_STATUS` (`battery_mv: null` in `v1.0`), `TIME_SYNC` epoch update, MTU chunking (`247–512B`), CRC16 verification, `RESEND:<seq_id>`. | Round-trip encode/decode parity between Python & Dart | `M0`, `M5` |
| **Offline STT Engine** (`FR-3`) | Resident `esp32-pie-asr` PSRAM load & post-release inference speed on `2–6s` utterances (`Moonshine Tiny` in `--sim`). | Median `≤ 1.5–2.0s` (hard ceiling `≤ 2.5s`); total PSRAM `< 32 MB` | `M2` (Mac), `M4` (`DFR1172`) |

### 3.2 Android Companion (`mobile/test/`)
| Area | What Is Verified | Pass Target | Milestone |
| :--- | :--- | :--- | :--- |
| **`drift` Schema & Deduplication** | `raw_sync_logs`, `workout_sets`, `diet_entries`, `personal_staples` CRUD; duplicate `device_uuid` ignored cleanly on retry. | `0` duplicate entries on simulated re-sync | `M3` |
| **Deterministic Macro Math** (`FR-10`) | Dart/SQL aggregation sums per-item `kcal`, `protein_g`, `carbs_g`, `fat_g` per meal slot and per day. | Exact arithmetic match (`±0.01`) regardless of LLM output totals | `M3` |
| **LLM JSON Resilience** | Valid JSON parsed into typed models; malformed JSON triggers single retry prompt; second failure creates `"Needs Review"` card without dropping log. | `0` dropped entries on malformed/adversarial LLM outputs | `M2`, `M3` |
| **Personal Staples Injection** (`FR-11`) | Editable staples (`"my protein shake"`, `"1 home chapati"`) dynamically injected into Gemma system prompt. | Staples macros reflected accurately in parsed output | `M2`, `M3` |
| **In-App Edit UI** (`FR-12`) | Widget tests for editing `exercise_name`, `weight_kg`, `reps`, `meal_slot`, and item macros, updating deterministic daily totals immediately. | Totals recompute immediately; `is_edited = true` persisted | `M3` |

---

## 4. The 20-Phrase Personal AI Evaluation Corpus (`shared/corpus/benchmark_20_phrases.json`)
Per [product-requirements.md](file:///Users/aryan/anjaneya/docs/product-requirements.md) Section 9, all AI milestones (`M2`, `M4`) are gated on a fixed 20-phrase corpus reflecting real gym & Indian kitchen usage:
- **10 Gym Phrases**: Compound & isolation lifts, weights in kg, sets/reps, plus realistic ASR misspellings (e.g., `"dumbell"`, `"barbel"`, `"lat pull down"`).
- **10 Diet Phrases**: Indian home-cooked & high-protein items (e.g., `"breakfast: my protein shake"`, `"lunch: 200gm cooked turdal, 150gm rice, 2 chapati"`, `"dinner: 2 whole egg omelette 3 boiled egg whites"`, `"snacks: 100gm paneer bhurji"`), including phonetic STT noise (`"turdal"`, `"roti"`, `"curd"`).
- **Acceptance Criteria**:
  - **Handheld STT Latency (`M4`)**: Median `≤ 1.5–2.0s`, P95 `≤ 2.5s` on **FireBeetle 2 ESP32-P4 (`DFR1172`)**.
  - **LLM End-to-End Interpretability (`M2`)**: `≥ 95%` (`≥ 19 / 20`) of spoken/noisy transcripts classified into the right category (`workout` vs `diet`), correct meal slot / exercise fields, and reasonable macro range by `Gemma 4 E2B` on Moto G54 5G.
  - **Batch Turnaround (`M2`, `M5`)**: Processing 20 entries sequentially/batched on Moto G54 5G completes in `≤ 30s`.

---

## 5. Hardware Fault-Injection & Resilience Protocols

### 5.1 SPDT Hard Power-Loss Durability Test (`M4` & `M5`)
1. Boot **FireBeetle 2 ESP32-P4 (`DFR1172`)** with the **4 GB HIKVISION microSDHC (`FAT32`)** mounted via `SDMMC`.
2. Record/insert 5 unsynced log entries; wait only for OLED `"Saved #N"` confirmation.
3. Immediately flip physical **SPDT power switch OFF**.
4. Wait 5s, flip ON, confirm cold boot `≤ 5s` (target ceiling `≤ 15s`), and verify all 5 entries intact and passing CRC32 verification on the microSD queue.
5. **Repeat `10×` cycles**. Pass criterion: **`0` lost entries, `0` DB corruption, clean boot every cycle**.

### 5.2 BLE Interrupted-Sync Recovery Test (`M5`)
1. Queue `10` entries on the handheld (`Q: 10`).
2. Tap **"Sync Now"** in Android app (`RealBleSyncRepository`).
3. Mid-stream (after ~5 packets received, before `ACK` is sent), physically kill BLE / flip SPDT switch OFF.
4. Confirm handheld still shows `Q: 10` (nothing purged before `ACK`).
5. Power handheld ON, tap **"Sync Now"** again.
6. Pass criterion: **All `10` entries arrive on Android (`0` lost, `0` duplicates via `device_uuid`), and handheld clears to `Q: 0` only after Android `drift` commit + `ACK`**.

---

## 6. Milestone Verification Commands & Gate Checklist

- **Gate 0 (`M0`)**: `flutter doctor`, `uv run pytest`, JSON schema validation on `shared/`.
- **Gate 1 (`M1`)**: Visual design sign-off on Figma + interactive HTML prototype walkthrough + BOM `< ₹4,000` audit.
- **Gate 2 (`M2`)**: `cd firmware && uv run pytest`; Moto G54 5G `Gemma 4 E2B` 20-phrase corpus benchmark (`≥ 95%` accuracy, `≤ 30s`).
- **Gate 3 (`M3`)**: `cd mobile && flutter test`; Moto G54 5G manual walkthrough with `FakeBleSyncRepository`.
- **Gate 4 (`M4`)**: `FireBeetle 2 ESP32-P4` hardware bench smoke checks (`I2C` OLED probe, onboard PDM mic capture, `GPIO21` haptic, `4 GB` microSD `SDMMC` mount) + spoken 20-phrase test (`≤ 2.0s` post-release transcript) + `10×` SPDT power-cut test.
- **Gate 5 (`M5` — `v1.0` Ship Gate)**: `10×` BLE fault-injection test + `ESP32-C6` NimBLE bonding verified + `FAT32` atomic queue verified + **1 full `60–90 min` phone-free gym workout & 1 full day of meals** with `≥ 20%` battery reserve.
