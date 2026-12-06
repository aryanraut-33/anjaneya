# Anjaneya Handheld Hardware BOM (`v1.0` — Target `< ₹4,000`)

> **Derived From**: [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md) & [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md)  
> **v1.0 Scope Decision**: Battery ADC (`INA219` / fuel gauge) is **omitted** in `v1.0` to stay strictly `< ₹4,000` and keep perfboard wiring minimal. Enclosure CAD (`OpenSCAD`) moves to Milestone 4 once physical parts are caliper-measured.

---

## 1. Component Purchase List (India Sourcing)

| # | Subsystem | Component & Exact Spec | Qty | Est. Cost (`₹`) | Verification | Recommended India Vendors |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- |
| 1 | **Compute & BLE** | **Raspberry Pi Zero 2 W** (with header or solderless/pin header) | 1 | `₹1,770` | `[Verified]` inc. GST | Thingbits, Silverline, Robu.in |
| 2 | **Microphone** | **INMP441 I2S MEMS Microphone** breakout (3.3V) | 1 | `~₹380` | `[Verified]` (`₹379`) | Amazon.in, Robu.in, Evelta |
| 3 | **Display** | **1.3" SH1106 I2C OLED** (128×64 monochrome, 3.3V, 4-pin) | 1 | `~₹372` | `[Verified]` inc. GST | ElectronicsComp, Robu.in |
| 4 | **Battery** | **3.7V 2000mAh LiPo Pouch** with built-in protection PCM | 1 | `~₹448` | `[Verified]` inc. GST | ElectronicsComp, Robu.in |
| 5 | **Charging** | **TP4056 USB-C 1A LiPo Charger** (with protection IC / `OUT+`/`OUT-`) | 1 | `~₹40–₹60` | `[Estimate]` | Robu.in, Evelta, ElectronicsComp |
| 6 | **5V Boost** | **MT3608 DC-DC Step-Up Boost Converter** (adjusted to `5.05V` pre-wiring) | 1 | `~₹50–₹70` | `[Estimate]` | Robu.in, Evelta |
| 7 | **Power Cutoff** | **SPDT Slide Switch** (panel-mount, `≥ 1.5A` rating) | 1 | `~₹25–₹40` | `[Estimate]` | Robu.in, local electronics |
| 8 | **Haptic Driver** | **10mm × 2.7mm Coin Vibration Motor** + `2N2222` NPN (or `IRLML2502` N-MOSFET) + `1kΩ` resistor + `1N5819` flyback diode | 1 set | `~₹90–₹130` | `[Estimate]` | Robu.in, Evelta |
| 9 | **Primary Input** | **12mm Tactile Push Button** (through-hole, crisp click + cap) | 1 | `~₹20–₹40` | `[Estimate]` | Robu.in, local electronics |
| 10 | **Storage** | **32GB Class-10 A1 microSD Card** (SanDisk/Samsung Endurance) | 1 | `~₹300–₹350` | `[Estimate]` | Amazon.in |
| 11 | **Build & Case** | **30 AWG silicone hookup wire + 5×7cm perfboard + 2.54mm headers + M2.5 standoffs** *(plus `~₹300` reserved for M4 3D print)* | 1 kit | `~₹150–₹250` *(+`₹300` print)* | `[Estimate]` | Robu.in / local print |
| | **Total BOM** | **Complete Handheld Hardware + M4 Print Allowance** | | **`~₹3,645 – ₹3,960`** | **Strictly `< ₹4,000`** | |

---

## 2. Pre-Order Sourcing Checks
1. **SH1106 vs SSD1306**: Verify the `1.3"` OLED board uses **SH1106** (or update `luma.oled` device flag if your seller ships a 1.3" SSD1306 variant) and confirm `VCC` / `GND` pin order (`GND-VCC-SCL-SDA` vs `VCC-GND-SCL-SDA`—some cheap 1.3" OLEDs swap `GND` and `VCC`!).
2. **TP4056 Module Variant**: Buy the **USB-C 6-pin (`B+`, `B-`, `OUT+`, `OUT-`)** version with DW01A battery protection rather than the 4-pin charger-only variant.
3. **Pi Zero 2 W Header**: If buying the unpopulated Pi Zero 2 W (`WH` out of stock), add a **40-pin 2.54mm male header strip** (`~₹20`) and solder only the used pins or full header for breadboard prototyping first.
4. **Bench Spares**: Order 2× `INMP441`, 2× `TP4056`, and 2× `MT3608` if budget permits (still < ₹4,000) to avoid multi-day shipping delays if a solder joint or trimpot fails during bench bring-up.
