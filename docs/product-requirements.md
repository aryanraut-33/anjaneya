# Anjaneya — Product Requirements Document (PRD)

> **Status**: Approved (Ready for Step 5: Technical Architecture)  
> **Derived From**: [brainstorm.md](file:///Users/aryan/anjaneya/docs/brainstorm.md) and [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md)  
> **Priorities**: `P0` = Essential for MVP, `P1` = Important, `P2` = Nice to have

---

## 1. Product Overview
**Anjaneya** is a personal DIY fitness and nutrition assistant built as a two-part offline-first system:
1. **Anjaneya Handheld Device**: A compact, enclosed, battery-powered hardware device featuring a physical multi-gesture button, microphone, screen, silent haptic vibration motor, BLE radio, and non-volatile flash storage. It handles rest-interval pacing and push-to-talk offline voice capture with low-latency on-screen transcript verification.
2. **Anjaneya Android Companion App**: An offline-capable Android application that syncs queued workout and diet logs over BLE on demand and uses an **on-device local LLM** (paired with a personal staples prompt context and deterministic app-side macro summation) to clean up raw transcripts, structure workouts, categorize meals, and calculate daily macronutrients without cloud APIs or subscriptions.

---

## 2. Problem Statement
During strength training and daily nutrition tracking in India:
- **Gym phone friction**: Using smartphone apps (e.g., Hevy, Strong) between sets with sweaty or chalked hands invites notification/social distraction and breaks focus, while dedicated hardware timers (e.g., Gymboss) lack voice logging, staged pre-alerts, and app sync.
- **Diet & Indian home-cooked meal friction**: Crowdsourced nutrition apps (e.g., MyFitnessPal) contain wildly inconsistent entries for Indian dishes, while India-focused apps (e.g., HealthifyMe) gate AI features behind recurring subscriptions (`₹2,499–₹12,000/yr`) and still suffer from inaccurate crowdsourced/default entries.
- **Cloud voice-pin limitations**: Wearable AI voice pins (e.g., Plaud NotePin S at `₹16,990–₹19,990`) lack a verification screen, require cloud subscriptions beyond monthly caps, and do not provide gym rest pacing.

Anjaneya solves this by combining **zero-distraction tactile gym hardware** with **private, zero-subscription local AI on Android**.

---

## 3. Target Users & Personas
### Primary Persona (v1): **Aryan — The Focused Solo Lifter & Builder**
- **Profile**: Tech-comfortable strength athlete in India building a personal DIY device for daily gym sessions and home-cooked Indian + high-protein meals (*protein shakes, turdal, rice, chapati, eggs*).
- **Environment**: Commercial or home gym (often noisy music, chalk/sweat on hands, phone stays in pocket/bag) and home kitchen.
- **Core Needs**:
  - Hands-free/eyes-free rest timing (`75s` between sets, `100s` between exercises) with silent haptic cues before time runs out.
  - Sub-2-second push-to-talk logging with instant visual confirmation that the device heard the entry.
  - Reliable local storage even without internet or an active phone connection during workouts.
  - On-demand BLE sync to Android with automatic meal sorting and macro estimation powered locally without subscriptions.

---

## 4. Core User Journeys

### Journey 1: Rest Pacing Between Sets & Exercises (Gym)
1. User finishes a set of *Incline Dumbbell Press*.
2. User **double-clicks** the button on Anjaneya → screen shows `75s` countdown (`SET REST`).
3. At `60s` elapsed (`15s` remaining) and `70s` elapsed (`5s` remaining), the haptic motor gives a short silent pulse reminding the user to get into position.
4. At `75s` (`0s` remaining), timer completes (screen + completion haptic pulse) and returns to ready state.
5. After finishing the final set of an exercise, user **triple-clicks** the button → screen shows `100s` countdown (`EXERCISE REST`), with silent haptic alerts at `80s` (`20s` remaining) and `90s` (`10s` remaining), plus completion at `100s`.

### Journey 2: Offline Push-to-Talk Workout Logging (Gym)
1. User **presses and holds** the hardware button and speaks: *"incline dumbbell press, set 1: 10 kg, 12 reps"*.
2. Mic records **strictly while the button is held**.
3. The moment the user **releases** the button, recording stops, the offline STT model runs locally, and the raw transcript appears on the handheld screen within `≤ 1.5s` (target) while saving immediately to non-volatile flash storage with a timestamp.
4. User glances at the screen to verify the text and pockets the device.

### Journey 3: Offline Push-to-Talk Diet Logging (Kitchen / Day)
1. Throughout the day, user **presses and holds** the button and speaks meals naturally:
   - *"breakfast: my protein shake"*
   - *"lunch: 200gm cooked turdal, 150gm rice, 2 chapati"*
   - *"dinner: 2 whole egg omelette 3 boiled egg whites"*
2. On release, Anjaneya transcribes offline, shows the text on screen for confirmation, and persists the entry to flash storage.

### Journey 4: On-Demand BLE Sync & Local LLM Processing (Android App)
1. When back with their phone, user opens the Anjaneya Android app and taps **"Sync Now"**.
2. The app connects to the handheld device via **BLE**, transfers queued flash records, verifies integrity, and sends an acknowledgement so the hardware marks/clears synced entries.
3. The Android app feeds raw transcripts to the **on-device local LLM** (plus the user's Personal Staples context), which automatically classifies each entry as **Workout** or **Diet**:
   - Workout logs are cleaned and structured (`exercise_name`, `set_number`, `weight_kg`, `reps`, `timestamp`) into the Workout History view.
   - Diet logs are cleaned, sorted into meals (`Breakfast`, `Lunch`, `Dinner`, `Snacks`), and estimated per item for `calories`, `protein_g`, `carbs_g`, and `fat_g` using the LLM's nutrition knowledge + Personal Staples definitions, with **deterministic app-code summation** for meal and daily totals.
4. User reviews or tweaks any misparsed item in-app if needed.

---

## 5. Functional Requirements

| ID | Requirement | Priority | Persona / Journey |
| :--- | :--- | :--- | :--- |
| **FR-1** | **Multi-Gesture Button Controller**: Support distinct physical button inputs with hardware/software debounce: `Single Click` (Wake screen / Stop active completion buzzer), `Press & Hold` (Push-to-Talk), `Double Click` (Start 75s Set Rest), `Triple Click` (Start 100s Exercise Rest). | `P0` | J1, J2, J3 |
| **FR-2** | **Gated Push-to-Talk Audio Capture**: Activate microphone capture *only* while button is held down; stop audio capture immediately upon release (with configurable max safety cap, e.g. 30s, to handle stuck button). | `P0` | J2, J3 |
| **FR-3** | **Low-Latency Offline Hardware STT**: Transcribe captured audio completely offline on the handheld device upon button release (post-release batch, no cloud dependency). | `P0` | J2, J3 |
| **FR-4** | **Handheld Display UI**: Render active rest countdown (`MM:SS` / `SSs` + mode label), last completed raw STT transcript (wrapped/scrollable if multi-line), recording active indicator, pending flash queue count, and battery/BLE status. | `P0` | J1, J2, J3 |
| **FR-5** | **Staged Haptic Rest Timer**: Run accurate `75s` (set) and `100s` (exercise) countdown timers (fixed defaults for MVP) with silent vibration motor alerts at `60s` & `70s` (for 75s timer) and `80s` & `90s` (for 100s timer), plus a longer completion buzz at `0s` remaining that stops immediately on `1x` button press or auto-stops after `10s`. | `P0` | J1 |
| **FR-6** | **Non-Volatile Flash Log Queue**: Persist every transcribed entry (unique ID, local monotonic/RTC timestamp, raw transcript text, sync status) to non-volatile flash storage so zero logs are lost on power-off or battery depletion. | `P0` | J2, J3 |
| **FR-7** | **BLE GATT Sync & Ack Protocol**: Expose a BLE service on the handheld device allowing the Android app to pull all unsynced entries reliably and acknowledge receipt before the handheld deletes/archives them. | `P0` | J4 |
| **FR-8** | **Android Single-Tap Sync Trigger**: Provide a single **"Sync Now"** button in the Android app that pulls all queued entries over BLE and lets the local LLM route Workout vs. Diet entries automatically. | `P0` | J4 |
| **FR-9** | **Android Local LLM Transcript Cleanup & Structuring**: Run an on-device LLM on Android (no cloud API required) to fix phonetic/STT errors, classify entries into Workout vs. Diet, extract workout sets (`exercise`, `set`, `weight`, `reps`), and group diet items by meal (`Breakfast`, `Lunch`, `Dinner`, `Snacks`). | `P0` | J4 |
| **FR-10** | **Local LLM Macro Estimation + Deterministic Totals**: Estimate per-item `kcal`, `protein`, `carbs`, and `fat` using the local LLM's built-in nutrition knowledge, returning structured JSON; calculate meal and daily sums deterministically in app code. | `P0` | J4 |
| **FR-11** | **Personal Staples Context**: Allow the user to maintain a short editable list of personal recurring items in the Android app (e.g., *"my protein shake = …"*, *"1 home chapati = …"*) injected into the local LLM prompt for consistent macros. | `P1` | J4 |
| **FR-12** | **In-App Log Review & Manual Edit**: Let the user edit misheard exercise names, weights, reps, meal categories, or macro values in Android after sync. | `P1` | J4 |
| **FR-13** | **Timer Cancel & Pocket Lock**: Support cancelling an active countdown mid-rest and adding a pocket-lock gesture/switch against accidental pocket presses. | `P1` | J1, J2 |
| **FR-14** | **Configurable Rest Durations & Pre-Alerts**: Allow updating the default `75s`/`100s` timers and warning offsets from the Android app over BLE. | `P1` | J1 |
| **FR-15** | **Last-Entry Discard on Hardware**: Quick gesture (or prompt timeout) to delete the just-transcribed entry on the handheld if STT severely misheard it. | `P2` | J2, J3 |
| **FR-16** | **Workout & Macro Analytics / Export**: Weekly progressive overload charts, daily protein/calorie trend views, and local JSON/CSV export on Android. | `P2` | J4 |

---

## 6. Non-Functional Requirements

| Category | Requirement & Measurable Target |
| :--- | :--- |
| **STT Latency (Handheld)** | Post-release transcription and on-screen text display must complete in `≤ 1.5s` for typical `2–6s` utterances (hard ceiling `≤ 2.5s`) so the lifter can verify immediately before moving on. |
| **Button & Timer Responsiveness** | Multi-click gesture recognition window `≤ 450ms` after last click; timer countdown drift `< ±0.5s` over `100s`; haptic alert trigger jitter `< 200ms`. |
| **Offline Availability** | `100%` of core handheld features (timer, haptics, PTT, STT, flash logging) and `100%` of core Android app features (BLE sync, local LLM parsing, macro calculation, local storage) must operate with **zero internet connectivity**. |
| **Data Durability** | Unsynced logs must survive power-off, battery depletion, or unexpected reset via non-volatile flash storage + atomic write/ack semantics (no silent deletion before Android persistence confirms). Capacity for `≥ 500` queued log entries offline. |
| **Battery & Power Model** | **Intentional Power-On/Off**: Device is powered on before a gym session (~60–90 min) or meal capture (spaced every ~2–3 hours) and powered off afterward. Target cold boot `≤ 15s`; active runtime `≥ 5` gym sessions + meal logs (`≥ 8–10` active hours) per USB-C charge. |
| **Hardware Budget** | Total DIY hardware BOM (compute board, display, microphone, haptic motor, battery/charging module, button/switch, wiring/enclosure) must stay strictly **< ₹4,000**. |
| **Local LLM Performance (Android)** | On-device LLM inference must execute within mobile memory limits on modern mid/high-range Android (`≥ 8 GB RAM` recommended), processing a full day's batch (`~15–25` entries) in `≤ 20–30s`. |
| **Privacy & Security** | Zero audio, transcripts, workout data, or diet logs leave the handheld + Android pair. No third-party cloud accounts, analytics SDKs, or external API keys required for core operation. |
| **Ergonomics & Enclosure** | Compact handheld enclosure suitable for pocket or bench placement, single-handed operation, readable screen indoors, and sweat-tolerant physical button. |

---

## 7. MVP Features (`P0`)
- Single tactile button (`1x` = wake screen / stop `0s` buzzer, `Hold` = PTT, `2x` = 75s rest, `3x` = 100s rest).
- Silent haptic motor alerts at `60s`/`70s` (75s mode) and `80s`/`90s` (100s mode), plus a longer `0s` completion buzz (stopped on `1x` press or after `10s`).
- Low-latency offline STT on handheld, displaying converted text on screen strictly after button release.
- Persistent non-volatile flash queue on handheld; intentional power-on/off battery profile under `< ₹4,000` hardware BOM.
- BLE sync service between handheld and Android app triggered by a single **"Sync Now"** button.
- Android local LLM pipeline to clean STT output, auto-classify workouts vs meals, sort diet entries by meal, and compute per-item macros (with deterministic app summation).

## 8. Future Features (`P1` / `P2`)
- **P1**: Personal Staples config injected into LLM prompt; manual edit/correction UI in Android; mid-rest timer cancel & pocket-lock; BLE-configurable rest durations.
- **P2**: On-device "undo/discard last entry" gesture; workout progression charts & macro trends; CSV/JSON backup export; optional lab-analyzed Indian food lookup table (`IFCT 2017`) if small-LLM macro drift warrants grounding.

---

## 9. Success Metrics
Because Anjaneya v1 is a personal DIY product, success is measured directly against routine reliability and friction reduction:

| Metric | Target |
| :--- | :--- |
| **Post-Release STT Latency** | Median `≤ 1.5s` on handheld for `2–6s` workout/meal utterances. |
| **End-to-End Log Capture Success** | `≥ 95%` of spoken gym & meal entries remain interpretable by the Android local LLM after raw STT (validated across a 20-phrase personal test corpus including Indian meals). |
| **Zero Data Loss** | `0` lost entries across 10 simulated power-loss / interrupted-BLE-sync cycles. |
| **Phone-Free Gym Session** | Complete `100%` of a standard `60–90 min` workout (rest pacing + set logging) without unlocking a smartphone. |
| **Sync & Macro Turnaround** | Syncing a full workout + day's meals over BLE and generating structured workouts + meal macro totals completes in `≤ 30s` offline on Android. |
| **Daily Battery Target** | `≥ 1` full workout + full day of meal logging on one charge with `≥ 20%` reserve. |

---

## 10. Constraints & Assumptions

### Constraints
- **Budget cap**: Total DIY hardware BOM strictly **< ₹4,000** inclusive of all components.
- **Fully offline core**: Neither the handheld device nor the Android app may depend on cloud STT or cloud LLM APIs.
- **DIY hardware & Indian availability**: Components should be reasonably sourceable in India (Robu.in, Evelta, Thingbits, Amazon.in) and assemble into a practical handheld enclosure.
- **Android target**: Companion app targets Android (Kotlin / Jetpack Compose or cross-platform Android build with native BLE + local LLM runtime).

### Assumptions
- User speaks concise, semi-structured phrases (`"<exercise>, set <n>: <wt> kg, <reps> reps"` or `"<meal>: <items>"`) in close-mic range (`10–25 cm`) during gym/kitchen pauses.
- User is comfortable powering the handheld unit on for gym sessions and brief meal-logging windows (every ~2–3 hours) and off afterward.
- User's Android phone has sufficient RAM/SoC capability (typically `8 GB+` RAM) to run a quantized local LLM (`0.6B–4B` parameter class).
- Pure local-LLM nutrition knowledge + Personal Staples context provides sufficient macro accuracy for personal fitness tracking without a crowdsourced database.

---

## 11. Confirmed Product Decisions (Resolved Pre-Architecture)
All open questions have been resolved and locked into the PRD:
1. **Button `1x` Click & Pocket Lock**: `1x click` wakes the screen and silences an active `0s` completion buzzer; pocket lock is deferred to `P1`.
2. **Timer Completion Behavior**: `0s` remaining triggers a longer haptic buzz, stopped immediately by `1x click` or automatically after `10s`; `75s`/`100s` durations are fixed in `P0` and configurable in `P1`.
3. **Sync Trigger**: Single **"Sync Now"** button in the Android app; the local LLM automatically classifies entries into Workout vs. Diet.
4. **Hardware Budget & Power Profile**: Total DIY BOM `< ₹4,000`; **Intentional Power-On/Off** profile (powered on for workouts and 2–3 hour meal windows, switched off between sessions).
