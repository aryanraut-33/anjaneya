# Anjaneya UI/UX Specification (`v1.2`)

> **Aesthetic Direction**: Liquid obsidian glassmorphism — deep atmospheric charcoal/obsidian canvas with subtle ambient burnished-gold & cool-silver light fields, translucent frosted-glass cards (`backdrop-filter: blur(18px)`), specular hairline top rims, fluid `18–24px` radii, and expressive custom SVG data visualizations.  
> **Token Source**: [tokens.json](file:///Users/aryan/anjaneya/design/tokens.json)

---

## 1. Visual Ergonomics & Glassmorphism Guardrails
- **Atmospheric Canvas (`#070708` + subtle radial ambient orbs)**: Translucent surfaces require subtle depth behind them—soft warm-gold (`rgba(212, 175, 122, 0.14)`) and cool-silver (`rgba(180, 180, 188, 0.08)`) radial gradients give `backdrop-filter` real optical depth without visual clutter.
- **Frosted Glass Surfaces (`rgba(24, 24, 28, 0.58)` + `blur(18px) saturate(150%)`)**: Hairline specular rim (`1px solid rgba(245, 244, 240, 0.11)` + `inset 0 1px 0 rgba(255, 255, 255, 0.10)`) replaces rigid boxy outlines.
- **Contrast Discipline**: Body and secondary text maintain `≥ 4.5:1` contrast (`#F5F4F0` and `#B4B4BC`) over composed glass layers. Vector SVG icons (`2px` stroke) only; zero emojis.
- **Motion & Reduced Motion**: Fluid spring easing (`cubic-bezier(0.22, 1, 0.36, 1)`) for tab switches, bar highlights, and bottom sheets; completely disabled under `prefers-reduced-motion: reduce`.
- **Touch & Safe Areas**: Minimum `48dp` interactive tap targets, bottom scroll padding (`104px`) so scrolling content clears the floating frosted-glass capsule dock cleanly.

---

## 2. Creative Data & Visual Components (Beyond Plain Boxes)
1. **Concentric Macro Arc Ring (`Home` & `Meals`)**: Dual-layer SVG radial progress arc showing Protein Goal `%` and Calorie load with rounded glowing stroke caps (`#D4AF7A` burnished gold + `#E4E4E7` brushed silver) and centered `tabular-nums` KPI.
2. **Fluid Capsule Bar Chart + Floating Peak Callout (`Home`)**: Interactive 14-day capsule bars (toggleable between **Volume kg** and **Calories kcal**). Selecting any day illuminates that capsule bar in liquid gold with a floating peak pill above the bar and updates the active dashboard date.
3. **Smooth Bezier Trend Sparkline (`Home`)**: Cubic Bezier SVG curve with soft gold area gradient and glowing active-day node marker showing momentum across the 14-day window.
4. **Full-Bleed Photographic Hero & Slot Cards (`Home`, `Workouts`, `Meals`)**: Edge-to-edge photography layered beneath smooth dark vignette scrims and frosted glass metadata pills (`blur(12px)`).
5. **Interactive Date Ribbon (`Workouts` & `Meals`)**: Fluid pill-highlighted day strip (`23 24 25 ... [TODAY 6]`) with gold logged indicator dots, paired with the `‹ DATE ▾ ›` glass stepper and frosted-glass History Calendar modal.
6. **Floating Frosted Glass Capsule Dock (`Option A`)**: Translucent `blur(24px)` floating capsule hovering over the bottom edge with active-tab glowing capsule highlight and a raised liquid-gold **SYNC** puck that pulses softly while entries wait in `/data/logs.db`.

---

## 3. Handheld `1.3" SH1106 OLED` (`128 × 64` Monochrome) States
*(Hardware-faithful monochrome OLED nested inside an interactive frosted-glass hardware simulator on desktop.)*
- `BOOT` · `READY` (`PWR MM:SS` elapsed timer, no battery ADC in `v1.0`) · `RECORDING` (animated live audio equalizer bars in simulator + `● REC 00:03`) · `TRANSCRIPT` (`SAVED #N`, 8s timeout) · `TIMER_SET_75` (`60s` & `70s` haptic alerts) · `TIMER_EX_100` (`80s` & `90s` haptic alerts) · `TIMER_ALARM` (`GO! LIFT`, `1x` silence or `10s` auto-stop).
