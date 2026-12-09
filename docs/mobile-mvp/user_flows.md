# Anjaneya Mobile-Only Offline MVP (`v1.0-mobile`) — User Flows & State Transitions

> **Status**: Draft for Review (Mobile-Only Offline Track)  
> **Track**: **Mobile-Only Offline MVP** *(separate from the original handheld + BLE flows in [docs/user-flows.md](file:///Users/aryan/anjaneya/docs/user-flows.md))*  
> **Locked UI Reference**: [Figma — `anjaneya_final` (node `1-968`)](https://www.figma.com/design/pI4Oby8jDdCZ5EqG5u5WcG/anjaneya_final?node-id=1-968&t=EA4kr1oU9xLmQeWi-1)  
> **Companion Docs**: [implementation_plan.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/implementation_plan.md) · [testing-strategy.md](file:///Users/aryan/anjaneya/docs/mobile-mvp/testing-strategy.md)

---

## 1. App Startup & Offline Readiness Flow

1. **Cold Launch (`Splash`)**:
   - Opens `drift` SQLite database (`< 200ms`).
   - Checks local paths for both offline models:
     - **Offline STT Model** (`sherpa_onnx` ONNX bundle — Moonshine Base or Whisper Small `int8`).
     - **Offline LLM Model** (`gemma-4-E2B-it.litertlm`).
   - Restores any active rest timer from persisted `endsAt` timestamp (if app was swiped away during a countdown) and resumes any `pending` rows in `raw_voice_logs`.
2. **Ready State (`Home` or Direct to `Capture`)**:
   - If both models are present: lands on **Home** with the centre dock button ready to jump straight into **Capture & Rest Timer** in 1 tap.
   - If either model is missing: displays a non-blocking setup banner linking to **Settings → Offline Models** (user can still use Rest Timers and view/edit existing logs).

---

## 2. Capture & Rest Timer Screen — Controls & State Machine

The **Capture & Rest Timer Screen** replaces the physical handheld device with a single-hand, gym-floor-ready interface:
- **Centre Button**: Large **Tap & Hold to Dictate** push-to-talk (PTT) puck.
- **Quick Rest Buttons**: **`Set Rest (75s)`** and **`Exercise Relax (100s)`** positioned symmetrically for effortless thumb reach.
- **Top Status Strip**: Live queue pill (`All Synced` / `Parsing 1…` / `N Pending` / `N Needs Review`) + instant transcript confirmation banner.

### 2.1 Push-to-Talk (PTT) Mic State Machine

The mic is strictly gated — **zero background listening and zero audio files written to disk**:

| User Action | Current State | Transition / Action | Visual & Haptic Feedback |
| :--- | :--- | :--- | :--- |
| **Tap & Hold Centre Button** (`> 150ms`) | `MIC_IDLE` *(allowed even while a rest timer is running)* | Transitions to `RECORDING`. Captures `16 kHz` mono PCM16 into RAM buffer only (`30s` safety cap). | Short crisp haptic tick; centre puck expands with live waveform/ring & `"● REC 00:03"`. |
| **Release** (`< 350ms` hold) | `RECORDING` | Ignored as accidental tap → discards buffer → returns to `MIC_IDLE`. | Subtle tooltip: `"Hold while speaking"`. |
| **Release** (`≥ 350ms` hold) or **`30s` Cap Reached** | `RECORDING` | Immediately closes mic → transitions to `TRANSCRIBING` → runs on-device `sherpa_onnx` STT in worker isolate (`≤ 2.0s`) → wipes raw PCM from RAM → inserts transcript into `raw_voice_logs` (`status = pending`) → enqueues for `Gemma 4 E2B` → returns to `MIC_IDLE`. | Subtle confirmation haptic; bottom/top card shows raw transcript (`"incline dumbbell press set 1 10 kg 12 reps"`) + `"Saved · Parsing…"` (auto-fades after `8s` or on next action). |
| **Empty / Silence Transcript** | `TRANSCRIBING` | No DB row created → returns to `MIC_IDLE`. | Brief notice: `"No speech detected — hold & try again"`. |

### 2.2 Rest Timer & Staged Alarm State Machine

Preserves the exact countdown durations and staged alert intervals from the original Anjaneya design:

| User Action / Event | Current State | Transition / Action | Visual, Haptic & Audio Feedback |
| :--- | :--- | :--- | :--- |
| **Tap `Set Rest · 75s`** | `TIMER_IDLE` *(or replaces active timer after confirmation/instant switch)* | Transitions to `RUNNING_SET_75`. Persists `endsAt = now + 75s` and starts Android foreground timer service. | Large `01:15` countdown ring + `"SET REST"` label + cue markers at `00:15` and `00:05`. |
| **Tap `Exercise Relax · 100s`** | `TIMER_IDLE` *(or replaces active timer)* | Transitions to `RUNNING_EX_100`. Persists `endsAt = now + 100s` and starts Android foreground timer service. | Large `01:40` countdown ring + `"EXERCISE RELAX"` label + cue markers at `00:20` and `00:10`. |
| **Cue 1 Reached** (`60s` elapsed / `15s` left in Set; `80s` elapsed / `20s` left in Exercise) | `RUNNING_SET_75` / `RUNNING_EX_100` | Fires **Warning Cue 1** (works with screen on or locked). | Single short crisp haptic pulse (+ optional soft tick chime); ring shifts to warm gold accent. |
| **Cue 2 Reached** (`70s` elapsed / `5s` left in Set; `90s` elapsed / `10s` left in Exercise) | `RUNNING_SET_75` / `RUNNING_EX_100` | Fires **Warning Cue 2** (works with screen on or locked). | Double short haptic pulse (+ optional soft double-tick); ring pulses gently. |
| **Timer Hits `00:00`** | `RUNNING_SET_75` / `RUNNING_EX_100` | Transitions to `ALARM_RINGING`. | Patterned continuous vibration + completion alarm chime for up to **`10s` max**; full-width `"GO! · TAP TO STOP"` button appears. |
| **Tap `Stop Alarm`** *(or `10s` auto-stop expires)* | `ALARM_RINGING` | Immediately stops vibration & chime → stops foreground service → returns to `TIMER_IDLE`. | Instant silence; screen returns to ready state. |
| **Tap `Cancel / Reset`** | `RUNNING_SET_75` / `RUNNING_EX_100` | Cancels countdown & clears foreground notification → returns to `TIMER_IDLE`. | Subtle haptic tick; countdown clears. |

> **Concurrent Dictation + Timer Rule**: Pressing and holding the centre PTT button while `RUNNING_SET_75` or `RUNNING_EX_100` is active **never pauses or cancels the timer**. The timer continues ticking in the top/header strip while recording, and any audio cue during recording falls back to haptic-only so it does not bleed into the microphone!

---

## 3. End-to-End Gym Workout Flow (100% Offline)

1. **Arrive at Gym**: Open **Anjaneya** → tap centre dock button to open **Capture & Rest Timer** (works in Airplane Mode).
2. **Finish Set 1**:
   - Tap & hold centre mic → say *"Incline dumbbell press, set 1: 10 kg, 12 reps"* → release.
   - Within `~1s`, raw transcript appears (`"Saved • Parsing…"`).
3. **Start Set Rest**:
   - Tap **`Set Rest · 75s`** → lock phone or set it on the bench.
   - At **`60s` (`15s` left)**: feel single haptic pulse (prep to grip).
   - At **`70s` (`5s` left)**: feel double haptic pulse (get into position).
   - At **`75s` (`0s` left)**: feel/hear completion alarm → tap once to silence (or let it auto-stop at `10s`) → start Set 2.
4. **Switch Exercise**:
   - After final set, dictate the set → tap **`Exercise Relax · 100s`**.
   - Receive cues at **`80s` (`20s` left)** and **`90s` (`10s` left)**, completion alarm at **`100s`**.
5. **Background AI Parsing**:
   - In **Auto-Process** mode, `Gemma 4 E2B` parses each queued transcript in the background between sets.
   - In **Manual Batch** mode (optional battery-saver toggle), transcripts stay queued in SQLite during the workout and process in one run when the user taps `"Process Queue (N)"` after the session.
6. **Review Workout**:
   - Open **Workouts** tab → verify grouped exercises & sets → tap any set to edit weight/reps/exercise name (`FR-12`) if needed.

---

## 4. End-to-End Diet & Indian Meal Logging Flow (100% Offline)

1. **Kitchen / Mealtime**:
   - Open **Capture & Rest Timer** → tap & hold centre mic → say *"Lunch: 200 gram cooked toor dal, 150 gram rice, 2 chapati"* (or *"Breakfast: my protein shake"*) → release.
   - Raw transcript confirms on-screen within `~1s` and is saved to `raw_voice_logs`.
2. **On-Device Gemma 4 E2B Structuring**:
   - `ExtractionQueueService` injects the user's **Personal Staples** (`FR-11`) into the `Gemma 4 E2B` prompt.
   - Gemma cleans any STT phonetic noise, resolves `"my protein shake"` from Personal Staples, splits multi-item meals into separate items, assigns `meal_slot` (`breakfast` | `lunch` | `dinner` | `snacks`), and estimates per-item `kcal`, `protein_g`, `carbs_g`, `fat_g`.
   - Dart/SQL deterministically sums meal and daily totals (never trusting LLM-computed totals).
3. **Review, Edit & Needs Review Recovery (`FR-12`)**:
   - Open **Meals & Macros** tab → inspect daily ring & per-slot cards.
   - Tap any item to edit quantity, meal slot, or macros (totals recompute immediately; `is_edited = true`).
   - If a transcript fails strict JSON validation twice (including repair retry), it appears as a **`Needs Review`** card showing the exact raw transcript so the user can either **Re-run AI** or **Enter Manually** — **zero logs are ever dropped**.

---

## 5. Personal Staples Management Flow (`FR-11`)

1. Open **Staples** tab → tap **`+ Add Staple`**.
2. Enter trigger phrase (e.g., `"my protein shake"` or `"1 home chapati"`), canonical name, default quantity, and exact `kcal` / `P` / `C` / `F`.
3. Save to `drift` SQLite → immediately included in the system context of all subsequent `Gemma 4 E2B` extractions.
