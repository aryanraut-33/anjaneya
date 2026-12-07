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

Rather than forcing a low-memory MCU to stream raw audio to a phone or forcing a tiny handheld to run a 2B LLM, Anjaneya splits workloads cleanly while remaining **100% phone-free in the gym**:
- **Handheld Edge Node (DFRobot FireBeetle 2 ESP32-P4 `DFR1172` + ESP-IDF C++ FreeRTOS)**: Real-time button state machine (`GPIO20`), deterministic `esp_timer` haptic rest timer (`GPIO21`), gated mic capture (onboard PDM mic or optional external `INMP441` I2S), fast 100% phone-free open-vocabulary STT (`esp32-pie-asr` 2/4-bit transducer loaded into `32 MB` PSRAM from microSD), `1.3" SH1106` OLED UI (`GPIO7/8`), crash-safe persistent queue on the **`4 GB` HIKVISION microSDHC (`FAT32`)** / Flash, and **BLE 5 GATT** via the onboard `ESP32-C6` co-processor (`Wi-Fi 6 / BLE 5`).
- **Mobile Companion Node (Flutter + `flutter_gemma` on Moto G54 5G)**: On-demand BLE GATT central (`flutter_blue_plus`), `Gemma 4 E2B` (`LiteRT-LM`) transcript normalization/classification/macro JSON extraction, deterministic Dart arithmetic summation, and `drift` SQLite persistence.

---

## 2. Handheld Hardware Architecture & BOM (`< ₹4,000`)

### 2.1 Selected Hardware Components & Est. India BOM
| Subsystem | Selected Component | Interface / Spec | Est. India Cost (`₹`) | Source / Verification |
| :--- | :--- | :--- | :--- | :--- |
| **Compute & Wireless** | **DFRobot FireBeetle 2 ESP32-P4 (`DFR1172`)** | Dual RISC-V `360 MHz` + AI SIMD, `32 MB` PSRAM, `16 MB` Flash, onboard `ESP32-C6` (`Wi-Fi 6 + BLE 5`), TF slot, PDM mic, `25.4×60mm` | `₹2,035.50` *(or `₹2,409` Robu)* | Verified Evelta (`147-DFR1172`) / Robu (`R256483`) (`[Verified]`) |
| **Microphone** | **Onboard PDM Mic (`DFR1172`)** *(Optional `INMP441` I2S `~₹380`)* | Digital `16 kHz` capture (`GPIO9/12` onboard, or external I2S `3.3V`) | `₹0` *(`~₹380` opt.)* | Integrated on `DFR1172` |
| **Display** | **1.3" SH1106 OLED Module** | 128×64 monochrome, I2C (`GPIO7` SDA / `GPIO8` SCL, `3.3V`) | `~₹372` inc. GST | Verified ElectronicsComp (`₹315` ex-GST) |
| **Battery** | **3.7V 2000mAh LiPo Cell** | Single-cell LiPo with built-in protection circuit | `~₹448` inc. GST | Verified ElectronicsComp (`₹380` ex-GST) |
| **Power & Charging** | **TP4056 USB-C Charger + MT3608 5V Boost + SPDT Slide Switch** | Charges LiPo via USB-C; boosts 3.7V → `5.05V` into `DFR1172` `VCC`; physical power cutoff | `~₹150–₹200` | `[Estimate]` Indian maker stores |
| **Haptics & Input** | **10mm Coin Vibration Motor + N-MOSFET/2N2222 + Flyback Diode + 12mm Tactile Switch** | `LEDC` PWM haptic on `GPIO21`; GPIO pull-up interrupt button on `GPIO20` | `~₹120–₹180` | `[Estimate]` Indian maker stores |
| **Storage & Case** | **HIKVISION 4 GB Class-10 microSDHC + 3D-printed / ABS Enclosure + Wires/Perfboard** | Holds `esp32-pie-asr` neural weights (`~27 MB`) + `FAT32` log queue; pocket enclosure | `₹369` + `~₹350–₹450` | Verified Amazon.in (`₹369`) + `[Estimate]` |
| **Total Estimated BOM** | | | **`~₹3,580 – ₹3,795`** | **Fits within `< ₹4,000` ceiling** |

### 2.2 Hardware Bus & Power Topology
- **Audio Input**: Uses `DFR1172`'s integrated PDM digital microphone (`GPIO12` CLK, `GPIO9` DATA) via ESP-IDF `I2S` PDM RX mode (with pins `GPIO4/5/22` reserved cleanly if swapping in an external `INMP441` I2S mic).
- **I2C Bus (`I2C0`)**: Connects `1.3" SH1106 OLED` (`SDA` = `GPIO7`, `SCL` = `GPIO8`, `3.3V`, `GND`) at `400 kHz`.
- **GPIO Input**: Tactile push-button wired between `GPIO20` and `GND` with internal pull-up enabled (active low).
- **GPIO Output (Haptic)**: ESP32-P4 GPIO pins cannot safely source motor current (`~60–90 mA`) directly—`GPIO21` drives a logic-level NPN transistor or N-MOSFET (`1kΩ` base/gate resistor) switching the coin vibration motor from the `5V`/`3.7V` rail, protected by a reverse `1N4148`/`1N5819` flyback diode across the motor terminals.
- **Power Cutoff**: SPDT physical slide switch placed between the LiPo/charger output and the `MT3608` 5V boost input guarantees **zero standby drain** when switched off between sessions (`DFR1172` deep-sleep draws `~31.5 mA` at 5V `VCC`, making physical cutoff essential).

---

## 3. Handheld Software Architecture (ESP-IDF C++ FreeRTOS on FireBeetle 2 ESP32-P4)

### 3.1 Firmware & Storage Safety (`P0` Intentional Power-On)
- Runtime: **ESP-IDF FreeRTOS (C/C++, `CONFIG_IDF_TARGET="esp32p4"` rev `v1.0` @ `360 MHz`)** — instant cold boot (`~2–3s` including loading `~27 MB` ASR weights from the `4 GB` microSD into `32 MB` PSRAM, well below the `≤ 15s` target!). *(Note: the desktop Python `--sim` runner in `firmware/` stays intact as a fast macOS/CI state-machine & UI simulator matching exact hardware timings.)*
- Radio link: Built-in **`ESP32-C6-MINI-1`** co-processor over SDIO (`esp_hosted`, `GPIO14–19`, `GPIO6`, `GPIO54`) exposing **NimBLE GATT (`BLE 5`)** (`Wi-Fi 6` disabled during gym mode to conserve battery).
- Storage safety: Mounts the **4 GB HIKVISION microSDHC** (`SDMMC` 4-bit on `GPIO39–44`, **`FAT32`**) for `esp32-pie-asr` model weights (`~27 MB`) and appends crash-safe `JSONL`/journaled log records (`fsync` + `flush` + CRC32) alongside internal Flash `LittleFS` staging so sudden SPDT power-off never corrupts saved entries.

### 3.2 Handheld Firmware Task Architecture
FreeRTOS tasks split cleanly across both `360 MHz` RISC-V HP cores + `32 MB` PSRAM:
1. **`ButtonController` (`GPIO20` ISR + FreeRTOS Task)**:
   - Hardware/software `20ms` debounce.
   - Classifies `1x` click, `2x` click (`≤ 400ms` inter-click window), `3x` click, and `Hold` (`> 450ms` continuous low).
2. **`AudioRecorder` (I2S PDM/DMA Ring Buffer in PSRAM)**:
   - Opens PDM capture strictly on `Hold` start; streams `16 kHz / 16-bit mono PCM` into `32 MB` PSRAM (`max 30s` safety cap) and closes immediately on button release.
   - **Privacy & Flash Hygiene**: Raw audio buffers stay in PSRAM only during the utterance and are discarded immediately after STT finishes (never persisted to SD).
3. **`OfflineSTTEngine` (`esp32-pie-asr` Quantized Transducer in PSRAM)**:
   - Loads `26.65 MB` 2/4-bit transducer weights from the `4 GB` HIKVISION microSD into **`32 MB` PSRAM** once at boot (`~1.5–2.9s` load).
   - **100% Phone-Free Open-Vocabulary Inference**: Decodes arbitrary gym & Indian meal phrases directly on the dual RISC-V `360 MHz` cores (~`0.78×` real-time, displaying the transcript on the `1.3"` OLED within `~1.5–2s` after button release without any phone nearby).
   - **Memory Budget (`32 MB` PSRAM + `768 KB` HP L2MEM)**: Model weights & state (~`27 MB` PSRAM) leave ~`5 MB` PSRAM for audio ring + OLED/BLE buffers (`> 100 KB` internal SRAM headroom).
4. **`RestTimerService` + `HapticDriver` (`esp_timer` + `LEDC` PWM)**:
   - High-resolution monotonic clock (`esp_timer_get_time()`) prevents drift.
   - **75s Set Mode (`2x`)**: `150ms` haptic pulse at `60s` elapsed (`15s` left) and `70s` elapsed (`5s` left); at `75s`, repeating completion pulse pattern up to `10s` max (cancelled immediately by `1x` press).
   - **100s Exercise Mode (`3x`)**: `150ms` haptic pulse at `80s` elapsed (`20s` left) and `90s` elapsed (`10s` left); at `100s`, repeating completion pulse up to `10s` max (cancelled by `1x` press).
5. **`DisplayRenderer` (`u8g2` / `esp_lcd` SH1106 `I2C0`)**:
   - Renders clean 128×64 views: Status header (BLE icon, queued log count `Q:N`), large countdown timer (`75s` / `100s`), recording indicator (`● REC`), and wrapped post-release raw STT text.
   - Auto-sleeps display after `15s` of idle (`1x` wakes).
6. **`LocalQueueStore` (Journaled `FAT32` Queue on `4 GB` microSD / Flash NVS)**:
   - Persists every transcript atomically (`fsync` + checksum) immediately upon STT completion.
7. **`BleGattServer` (NimBLE GATT via onboard `ESP32-C6` co-processor)**:
   - Advertises as `"Anjaneya-Fit"` over **BLE 5** whenever powered on; exposes the custom Sync GATT service (`shared/protocol/ble_gatt_spec.json`).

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

### 5.1 Handheld Log Store (`FAT32` Journal + `seq_id`)
```json
{
  "seq_id": 12,
  "uuid": "550e8400-e29b-41d4-a716-446655440000",
  "created_epoch": 1765028100,
  "duration_ms": 3420,
  "raw_text": "incline dumbbell press set 1 10 kg 12 reps",
  "synced": 0
}
```
*(Note: FireBeetle 2 ESP32-P4 receives the current UTC epoch over BLE `TIME_SYNC` whenever Android connects so timestamps stay accurate without NTP/external DS3231 RTC; unsynced records persist atomically with CRC32 checksums on the `4 GB` microSD / `16 MB` Flash until `ACK`.)*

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
- **BLE Access Control**: Enable **BLE Bonding (`NimBLE` Just Works / Numeric Comparison)** (`Bonded` trusted peer check) so random phones at the gym cannot read `LOG_STREAM` or send `ACK`.
- **Crash-Safe Sync**: Two-phase commit (`Android SQLite commit` → `BLE ACK` → `Handheld delete/mark synced`) prevents data loss if BLE drops mid-transfer. Deduplication by `uuid` prevents duplicate logs on retry.

---

## 8. Key Trade-Offs & Rejected Alternatives

| Decision | Chosen Approach | Rejected Alternative & Why |
| :--- | :--- | :--- |
| **Handheld Compute** | **DFRobot FireBeetle 2 ESP32-P4 (`DFR1172`)** | **Raspberry Pi Zero 2 W**: Frequent India stockouts & slower 8–15s Linux boot. **ESP32-S3 (`8 MB` PSRAM)**: Too memory-constrained for fast phone-free open-vocab Indian meal & gym STT. **M5Stamp ESP32P4**: Lacks onboard BLE/Wi-Fi (`C6`) and TF card slot. **Luckfox Pico Plus**: Lacks built-in BLE & 256 MB RAM ceiling. |
| **Display** | **1.3" SH1106 I2C OLED** | **2.13" E-Paper**: Slow refresh for 1s countdowns and ~3–4× pricier under `< ₹4,000` BOM. **0.96" OLED**: Too cramped for multi-line transcripts. |
| **Power Model** | **Intentional Power Switch** | **Always-on battery idle**: Deep sleep on `DFR1172` draws `~31.5 mA` at 5V; physical SPDT cutoff gives multi-day runtime. |
| **Local LLM Runtime** | **`flutter_gemma` (`LiteRT-LM`, `Gemma 4 E2B`)** | **Cloud Gemini/OpenAI API**: Breaks offline privacy & adds API cost. **External Nutrition DB (MFP/crowdsourced)**: Noisy Indian entries; pure LLM + Personal Staples + Dart summation keeps v1 clean. |
| **Clock Handling** | **Android `TIME_SYNC` over BLE** | **Hardware DS3231 RTC module**: Unnecessary extra PCB/coin-cell wiring when Android syncs time automatically over BLE on connect. |

---

## 9. Deployment & Build Topology
1. **Handheld (`firmware/`)**: **ESP-IDF (`esp32p4` rev `v1.0` + `esp_hosted` `ESP32-C6`)** firmware flashed to FireBeetle 2 ESP32-P4 (`16 MB` Flash), paired with `esp32-pie-asr` model weights copied to the **`4 GB` HIKVISION microSDHC (`FAT32`)** and assembled inside a pocket 3D-printed/ABS enclosure *(with the desktop Python `--sim` runner kept for rapid macOS UI/state simulation)*.
2. **Android (`mobile/`)**: Flutter Android APK built locally (`flutter build apk --release`) and sideloaded via USB/ADB to Motorola G54 5G, with `Gemma 4 E2B` `.litertlm` model downloaded once to app storage during initial setup.
