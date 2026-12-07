# Anjaneya Handheld Wiring & Power Topology (`v1.1` — ESP32-P4)

> **Target Compute**: DFRobot FireBeetle 2 ESP32-P4 AI Vision Board (`DFR1172`, `360 MHz` Dual RISC-V, `32 MB` PSRAM, onboard `ESP32-C6` Wi-Fi 6 / BLE 5)  
> **Reference**: [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md) § 2.2 & [bom.md](file:///Users/aryan/anjaneya/hardware/bom.md)

---

## 1. FireBeetle 2 ESP32-P4 (`DFR1172`) Pinout Map

> [!IMPORTANT]
> **Reserved Onboard Pins (Do NOT Reassign)**:
> - **ESP32-C6 (`Wi-Fi 6 / BLE 5` SDIO)**: `GPIO6, GPIO14–19, GPIO54`
> - **Onboard `TF` (`microSD`) Card Slot**: `GPIO39–45`
> - **Onboard PDM Microphone**: `GPIO12 (CLK)`, `GPIO9 (DATA)`
> - **Onboard LED / BOOT / UART0**: `GPIO3 (LED)`, `GPIO35 (BOOT)`, `GPIO37 (TX)`, `GPIO38 (RX)`

| Subsystem | Module Pin | `DFR1172` Pin / Signal | Silkscreen Label | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **Onboard PDM Mic** | *(Integrated)* | `GPIO12` (CLK) / `GPIO9` (DATA) | *(Internal)* | Default mic; captures `16 kHz` PDM → PCM in PSRAM |
| **1.3" SH1106 OLED** | `VCC` | `3.3V` | `3V3` | Strictly `3.3V` |
| **1.3" SH1106 OLED** | `GND` | `GND` | `GND` | Common ground (verify `VCC`/`GND` pin order on OLED PCB) |
| **1.3" SH1106 OLED** | `SDA` | `GPIO7` (`I2C_SDA`) | `SDA / 7` | Dedicated header I2C data (`400 kHz`) |
| **1.3" SH1106 OLED** | `SCL` | `GPIO8` (`I2C_SCL`) | `SCL / 8` | Dedicated header I2C clock (`400 kHz`) |
| **12mm Tactile Button** | Terminal A | `GPIO20` | `20` | GPIO edge ISR + internal pull-up |
| **12mm Tactile Button** | Terminal B | `GND` | `GND` | Active-low press (`20ms` debounce) |
| **Coin Haptic Driver** | Gate / Base (`1kΩ`) | `GPIO21` | `21` | `LEDC` PWM / timed pulse via `2N2222` or N-MOSFET |
| **Power Rail (`5V`)** | `MT3608 OUT+` | `5V DC` (`VCC`) | `VCC` | Pre-calibrated to `5.05V – 5.10V` (`1.33A` Wi-Fi peak safe) |
| **Power Rail (`GND`)** | `MT3608 OUT-` | `GND` | `GND` | Star ground with charger/boost |
| *(Optional)* **INMP441 I2S** | `VDD` / `GND` / `L/R` | `3V3` / `GND` / `GND` | `3V3`, `GND` | Optional external mic upgrade if needed over onboard PDM |
| *(Optional)* **INMP441 I2S** | `SCK` / `WS` / `SD` | `GPIO4` / `GPIO5` / `GPIO22` | `4`, `5`, `22` | Free `I2S0` GPIOs (strictly `3.3V`) |

---

## 2. Haptic Motor Low-Side Driver Circuit
ESP32-P4 GPIO pins cannot safely source motor current (`~60–90 mA` at startup) directly. Wire a low-side transistor switch:

```text
  5V (or switched 3.7V rail) ──┬──► [1N5819 Cathode |◄── Anode] ──┐
                               │                                  │
                               └──► (+) Coin Vibration Motor (-) ─┼──► Collector (2N2222) / Drain (N-MOSFET)
                                                                  │
  DFR1172 GPIO21 ────────► [1kΩ Resistor] ────────────────────────┼──► Base (2N2222) / Gate (+10kΩ to GND if MOSFET)
                                                                  │
  DFR1172 GND ◄───────────────────────────────────────────────────┴──► Emitter / Source
```

- **Flyback Diode (`1N5819` or `1N4148`)**: Placed directly across the motor leads (cathode stripe toward `+` rail) to clamp inductive voltage spikes when `LEDC` PWM switches off.

---

## 3. Power & Intentional Cutoff Chain

```text
  [3.7V 2000mAh LiPo] ──► [TP4056 USB-C B+/B-]
                              │
                         OUT+ / OUT-
                              │
                     [SPDT Slide Switch]  (Breaks OUT+ cleanly — 0 standby drain when OFF)
                              │
                        [MT3608 Boost]    (Set trimpot to 5.05V–5.10V BEFORE connecting board)
                              │
                     [FireBeetle 2 ESP32-P4 VCC & GND]
```

> [!CAUTION]
> **Mandatory MT3608 Pre-Calibration Check**: New `MT3608` boards often ship with the trimpot turned to `9V–15V+`. Always power the `MT3608` from the LiPo/TP4056 **disconnected from the FireBeetle 2 ESP32-P4**, turn the trimpot counter-clockwise/clockwise while reading `OUT+`/`OUT-` on a multimeter until steady at **`5.05V – 5.10V`**, and only then solder/connect to `VCC` / `GND`.

---

## 4. FireBeetle 2 ESP32-P4 ESP-IDF `sdkconfig` Requirements (`M4`)
- `CONFIG_IDF_TARGET="esp32p4"` with silicon revision **`v1.0`** (`360 MHz` HP dual RISC-V core)
- `CONFIG_SPIRAM=y`, `CONFIG_SPIRAM_SPEED_200M=y` (`32 MB` PSRAM enabled for `esp32-pie-asr` transducer weights + state)
- `esp_hosted` / SDIO co-processor link targeting onboard **`ESP32-C6`** (`GPIO14–19`, `GPIO6`, `GPIO54`) for **NimBLE GATT (`BLE 5`)** + optional Wi-Fi 6 debug
- `SDMMC` 4-bit host (`GPIO39–44`) mounting the **`4 GB` HIKVISION microSDHC (`FAT32`)** for ASR model weights and crash-safe persistent logs (`fsync` / atomic append)
