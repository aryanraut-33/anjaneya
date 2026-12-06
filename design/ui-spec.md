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
    - Home Focus Hero: Dumbbell overhead press (`f104918371`)
    - Workouts Header / Cards: Olympic barbell (`f19387212`) & cast-iron kettlebell (`f590288`)
    - Meals & Staples Cards: Oatmeal breakfast bowl (`f83080862`) & Indian dal in steel katori on black granite (`f40816254`)
- **Typography & Tap Targets**: `Barlow Condensed` (`tabular-nums`) for lifts/macros/timers, `Barlow` for clean body text, `JetBrains Mono` for device telemetry/raw STT; all interactive surfaces `≥ 48dp` (`56dp` central Sync CTA).

---

## 2. Handheld `1.3" SH1106 OLED` (`128 × 64` Monochrome) States
*(Approved as-is — unchanged from `v1.0`: `BOOT`, `READY`, `RECORDING`, `TRANSCRIPT`, `TIMER_SET_75`, `TIMER_EX_100`, `TIMER_ALARM`, showing `PWR MM:SS` elapsed session time.)*

---

## 3. Android Companion App (`390 × 844` Moto G54 5G)

### Screen 0: Launch Splash Screen (`App Icon Tap`)
- Centered forged iron geometric **Anjaneya crest** (monogram `A` + barbell plate bevel in `#F5F4F0` & `#D4AF7A`).
- Wordmark: **`ANJANEYA`** (`Barlow Condensed Bold`, tracked) + subtitle `"OFFLINE IRON & FUEL"`.
- Thin bottom progress indicator (`#D4AF7A` fill on `#2A2826` track) while `drift` SQLite + `Gemma 4 E2B` warm check runs, transitioning into **Home**.

### Screen 1: Home (`Home` — renamed from `Sync`)
- **Top Header**: Date label (`SUNDAY, DEC 6`) + `"ANJANEYA"` + subtle **`MODEL • BLE`** pill button on top-right (opens Device & Model Setup; **zero day/night sun toggle**).
- **Dynamic Progress Context Rule**:
  - **When logs exist today**: Displays **`TODAY'S PROGRESS`** (sets, volume, kcal, protein/carbs/fat).
  - **When 0 logs exist today**: Automatically displays **`YESTERDAY'S PROGRESS`** (with subtle `"PREVIOUS DAY • NO LOGS TODAY"` pill) so the dashboard never greets you with cold `0`s before your first set or breakfast.
- **Hero Focus Card** (with monochrome dumbbell press photo masked on right side): Shows current focus (`"TODAY'S PROGRESS"` or `"YESTERDAY'S PROGRESS"`), queued handheld logs (`Q: N`), and a stark chalk-white pill **`VIEW WORKOUTS`** / **`LOG CHECK`** CTA.
- **Weekly Consistency Strip**: Minimalist `M T W T F S S` monochrome circles (`#F5F4F0` checkmark filled on active days, `#D4AF7A` ring on today).
- **2×2 Rugged Bento Metrics**: `VOLUME`, `SETS`, `CALORIES`, `PROTEIN %` (gold progress ring).
- **Needs Review Strip** *(only if `llm_status == failed`)*: Copper-amber inline action card (`FR-12`).

### Screen 2: Workouts (`Workouts`)
- Compact dark barbell hero banner (`photo-f19387212-960.jpg` darkened under `#0B0B0C` gradient) + KPI strip (`SETS`, `REPS`, `VOLUME kg`).
- Exercise cards (`Incline Dumbbell Press`, `Barbell Back Squat`) with tabular set rows (`SET 1 | 10.0 kg | 12 reps`) + tap-to-edit sheet (`FR-12`).

### Screen 3: Meals & Macros (`Meals`)
- Deterministic daily totals card (`kcal`, `Protein`, `Carbs`, `Fat`) with gold/silver progress bars.
- Meal slot cards (`Breakfast`, `Lunch`, `Dinner`, `Snacks`) accented with subtle oatmeal (`f83080862`) / black-granite dal (`f40816254`) thumbnails + tap-to-edit (`FR-12`).

### Screen 4: Personal Staples (`Staples` — `FR-11`)
- Minimalist staple cards (`"my protein shake"` `759 kcal · 55.3g P`, `"home chapati"`, `"whole egg"`, `"egg white"`) + `+ ADD` white/gold pill.

### Screen 5: Device & Model Setup (`Setup`)
- Accessed via top-right **`MODEL • BLE`** pill on Home: `Gemma 4 E2B (.litertlm)` status/picker, `Real BLE` vs `Simulator` toggle, and 20-phrase benchmark trigger.

---

## 4. Footer Navbar Variants (`Home | Workouts | [SYNC NOW] | Meals | Staples`)
Four subtle, non-cluttered variants designed for side-by-side user selection:
1. **Option A — Floating Capsule + Raised Gold Puck** *(Reference-inspired)*: Detached dark pill (`12px` bottom/side margin, `1px` `#2A2826` border) housing `Home`, `Workouts`, a centered elevated `54dp` circular `#D4AF7A` **Sync** puck, `Meals`, and `Staples`.
2. **Option B — Machined Notch Dock + Gold Medallion**: Full-width matte `#141416` bar with a subtle top semicircular cradle framing a `58dp` circular `#D4AF7A` **Sync** medallion + thin gold active tab bar.
3. **Option C — Split Twin-Wing Bar + Center Sync Hub**: Left wing `[Home · Workouts]` and right wing `[Meals · Staples]` as separate compact dark capsules flanking a floating circular `#F5F4F0` / `#D4AF7A` **Sync** hub.
4. **Option D — Stepped Iron Bevel + Wide Gold SYNC Pill**: Clean full-width bottom dock with a slightly raised central horizontal pill labeled **`SYNC NOW`** (`#D4AF7A` fill, `#0B0B0C` bold text) for maximum chalky-thumb hit reliability.
