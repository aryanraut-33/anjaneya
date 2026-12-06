# Anjaneya — Technical Architecture

> **Status**: Approved  
> **Derived From**: [product-requirements.md](file:///Users/aryan/anjaneya/docs/product-requirements.md), [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md), and [user-flows.md](file:///Users/aryan/anjaneya/docs/user-flows.md)  
> **Visual References**: ExcaliFlow diagrams `anjaneya-system-arch` and `anjaneya-user-flow`

---

## 1. System Overview & Architectural Principles
Anjaneya uses a **split edge-to-mobile offline architecture** designed around three constraints:
1. **Total DIY hardware BOM `< ₹4,000`**.
2. **Sub-1.5s post-release STT verification** on the handheld with **zero cloud calls**.
3. **Rich workout & Indian meal intelligence** running locally on a **Motorola G54 5G (12 GB RAM)** via Flutter.

Rather than forcing a weak microcontroller to run open-vocabulary STT or forcing a small handheld SBC to run a 2B LLM, Anjaneya splits workloads cleanly:
- **Handheld Edge Node (Raspberry Pi Zero 2 W + Python)**: Real-time button state machine, deterministic haptic rest timer, gated I2S audio capture, fast lightweight raw STT (`Moonshine Tiny` / `Sherpa-ONNX`), OLED UI, crash-safe SQLite flash queue, and BLE GATT peripheral.
- **Mobile Companion Node (Flutter + `flutter_gemma` on Moto G54 5G)**: On-demand BLE GATT central (`flutter_blue_plus`), `Gemma 4 E2B` (`LiteRT-LM`) transcript normalization/classification/macro JSON extraction, deterministic Dart arithmetic summation, and `drift` SQLite persistence.

---

## 2. Handheld Hardware Architecture & BOM (`< ₹4,000`)

### 2.1 Selected Hardware Components & Est. India BOM
| Subsystem | Selected Component | Interface / Spec | Est. India Cost (`₹`) | Source / Verification |
| :--- | :--- | :--- | :--- | :--- |
| **Compute & BLE** | **Raspberry Pi Zero 2 W** | Quad Cortex-A53 1 GHz, 512 MB LPDDR2, BLE 4.2, 40-pin GPIO | `₹1,770` inc. GST | Verified Thingbits/Silverline list (`[Verified]`) |
| **Microphone** | **INMP441 I2S MEMS Mic** | 24-bit digital I2S audio directly to Pi I2S pins | `~₹380` | Verified Amazon.in (`₹379`) |
| **Display** | **1.3" SH1106 OLED Module** | 128×64 monochrome, I2C (3.3V, 4 pins) | `~₹372` inc. GST | Verified ElectronicsComp (`₹315` ex-GST) |
| **Battery** | **3.7V 2000mAh LiPo Cell** | Single-cell LiPo with built-in protection circuit | `~₹448` inc. GST | Verified ElectronicsComp (`₹380` ex-GST) |
| **Power & Charging** | **TP4056 USB-C Charger + MT3608 5V Boost + SPDT Slide Switch** | Charges LiPo via USB-C; boosts 3.7V → 5.0V for Pi; physical power cutoff | `~₹150–₹200` | `[Estimate]` Indian maker stores |
| **Haptics & Input** | **10mm Coin Vibration Motor + N-MOSFET/2N2222 + Flyback Diode + 12mm Tactile Switch** | GPIO PWM-driven haptic; GPIO pull-up interrupt button | `~₹120–₹180` | `[Estimate]` Indian maker stores |
| **Storage & Case** | **16/32GB Class-10 microSD + 3D-printed / ABS Enclosure + Wires/Perfboard** | OS + STT model + SQLite flash queue; pocketable enclosure | `~₹450–₹600` | `[Estimate]` |
| **Total Estimated BOM** | | | **`~₹3,690 – ₹3,950`** | **Fits within `< ₹4,000` ceiling** |

### 2.2 Hardware Bus & Power Topology
- **I2S Bus**: Connects `INMP441` (`BCLK`, `LRCLK`, `DOUT`, `3.3V`, `GND`) directly to Raspberry Pi I2S PCM hardware pins using a standard ALSA I2S mic DTOverlay (zero USB dongle bulk).
- **I2C Bus (`i2c-1`)**: Connects `1.3" SH1106 OLED` (`SDA`, `SCL`, `3.3V`, `GND`).
- **GPIO Input**: Tactile push-button wired between GPIO pin and `GND` with internal pull-up enabled (active low).
- **GPIO Output (Haptic)**: Pi GPIO pins cannot safely source motor current (`~60–90 mA`) directly—GPIO drives a logic-level NPN transistor or N-MOSFET (`1kΩ` base/gate resistor) switching the coin vibration motor from the `5V`/`3.7V` rail, protected by a reverse `1N4148`/`1N5819` flyback diode across the motor terminals.
- **Power Cutoff**: SPDT physical slide switch placed between the LiPo/charger output and the 5V boost input guarantees **zero standby drain** when switched off between sessions.

---

## 3. Handheld Software Architecture (Python on Pi OS Lite 64-bit)

### 3.1 OS & Boot Optimization (`P0` Intentional Power-On)
- Base OS: **Raspberry Pi OS Lite (64-bit, Bookworm/Trixie)** for full ARM64 NEON acceleration and standard Python wheels.
- Boot trimming: Disable Wi-Fi (`rfkill` / `dtoverlay=disable-wifi` by default when not debugging, saving power & eliminating 2.4 GHz radio contention with BLE), disable HDMI, disable `apt-daily` / `ModemManager` / `cloud-init`, and start `anjaneya.service` early in `systemd` (`~8–15s` target cold boot).
- Storage safety: Mount `/var/log` in `tmpfs` (RAM) to reduce microSD wear, while keeping `/home/pi/anjaneya/data/logs.db` on persistent flash with **SQLite WAL + `synchronous=FULL`** so sudden power-off never corrupts saved entries.

### 3.2 Handheld Python Process Architecture
A single multi-threaded/asyncio Python daemon (`anjaneya-daemon`) keeps memory well under the `512 MB` RAM limit:
1. **`ButtonController` (`gpiod` / edge interrupts)**:
   - Hardware/software `20ms` debounce.
   - Classifies `1x` click, `2x` click (`≤ 400ms` inter-click window), `3x` click, and `Hold` (`> 450ms` continuous low).
2. **`AudioRecorder` (ALSA / `sounddevice` or `arecord` subprocess ring/buffer)**:
   - Opens I2S capture strictly on `Hold` start; writes `16 kHz / 16-bit mono PCM` to an in-memory buffer (`max 30s` safety cap) and closes immediately on button release.
   - **Privacy & Flash Hygiene**: Raw audio buffers stay in RAM only during the utterance and are discarded immediately after STT finishes (not persisted to disk).
3. **`OfflineSTTEngine` (Persistent Resident Model)**:
   - Loaded once at daemon startup to avoid per-utterance cold load penalty.
   - **Primary**: **`Moonshine Tiny` (ONNX Runtime)** — benchmarked at `~237ms` on Raspberry Pi for short utterances (`[Verified]` in [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md)).
   - **Fallback**: **`Sherpa-ONNX` streaming/offline Zipformer INT8** or **`Vosk` small-en (~50 MB)** if memory pressure on 512 MB requires a smaller footprint.
   - **Memory Budget (`512 MB` total)**: OS (~90 MB) + Python + ONNX/STT model (~120–180 MB) + BlueZ (~20 MB) leaves `> 200 MB` free headroom without heavy swap thrashing.
4. **`RestTimerService` + `HapticDriver`**:
   - Monotonic clock (`time.monotonic()`) countdown prevents wall-clock drift.
   - **75s Set Mode (`2x`)**: `150ms` haptic pulse at `60s` elapsed (`15s` left) and `70s` elapsed (`5s` left); at `75s`, repeating completion pulse pattern up to `10s` max (cancelled immediately by `1x` press).
   - **100s Exercise Mode (`3x`)**: `150ms` haptic pulse at `80s` elapsed (`20s` left) and `90s` elapsed (`10s` left); at `100s`, repeating completion pulse up to `10s` max (cancelled by `1x` press).
5. **`DisplayRenderer` (`luma.oled` SH1106)**:
   - Renders clean 128×64 views: Status header (BLE icon, queued log count `Q:N`), large countdown timer (`75s` / `100s`), recording indicator (`● REC`), and wrapped post-release raw STT text.
   - Auto-sleeps display after `15s` of idle (`1x` wakes).
6. **`LocalQueueStore` (SQLite)**:
   - Persists every transcript immediately upon STT completion.
7. **`BleGattServer` (BlueZ D-Bus GATT Peripheral via `bless` or `bluezero`/D-Bus)**:
   - Advertises as `"Anjaneya-Fit"` whenever powered on; exposes the custom Sync GATT service.

---

## 4. Mobile Companion Architecture (Flutter / Dart on Motorola G54 5G)

### 4.1 Frontend & Application Layers
- **Framework**: **Flutter (Dart)** targeting Android (`minSdk 26+` / Android 13–15 on Moto G54 5G, `12 GB RAM`).
- **State Management**: Lightweight **Riverpod** (or `ChangeNotifier` / `Provider`) separating BLE sync state, LLM processing queue, Workout tab, and Diet/Macros tab.
- **Core Packages**:
  - `flutter_blue_plus`: BLE scanning, bonding/connection, MTU negotiation (`247–512` bytes), GATT notifications/writes.
  - `flutter_gemma`: Google AI Edge **`LiteRT-LM`** runtime loading **`Gemma 4 E2B`** (`.litertlm`, ~2 GB footprint—comfortable inside Moto G54's 12 GB RAM).
  - `drift` (type-safe SQLite over `sqlite3_flutter_libs`): Local relational persistence for raw transcripts, workouts, meals, macro items, and personal staples.

### 4.2 Local LLM Pipeline (`flutter_gemma` + `Gemma 4 E2B`)
1. **Batch Processing on `"Sync Now"`**:
   - After BLE pull & Ack completes, all newly received `raw_logs` are processed sequentially (or in small batches of 3–5 entries) in a background Dart `Isolate` / async queue so UI stays responsive.
2. **Structured Extraction Prompt**:
   - System prompt includes the user's **Personal Staples** block (e.g., `"my protein shake = 1 scoop whey (24g P, 120 kcal) + 250ml toned milk"`) and instructs `Gemma 4 E2B` to:
     - Correct phonetic STT typos (`"turdal"` → `"Toor Dal (cooked)"`, `"dumbell"` → `"Dumbbell"`).
     - Classify entry `type`: `"workout"` or `"diet"`.
     - If `"workout"`: return array of `{ "exercise": str, "set_number": int, "weight_kg": float, "reps": int }`.
     - If `"diet"`: return `{ "meal_slot": "breakfast|lunch|dinner|snacks", "items": [{ "name": str, "qty_text": str, "kcal": float, "protein_g": float, "carbs_g": float, "fat_g": float }] }`.
3. **Resilience & Deterministic Math**:
   - Strict JSON schema parsing + single retry prompt if malformed JSON occurs; fallback to `"Needs Review"` unparsed card so a sync entry is never dropped.
   - **All meal totals and daily macro totals are summed deterministically in Dart (`drift` query / Dart fold)**—never trusting LLM mental addition.

---

## 5. Data Models (Handheld & Android)

### 5.1 Handheld SQLite Schema (`logs.db`)
```sql
CREATE TABLE raw_logs (
    seq_id        INTEGER PRIMARY KEY AUTOINCREMENT,
    uuid          TEXT NOT NULL UNIQUE,
    created_epoch INTEGER NOT NULL,      -- Best-effort timestamp (or monotonic offset + boot counter)
    duration_ms   INTEGER NOT NULL,
    raw_text      TEXT NOT NULL,
    synced        INTEGER NOT NULL DEFAULT 0  -- 0 = pending, 1 = acked
);
```
*(Note: Pi Zero 2 W lacks a battery-backed hardware RTC; if powered on completely offline without NTP, the handheld tags entries with `boot_seq + uptime_s` or receives current epoch time from Android upon each BLE connect so timestamps stay accurate!)*

### 5.2 Android `drift` SQLite Schema
- **`raw_sync_logs`**: `id`, `device_uuid` (unique deduplication key), `raw_text`, `recorded_at`, `llm_status` (`pending | parsed | failed`), `synced_at`.
- **`workout_sets`**: `id`, `raw_log_id` (FK), `session_date`, `exercise_name`, `set_number`, `weight_kg`, `reps`, `notes`, `is_edited`.
- **`diet_entries`**: `id`, `raw_log_id` (FK), `meal_date`, `meal_slot` (`breakfast | lunch | dinner | snacks`), `item_name`, `quantity_label`, `kcal`, `protein_g`, `carbs_g`, `fat_g`, `is_edited`.
- **`personal_staples`** (`P1`): `id`, `trigger_phrase`, `definition_text` (injected into Gemma prompt).

---

## 6. BLE GATT Sync Protocol Specification

Custom 128-bit UUID Service: **`ANJANEYA_SYNC_SERVICE`**

| Characteristic | Properties | Direction | Payload & Purpose |
| :--- | :--- | :--- | :--- |
| **`SYNC_STATUS`** | `Read`, `Notify` | Handheld → App | JSON/compact struct: `{ pending_count, battery_mv, fw_version }`. |
| **`TIME_SYNC`** | `Write` | App → Handheld | Android writes current UTC Unix epoch (`uint64`) on connect so handheld calibrates clock without internet/RTC. |
| **`LOG_STREAM`** | `Notify` | Handheld → App | Chunked JSONL/CBOR packets (`seq_id`, `uuid`, `ts`, `raw_text`) framed with packet header + CRC16 over negotiated BLE MTU. |
| **`SYNC_CTRL`** | `Write` | App → Handheld | Commands: `START_SYNC`, `ACK:<max_seq_id>`, `RESEND:<seq_id>`. Handheld marks `synced = 1` (and prunes old acked rows) **only after** `ACK` is received and Android commits `raw_sync_logs` to disk. |

---

## 7. Security, Privacy & Reliability Considerations
- **Zero Cloud Exposure**: Zero audio or logs leave the BLE link between Anjaneya and Moto G54 5G.
- **Ephemeral Audio**: Audio PCM stays in RAM during PTT capture and is discarded immediately post-STT—no lingering voice recordings on microSD.
- **BLE Access Control**: Enable BlueZ **Just Works / Numeric Comparison BLE Bonding** (`Bonded` trusted peer check) so random phones at the gym cannot read `LOG_STREAM` or send `ACK`.
- **Crash-Safe Sync**: Two-phase commit (`Android SQLite commit` → `BLE ACK` → `Handheld delete/mark synced`) prevents data loss if BLE drops mid-transfer. Deduplication by `uuid` prevents duplicate logs on retry.

---

## 8. Key Trade-Offs & Rejected Alternatives

| Decision | Chosen Approach | Rejected Alternative & Why |
| :--- | :--- | :--- |
| **Handheld Compute** | **Raspberry Pi Zero 2 W** | **ESP32-S3**: Too slow (`~6.3s+`) and RAM-limited (`512 KB`) for open-vocabulary Indian food & gym STT. **Luckfox Pico Plus**: Lacks built-in BLE. |
| **Display** | **1.3" SH1106 I2C OLED** | **2.13" E-Paper**: Slow refresh for 1s countdowns and ~3–4× pricier under `< ₹4,000` BOM. **0.96" OLED**: Too cramped for multi-line transcripts. |
| **Power Model** | **Intentional Power Switch** | **Always-on Linux idle**: Wastes battery between 2–3 hour meals and requires nightly charging; physical switch gives multi-day runtime. |
| **Local LLM Runtime** | **`flutter_gemma` (`LiteRT-LM`, `Gemma 4 E2B`)** | **Cloud Gemini/OpenAI API**: Breaks offline privacy & adds API cost. **External Nutrition DB (MFP/crowdsourced)**: Noisy Indian entries; pure LLM + Personal Staples + Dart summation keeps v1 clean. |
| **Clock Handling** | **Android `TIME_SYNC` over BLE** | **Hardware DS3231 RTC module**: Unnecessary extra PCB/coin-cell wiring when Android syncs time automatically over BLE on connect. |

---

## 9. Deployment & Build Topology
1. **Handheld (`firmware/`)**: Python package + `systemd` unit (`anjaneya.service`) deployed onto Raspberry Pi OS Lite 64-bit microSD image; hardware assembled on perfboard inside custom 3D-printed/ABS pocket enclosure.
2. **Android (`mobile/`)**: Flutter Android APK built locally (`flutter build apk --release`) and sideloaded via USB/ADB to Motorola G54 5G, with `Gemma 4 E2B` `.litertlm` model downloaded once to app storage during initial setup.
