# Anjaneya — User Flows & State Transitions

> **Status**: Approved  
> **Derived From**: [product-requirements.md](file:///Users/aryan/anjaneya/docs/product-requirements.md) and ExcaliFlow diagrams (`anjaneya-system-arch`, `anjaneya-user-flow`)

---

## 0. Visual User Flow (ExcaliFlow)

- **User Flow & State Transitions**: http://127.0.0.1:50427/?diagram=anjaneya-user-flow  
- **System Architecture**: http://127.0.0.1:50427/?diagram=anjaneya-system-arch

---

## 1. Handheld Device Lifecycle & State Machine

### 1.1 Power-On & Ready Flow (Intentional Power-On/Off)
1. **Power Switch ON** → **FireBeetle 2 ESP32-P4 (`DFR1172`)** boots ESP-IDF FreeRTOS firmware in `~2–3s` (`ESP32-C6` BLE co-processor comes up in parallel).
2. **Boot Screen** → SH1106 1.3" OLED shows `"ANJANEYA / Loading STT..."` while `esp32-pie-asr` neural weights (`~27 MB`) load from the **4 GB HIKVISION microSDHC (`FAT32`)** into `32 MB` PSRAM (`≤ 5s` total cold boot).
3. **Ready State** → OLED displays:
   - Top bar: `[BLE Ready/Conn] [Queued: N] [Batt %]` (or charging/voltage icon if monitored)
   - Center: `"READY"` + `"2x:75s | 3x:100s"`
   - Bottom: Last logged snippet (if any) or `"Hold to Talk"`
4. **Power Switch OFF** *(after workout or meal capture)* → Because logs are committed atomically to the journaled `FAT32` queue (`fsync` + CRC32) on the `4 GB` microSD before display confirmation, flipping power off between sessions loses zero queued entries (detailed in [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md)).

---

## 2. Single-Button Gesture & State Transitions

The button controller uses a `400ms` multi-click disambiguation window and `20ms` hardware/software debounce:

| Input Gesture | Current State | Transition / Action | Visual & Haptic Feedback |
| :--- | :--- | :--- | :--- |
| **Press & Hold** (`> 450ms`) | `READY` or `TIMER_ACTIVE` *(optional: allowed anytime except while buzzer is ringing)* | Transitions to `RECORDING`. Mic captures 16 kHz mono PCM strictly while held (30s safety timeout). | OLED shows `"● REC 00:03"` (live elapsed seconds). |
| **Release** (after `Hold`) | `RECORDING` | Immediately stops audio capture → runs on-device `esp32-pie-asr` STT (`≤ 2s` phone-free) → appends entry to journaled microSD queue → transitions to `SHOWING_TRANSCRIPT` (or back to `TIMER_ACTIVE` overlay if timer was running). | OLED shows raw STT text wrapped across 4–5 lines (`"Saved #N"`) for `8s` before auto-dim/screen sleep or returning to Ready/Timer view. |
| **Double Click** (`2x`) | `READY` | Starts **75s Set Rest Timer** (`TIMER_SET_75`). | OLED displays large `75`s countdown + `"SET REST"`. Short haptic pulse at `60s` elapsed (`15s` left) and `70s` elapsed (`5s` left). |
| **Triple Click** (`3x`) | `READY` | Starts **100s Exercise Rest Timer** (`TIMER_EX_100`). | OLED displays large `100`s countdown + `"EX REST"`. Short haptic pulse at `80s` elapsed (`20s` left) and `90s` elapsed (`10s` left). |
| **Timer Hits `0s`** | `TIMER_SET_75` / `TIMER_EX_100` | Transitions to `TIMER_ALARM`. | Haptic motor pulses continuously/patterned for up to `10s` max; OLED flashes `"GO! (1x stop)"`. |
| **Single Click** (`1x`) | `TIMER_ALARM` | Immediately stops haptic buzzer → returns to `READY`. | Haptic stops instantly; OLED shows `"READY"`. |
| **Single Click** (`1x`) | `SCREEN_OFF` (idle timeout) or `READY` | Wakes OLED screen for `15s` (shows Ready status + queued count + last transcript). | OLED illuminates cleanly. |

> **Screen Auto-Dim / Sleep**: During an active timer, OLED can stay dim or refresh once per second; when idle in `READY` for `15s` without input, OLED turns off pixels (`SH1106` sleep) to conserve LiPo battery until `1x` wake or next gesture.

---

## 3. Gym Workout Flow (End-to-End)
1. **Start**: Flip Anjaneya power switch ON before walking into gym floor (`~3s` ready).
2. **Finish Set 1**: Hold button → say *"Incline dumbbell press, set 1: 10 kg, 12 reps"* → release → glance at OLED (`"incline dumbbell press set 1 10 kg 12 reps"`) → verified & saved (`Queued: 1`).
3. **Rest Between Sets**: Double-click → pocket device → feel silent pulse at `60s` and `70s` → grab dumbbells → feel longer pulse at `75s` (tap `1x` to silence, or let it auto-stop after `10s`).
4. **Switch Exercise**: After final set, triple-click → `100s` countdown → feel silent pulses at `80s` and `90s`, completion at `100s`.
5. **End Session**: Flip power switch OFF.

---

## 4. Diet Logging & Android BLE Sync Flow
1. **Kitchen / Meals (Breakfast, Lunch, Dinner)**: Flip power ON → Hold button → speak *"Lunch: 200gm cooked turdal, 150gm rice, 2 chapati"* → release → verify transcript on OLED → flip power OFF.
2. **On-Demand BLE Sync (Flutter App on Moto G54 5G)**:
   1. Turn Anjaneya power ON (BLE advertising starts automatically on boot).
   2. Open **Anjaneya** Android app → tap **"Sync Now"**.
   3. App connects via `flutter_blue_plus`, reads all `UNSYNCED` entries from handheld GATT service, saves raw entries to Android local SQLite (`drift`), and sends `ACK <last_seq_id>` back to handheld → handheld marks/purges synced records and updates OLED `"Synced! Q: 0"`.
3. **Local LLM Processing (`flutter_gemma` + `Gemma 4 E2B`)**:
   - App feeds new raw transcripts + **Personal Staples** context to `Gemma 4 E2B` offline.
   - LLM cleans STT typos (`"turdal"` → `"Toor Dal (cooked)"`, `"dumbell"` → `"Dumbbell"`) and outputs strict JSON classifying each entry as `workout` or `diet` with per-item macro estimates.
   - Flutter app stores structured records in `drift` SQLite and computes exact meal/daily sums (`kcal`, `protein_g`, `carbs_g`, `fat_g`) in Dart code.
4. **Review & Edit**: User views **Today's Workouts** and **Today's Meals** (sorted into Breakfast / Lunch / Dinner / Snacks) and can tap any item to tweak weight, reps, meal slot, or macro numbers.
