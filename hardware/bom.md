# Anjaneya Handheld Hardware BOM (`v1.0` — Target `< ₹4,000`)

> **Derived From**: [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md) & [market-research.md](file:///Users/aryan/anjaneya/docs/market-research.md)  
> **v1.0 Scope Decision**: Battery ADC (`INA219` / fuel gauge) is **omitted** in `v1.0` to stay strictly `< ₹4,000` and keep perfboard wiring minimal. Enclosure CAD (`OpenSCAD`) moves to Milestone 4 once physical parts are caliper-measured.

---

## 1. Component Purchase List (India Sourcing)

| # | Subsystem | Component & Exact Spec | Qty | Est. Cost (`₹`) | Verification | Recommended India Vendors |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- |
| 1 | **Compute & BLE** | **DFRobot FireBeetle 2 ESP32-P4 AI Vision Board (`DFR1172`)** (Dual RISC-V `360 MHz`, `32 MB` PSRAM, `16 MB` Flash, onboard `ESP32-C6` Wi-Fi 6 / BLE 5, onboard PDM mic & TF slot, `2 × 20-pin` headers included) | 1 | `₹2,035.50` *(or `₹2,409` Robu)* | `[Verified]` inc. GST | Evelta (`147-DFR1172`), Robu.in (`R256483`) |
| 2 | **Microphone** | **Onboard PDM Mic (`DFR1172`)** *(Optional external `INMP441` I2S MEMS Mic breakout `~₹380` if enclosure acoustics require external placement)* | 0 *(or 1 opt.)* | `₹0` *(`~₹380` opt.)* | `[Verified]` (`DFR1172` onboard) | Built into `DFR1172` *(or Amazon.in / Robu.in for `INMP441`)* |
| 3 | **Display** | **1.3" SH1106 I2C OLED** (128×64 monochrome, 3.3V, 4-pin) | 1 | `~₹372` | `[Verified]` inc. GST | ElectronicsComp, Robu.in |
| 4 | **Battery** | **3.7V 2000mAh LiPo Pouch** with built-in protection PCM | 1 | `~₹448` | `[Verified]` inc. GST | ElectronicsComp, Robu.in |
| 5 | **Charging** | **TP4056 USB-C 1A LiPo Charger** (with protection IC / `OUT+`/`OUT-`) | 1 | `~₹40–₹60` | `[Estimate]` | Robu.in, Evelta, ElectronicsComp |
| 6 | **5V Boost** | **MT3608 DC-DC Step-Up Boost Converter** (adjusted to `5.05V` pre-wiring) | 1 | `~₹50–₹70` | `[Estimate]` | Robu.in, Evelta |
| 7 | **Power Cutoff** | **SPDT Slide Switch** (panel-mount, `≥ 1.5A` rating) | 1 | `~₹25–₹40` | `[Estimate]` | Robu.in, local electronics |
| 8 | **Haptic Driver** | **10mm × 2.7mm Coin Vibration Motor** + `2N2222` NPN (or `IRLML2502` N-MOSFET) + `1kΩ` resistor + `1N5819` flyback diode | 1 set | `~₹90–₹130` | `[Estimate]` | Robu.in, Evelta |
| 9 | **Primary Input** | **12mm Tactile Push Button** (through-hole, crisp click + cap) | 1 | `~₹20–₹40` | `[Estimate]` | Robu.in, local electronics |
| 10 | **Storage** | **HIKVISION 4 GB microSDHC Class 10 (`V10`, `20 MB/s` read)** (for `esp32-pie-asr` neural weights + offline logs) | 1 | `₹369` | `[Verified]` inc. GST | Amazon.in |
| 11 | **Build & Case** | **30 AWG silicone hookup wire + 5×7cm perfboard + 2.54mm headers + M2.5 standoffs** *(plus `~₹300` reserved for M4 3D print)* | 1 kit | `~₹150–₹250` *(+`₹300` print)* | `[Estimate]` | Robu.in / local print |
| | **Total BOM** | **Complete Handheld Hardware + M4 Print Allowance** | | **`~₹3,580 – ₹3,795`** *(with onboard mic)* | **Strictly `< ₹4,000`** | |

---

## 2. Pre-Order Sourcing Checks
1. **SH1106 vs SSD1306**: Verify the `1.3"` OLED board uses **SH1106** (or update `esp_lcd` / `u8g2` display init driver if your seller ships a 1.3" SSD1306 variant) and confirm `VCC` / `GND` pin order (`GND-VCC-SCL-SDA` vs `VCC-GND-SCL-SDA`—some cheap 1.3" OLEDs swap `GND` and `VCC`!).
2. **TP4056 Module Variant**: Buy the **USB-C 6-pin (`B+`, `B-`, `OUT+`, `OUT-`)** version with DW01A battery protection rather than the 4-pin charger-only variant.
3. **FireBeetle 2 ESP32-P4 (`DFR1172`) Headers & Mic**: Verify the `2 × 20-pin` `2.54mm` headers included in the box are cleanly soldered for breadboarding, or solder 30 AWG wires directly to pads for a slimmer final pocket enclosure. Evaluate the onboard PDM mic (`GPIO9`/`12`) first before spending `~₹380` on an external `INMP441`.
4. **4 GB HIKVISION microSDHC (`FAT32`)**: Although some Amazon titles say `"microSDXC"`, the card is physically **microSDHC** (`FAT32`). Confirm `FAT32` formatting before copying `~27 MB` ASR model weights onto it (`DFR1172` TF slot supports up to `32 GB` microSD).
5. **Bench Spares**: Order 2× `TP4056` and 2× `MT3608` if budget permits (still `< ₹4,000`) to avoid multi-day shipping delays if a solder joint or trimpot fails during bench bring-up.
