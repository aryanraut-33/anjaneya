# Anjaneya — Product Discovery & Concept Framing

> **Status**: Approved  
> **Scope**: Personal DIY hardware fitness & nutrition edge assistant + Android companion app

---

## 1. Problem Statement
During strength training and daily meal tracking, lifters who want to log sets, reps, weights, rest intervals, and home-cooked meals face constant **phone friction**:
- Pulling out a smartphone between sets invites notification distractions, breaks workout momentum, and requires slow typing with sweaty hands.
- Existing workout and calorie-tracking apps assume active internet connectivity or cloud subscriptions, struggle with regional/home-cooked foods (e.g., *turdal, chapati, homemade eggs*), and don't offer tactile, eyes-free rest pacing.
- Smartwatches still require tiny touchscreen taps and struggle with fast, push-to-talk offline voice capture tailored to custom workout/meal shorthand.

## 2. Target Audience
- **Primary user (v1)**: The builder (personal DIY prototype) — a strength-training individual eating structured daily meals (including Indian home-cooked dishes) who wants distraction-free gym sessions, strict rest pacing, and private, offline-capable tracking on **Android**.
- **Secondary future segment (post-DIY validation)**: Privacy-conscious lifters, home-gym athletes, and makers interested in open/tactile distraction-free fitness hardware.

## 3. Core Product Concept
**Anjaneya** is a **pocket/handheld offline edge hardware device** paired via **Bluetooth Low Energy (BLE)** with an **Android companion app**:
- **On the handheld hardware**:
  - **Single-button tactile control**:
    - *Press & hold*: Push-to-talk microphone capture; releases immediately stop recording, run lightweight offline Speech-to-Text (STT), display the transcript on-screen for instant verification, and persist the entry to **non-volatile flash storage**.
    - *Double click*: Start **between-sets rest timer** (75s total, silent haptic motor alerts at 60s and 70s, plus completion cue at 75s).
    - *Triple click*: Start **between-exercises rest timer** (100s total, silent haptic motor alerts at 80s and 90s, plus completion cue at 100s).
  - **Screen**: Displays active countdown timer, last transcribed entry, and basic device status (battery, storage/sync queue, BLE state).
- **On the Android companion app**:
  - On-demand **BLE sync** ("Sync Workout" / "Sync Diet") pulls queued logs from the hardware's flash storage.
  - An **on-device local LLM** cleans raw STT errors (e.g., *"dumbell"*, *"turdal"*), structures workout logs (`exercise, set, weight, reps`), sorts diet logs by meal (`breakfast`, `lunch`, `dinner`), and estimates **macronutrients & calories** completely offline/locally.

## 4. Candidate Features
1. **Tactile Multi-Gesture Button Engine** (hold = PTT, 2x = 75s set timer, 3x = 100s exercise timer; optional single-click = wake/cancel/pause).
2. **Haptic Rest Pacer** with multi-stage pre-end alerts (e.g., 15s/5s or 20s/10s warnings before timer expiry).
3. **Low-Latency Offline Push-to-Talk STT** with immediate post-release transcript display on the handheld screen.
4. **Power-Safe Local Flash Queue** storing timestamped raw transcripts and metadata until acknowledged by BLE sync.
5. **BLE Sync Protocol & Android Companion App** with manual sync triggers and queue acknowledgement/clearing.
6. **Android Local LLM Post-Processor** for transcript normalization, workout structuring, meal categorization, and macro estimation.

## 5. Differentiation Angle
- **Zero-phone-in-gym workflow**: Replace phone unlocking and typing with a single tactile button and silent haptic cues.
- **Split edge-to-phone AI architecture**: Fast, low-compute raw STT on the handheld for immediate feedback, paired with heavier local LLM reasoning on Android for accurate cleanup and macro math—without cloud APIs or recurring subscriptions.
- **Regional & personal meal awareness**: Designed from day one around natural spoken Indian/home-cooked meals rather than packaged-barcode databases.

## 6. Key Assumptions & Risks (To Test in Validation)
1. **Hardware compute vs. STT latency & battery**: Running low-latency offline STT capable of handling exercise + Indian food names on a compact handheld requires careful SoC/MCU selection (e.g., MCU DSP/limited vocabulary vs. embedded Linux SBC like Pi Zero 2 W / Luckfox / ESP32-S3 trade-offs) and impacts battery life, boot time, and BOM cost.
2. **Raw STT intelligibility**: If on-hardware STT is too constrained, phonetic garbling of Indian food names or exercise terms might confuse even the Android local LLM.
3. **Android local LLM footprint**: Running a local LLM on Android (via MLC LLM / llama.cpp / MediaPipe / Gemma) must fit within mobile RAM/thermals and produce consistent macro estimates without hallucinating portion math.
4. **Ergonomics & durability**: Carrying/holding a DIY enclosure during heavy lifts (sweat, drops, pocket accidental presses) needs thoughtful button debounce/lock and enclosure sizing.
5. **Existing DIY/commercial alternatives**: Need to validate what already exists (smartwatch voice loggers, standalone AI pins/recorders, offline Android STT + LLM apps) to ensure Anjaneya doesn't reinvent something unnecessarily complex.
