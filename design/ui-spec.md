# Anjaneya UI/UX Specification (`v1.0`)

> **Aesthetic Direction**: Minimalist, sturdy, industrial-athletic AMOLED UI built for sweaty hands, harsh overhead gym lighting, and zero visual fluff.  
> **Token Source**: [tokens.json](file:///Users/aryan/anjaneya/design/tokens.json)

---

## 1. Visual Ergonomics & Guardrails
- **AMOLED Obsidian Canvas (`#0A0D12`)**: Zero eye strain, low battery draw on Moto G54 5G, high contrast against gym lighting.
- **Machined Card Surfaces (`#141923` + `1.5px` `#263042` border, `10px` radius)**: Crisp, sturdy physical blocks instead of soft translucent gradients or nested cards.
- **Typography**:
  - `Barlow Condensed` (`600` / `700`) with `tabular-nums` for set weights, reps, calorie/macro KPIs, and countdowns.
  - `Barlow` (`400` / `500` / `600`) for exercise names, meal items, and controls.
  - `JetBrains Mono` for raw STT transcripts, BLE device IDs, and `128×64` OLED telemetry.
- **Touch & Accessibility**:
  - Minimum `48dp` interactive tap targets (`56dp` height on primary `"Sync Now"` CTA).
  - Body contrast `≥ 4.5:1` (`#F8FAFC` and `#94A3B8` on `#141923`); vector icons only (`2px` stroke, zero emojis).
  - Consistent semantic color coding:
    - **Emerald (`#10B981`)**: Macros / Protein / Synced OK
    - **Steel Sky (`#38BDF8`)**: Strength Workouts / Sets
    - **Amber (`#F59E0B`)**: Pending Queue / Needs Review / Pre-Alert

---

## 2. Handheld `1.3" SH1106 OLED` (`128 × 64` Monochrome) States
*(Note: No battery ADC in `v1.0`—status bar displays active session timer `PWR MM:SS` instead of `%`.)*

| State | Top Bar (`y: 0..11`) | Primary Body (`y: 13..51`) | Footer / Action Hint (`y: 52..63`) |
| :--- | :--- | :--- | :--- |
| **`BOOT`** | *(blank)* | Centered bold `"ANJANEYA"` + progress bar | `"Loading STT..."` |
| **`READY`** | `BLE:ADV` \| `Q:N` \| `00:14` | `"READY"` + `"2x: 75s  |  3x: 100s"` | Last snippet or `"Hold: Voice Log"` |
| **`RECORDING`** | `REC` \| `Q:N` \| `00:14` | Large `"● 00:03"` + 10-bar live audio meter | `"Release to transcribe"` |
| **`TRANSCRIPT`** | `SAVED #N` \| `Q:N` | 3–4 wrapped lines of raw STT text (`"incline dumbell press..."`) | `"Hold: New  •  1x: Ready"` *(8s timeout)* |
| **`TIMER_SET_75`** | `SET REST` \| `Q:N` | Huge centered `75` → `01` (`tabular-nums`) + progress bar | `"Alerts: 15s / 5s left"` *(haptic @ 60s, 70s)* |
| **`TIMER_EX_100`** | `EX REST` \| `Q:N` | Huge centered `100` → `01` + progress bar | `"Alerts: 20s / 10s left"` *(haptic @ 80s, 90s)* |
| **`TIMER_ALARM`** | `REST DONE` \| `Q:N` | Inverted high-contrast block: `"GO!"` | `"1x click to silence"` *(10s auto-stop)* |

---

## 3. Android Companion App (`390 × 844` Moto G54 5G) Screens
Persistent **Bottom Navigation Bar** (`68dp`, 4 destinations): `Sync` | `Workouts` | `Meals` | `Staples` (Settings accessible via top-right gear icon on `Sync`).

### Screen 1: Sync & Today Hub (`Sync`)
1. **Top Header**: `"ANJANEYA"` wordmark + `Settings` gear icon button (`48×48dp`).
2. **Device Status & Sync Card**:
   - Handheld badge: `"Anjaneya-Fit"` (`BLE Ready` / `Simulated Mode` pill) + last sync timestamp.
   - Single prominent **`"Sync Now"`** (`56dp` emerald primary button) — shows live progress during BLE pull & `Gemma 4 E2B` batch parsing (`"Parsing 4/6 entries..."`).
3. **Needs Review Alert Banner** *(visible when `llm_status == failed`)*: Amber `1.5px` bordered strip showing `"N entries need review"` → opens inline correction modal (`FR-12`).
4. **Today's Snapshot Grid (2-column)**:
   - Left (`#38BDF8` accent): **Workouts Today** (`Sets Logged`, `Volume kg`, top exercise).
   - Right (`#10B981` accent): **Nutrition Today** (`kcal` + `Protein g` large KPI + `C / F` mini bars).
5. **Recent Synced Activity Feed**: Compact chronological list of raw/parsed items with type pill (`WORKOUT` / `DIET` / `REVIEW`).

### Screen 2: Today's Workouts (`Workouts`)
1. **Session Date Selector**: `"Today"` pill + left/right day stepper (`48×48dp`).
2. **Session KPI Strip**: Total Sets · Total Reps · Total Volume (`kg`).
3. **Exercise Group Cards**:
   - Exercise header (`"Incline Dumbbell Press"`, total sets badge).
   - Sturdy tabular rows: `SET 1` | `10.0 kg` | `12 reps` | edit icon (`48×48dp`).
4. **Tap-to-Edit Bottom Sheet (`FR-12`)**: Clean dark sheet editing `exercise_name`, `set_number`, `weight_kg`, `reps`, plus `"Raw STT transcript"` collapsible reference.

### Screen 3: Today's Meals & Macros (`Meals`)
1. **Deterministic Daily Totals Card**: Large `kcal` readout + 3 sturdy horizontal progress bars for **Protein (`g`)**, **Carbs (`g`)**, and **Fat (`g`)** computed deterministically in Dart/SQL.
2. **Meal Slot Sections** (`Breakfast`, `Lunch`, `Dinner`, `Snacks`):
   - Slot header with deterministic subtotal (`kcal` + `P / C / F`).
   - Item rows: `"Toor Dal (cooked)"`, `"200g"`, right-aligned `kcal` + `P/C/F`, tap row to edit.
3. **Inline Meal Item Edit Sheet (`FR-12`)**: Edit item name, quantity label, meal slot selector (`Breakfast`/`Lunch`/`Dinner`/`Snacks`), and `kcal`/`P`/`C`/`F` fields; saves `is_edited = true` and recomputes totals immediately.

### Screen 4: Personal Staples (`Staples` — `FR-11`)
1. **Header + `"Add Staple"` Button** (`48dp`).
2. **Prompt Context Banner**: Concise 1-line note explaining staples are injected into `Gemma 4 E2B` on every sync.
3. **Staple Cards**:
   - Trigger phrase in bold (`"my protein shake"`, `"home chapati"`, `"whole egg"`, `"egg white"`).
   - Macro & ingredient definition string (e.g., `50g rolled oats + 400ml cow milk + 35g pea protein + 32g DiSano PB = 759 kcal · 55.3g P · 60.2g C · 34.4g F`).
   - Tap to edit/delete in bottom sheet.

### Screen 5: Device & Model Setup (`Settings`)
1. **On-Device AI Card**: `Gemma 4 E2B (.litertlm)` status (`Loaded` / `Not Selected`), file size/path, and `"Select .litertlm Model"` action (`48dp`).
2. **BLE Sync Mode Card**: Switch between `Real BLE (Anjaneya-Fit)` and `Simulator (FakeBleSyncRepository)` for pre-hardware testing.
3. **Diagnostics Card**: Last sync stats, total queued/parsed rows, and `"Re-run 20-Phrase Benchmark"` dev action (`M2`).
