# Anjaneya UI/UX Specification (`v1.1`)

> **Aesthetic Direction**: Minimalist, rugged chalk-white, burnished gold (`#D4AF7A`), and brushed silver (`#A3A3A8`) on true matte obsidian (`#0B0B0C`). Strictly dark-mode only (no day/night toggle, no bright blue or neon hues), informed by strength-first gym trackers (Ladder, MacroFactor, Hevy) and your attached reference mockup.  
> **Token Source**: [tokens.json](file:///Users/aryan/anjaneya/design/tokens.json)

---

## 1. Visual Ergonomics & Imagery Philosophy
- **Matte Obsidian Canvas (`#0B0B0C`) + Machined Iron Cards (`#141416`, `1.5px` `#2A2826` border)**: Eliminates harsh gym glare and frames typography and subtle imagery like knurled steel.
- **Restrained Metallic Accents**:
  - **Rugged Chalk White (`#F5F4F0`)**: Hero headlines, primary numerals, primary white-pill CTAs (`#F5F4F0` fill, `#0B0B0C` ink).
  - **Burnished Gold (`#D4AF7A`)**: Central **Sync Now** navbar emphasis button, goal rings, active progress highlights, and Personal Staples tags.
  - **Brushed Silver (`#A3A3A8` / `#D4D4D8`)**: Inactive icons, metadata, secondary macro bars, and workout tags.
- **Subtle Open-Source Imagery (`design/prototype/assets/img/`)**:
  - Low-key grayscale/warm-tinted Wikimedia Commons photos blended into dark gradient masks inside hero/section banners (never loud stock clutter):
    - App Launcher Icon: `app-icon.jpg` (`wordmark-2` symmetrical spear font on dark obsidian slate; use for Milestone 2 Android `mipmap-*` / adaptive icon)
    - Home Focus Hero: Custom single-arm dumbbell row (`home-hero.jpg`)
    - Splash Backgrounds & Wordmarks: `splash-bg-1.jpg` (Eclipse Halo), `splash-bg-2.jpg` (Summit Gada), `wordmark-1.png` (Slash), `wordmark-2.png` (Spear) — 4 A/B test permutations (`S1–S4`)
    - Workouts Header / Cards: Olympic barbell (`f19387212`) & cast-iron kettlebell (`f590288`)
    - Meals & Staples Cards: Oatmeal breakfast bowl (`f83080862`) & Indian dal in steel katori on black granite (`f40816254`)
- **Typography & Tap Targets**: `Barlow Condensed` (`tabular-nums`) for lifts/macros/timers, `Barlow` for clean body text, `JetBrains Mono` for device telemetry/raw STT; all interactive surfaces `≥ 48dp` (`56dp` central Sync CTA).

---

## 2. Handheld `1.3" SH1106 OLED` (`128 × 64` Monochrome) States
*(Approved as-is — unchanged from `v1.0`: `BOOT`, `READY`, `RECORDING`, `TRANSCRIPT`, `TIMER_SET_75`, `TIMER_EX_100`, `TIMER_ALARM`, showing `PWR MM:SS` elapsed session time.)*

---

## 3. Android Companion App (`390 × 844` Moto G54 5G)

### Screen 0: Launch Splash Screen (`App Icon Tap` — `S2` Selected)
- **Selected Variant**: **`S2`** (`BG1` Eclipse Halo `splash-bg-1.jpg` + `Font 2` Symmetrical Spear `wordmark-2.png` in lower mist) + dark vignette + thin bottom `#D4AF7A` golden loader bar (zero center emblem, zero extra tagline text).
- Archived A/B permutations (`S1`–`S4`) remain in Figma node `12:7`:
  - **`S1`**: `BG1` (Eclipse Halo) + `Font 1` (Slash wordmark in lower mist)
  - **`S2` (Selected)**: `BG1` (Eclipse Halo) + `Font 2` (Spear wordmark in lower mist)
  - **`S3`**: `BG2` (Summit Gada) + `Font 1` (Slash wordmark in upper storm sky)
  - **`S4`**: `BG2` (Summit Gada) + `Font 2` (Spear wordmark in upper storm sky)

### Screen 1: Home (`Home` — renamed from `Sync`)
- **Top Header**: Clickable date eyebrow (`SUNDAY, DEC 6 ▾` — opens **History Calendar** bottom sheet; shows `TODAY` reset pill when viewing a past date) + `"ANJANEYA"` + subtle **`MODEL • BLE`** pill button on top-right (**zero day/night sun toggle**).
- **Dynamic Progress Context Rule**:
  - **When logs exist today (`selectedDate == today`)**: Displays **`TODAY'S PROGRESS`** (sets, volume, kcal, protein/carbs/fat).
  - **When 0 logs exist today (`selectedDate == today`)**: Automatically displays **`YESTERDAY'S PROGRESS`** (with subtle `"PREVIOUS DAY • NO LOGS TODAY"` pill) so the dashboard never greets you with cold `0`s before your first set or breakfast.
  - **When viewing any past date (`selectedDate < today`, e.g. `1W Ago • Nov 29`)**: Displays that stored date's workouts & nutrition totals from `drift` SQLite, with a `TODAY` pill to snap back.
- **Hero Focus Card** (with custom single-arm dumbbell row photo `home-hero.jpg` masked on right side): Shows current focus (`"TODAY'S PROGRESS"`, `"YESTERDAY'S PROGRESS"`, or `"1 WEEK AGO • NOV 29"`), queued handheld logs (`Q: N`), and a stark chalk-white pill **`VIEW WORKOUTS`** / **`LOG CHECK`** CTA.
- **Interactive Weekly Consistency Strip**: Minimalist `M T W T F S S` monochrome circles (`#F5F4F0` checkmark filled on active days, `#D4AF7A` ring on today/selected day; tapping any day circle jumps straight to that day's logs, plus **`CALENDAR ▾`** opens multi-week history).
- **2×2 Rugged Bento Metrics**: `VOLUME`, `SETS`, `CALORIES`, `PROTEIN %` (gold progress ring).
- **Needs Review Strip** *(only if `llm_status == failed`)*: Copper-amber inline action card (`FR-12`).

### Screen 2: Workouts (`Workouts`)
- Header **`WORKOUTS`** + interactive **`‹  TODAY • DEC 6 ▾  ›`** date stepper (`Nav/DateStepper`) + quick-jump **History Date Rail** (`TODAY`, `YEST`, `DEC 4`, `DEC 3`, `1W AGO • NOV 29`, `ALL DATES ▾`) querying `workout_sets` by `session_date`.
- Compact dark barbell hero banner (`photo-f19387212-960.jpg` darkened under `#0B0B0C` gradient) + KPI strip (`SETS`, `REPS`, `VOLUME kg`).
- Exercise cards (`Incline Dumbbell Press`, `Barbell Back Squat`) with tabular set rows (`SET 1 | 10.0 kg | 12 reps`) + tap-to-edit sheet (`FR-12`) for both today and historical days.

### Screen 3: Meals & Macros (`Meals`)
- Header **`MEALS & MACROS`** + interactive **`‹  TODAY • DEC 6 ▾  ›`** date stepper (`Nav/DateStepper`) + quick-jump **History Date Rail** (`TODAY`, `YEST`, `DEC 4`, `DEC 3`, `1W AGO • NOV 29`, `ALL DATES ▾`) querying `diet_entries` by `meal_date`.
- Deterministic daily totals card (`DAILY TOTALS • DETERMINISTIC`, `kcal`, `Protein`, `Carbs`, `Fat`, plus `#D4AF7A` protein target progress bar).
- Meal slot cards (`Breakfast`, `Lunch`, `Dinner`, `Snacks`) accented with subtle oatmeal (`f83080862`) / black-granite dal (`f40816254`) thumbnails + tap-to-edit (`FR-12`) across both today and past dates (Figma frame `07 · Meals History (1W Ago • Nov 29)`).

### Screen 6: Date History Calendar (`Bottom Sheet Modal` — `drift` Persistence)
- Accessible from Home's date eyebrow / `CALENDAR ▾` or the `‹ DATE ▾ ›` stepper pill on `Workouts` and `Meals`.
- Includes quick jump chips (`TODAY`, `YESTERDAY`, `1W AGO`), scrollable calendar grid with burnished gold `#D4AF7A` dots under logged dates, selected-date macro/volume preview card, and chalk CTA (`OPEN <DATE> LOGS`).

### Screen 4: Personal Staples (`Staples` — `FR-11`)
- Minimalist staple cards (`"my protein shake"` `759 kcal · 55.3g P`, `"home chapati"`, `"whole egg"`, `"egg white"`) + `+ ADD` white/gold pill.

### Screen 5: Device & Model Setup (`Setup`)
- Accessed via top-right **`MODEL • BLE`** pill on Home: `Gemma 4 E2B (.litertlm)` status/picker, `Real BLE` vs `Simulator` toggle, and 20-phrase benchmark trigger.

---

## 4. Footer Navbar (`Option A — Selected & Locked`)
**Selected Variant**: **Option A — Floating Capsule + Raised Gold Puck** (`Home | Workouts | [SYNC] | Meals | Staples`)
- Detached matte dark pill (`12px` bottom/side margin, `1.5px` `#2A2826` border, `999px` radius) housing `Home`, `Workouts`, a centered `54dp` circular `#D4AF7A` **Sync** puck, `Meals`, and `Staples`. *(Options B–D remain archived in Figma node `8:440` for reference.)*
