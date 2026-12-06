# Anjaneya Handheld Wiring & Power Topology (`v1.0`)

> **Target Compute**: Raspberry Pi Zero 2 W (40-pin GPIO header)  
> **Reference**: [architecture.md](file:///Users/aryan/anjaneya/docs/architecture.md) § 2.2 & [bom.md](file:///Users/aryan/anjaneya/hardware/bom.md)

---

## 1. Raspberry Pi Zero 2 W Pinout Map

| Subsystem | Module Pin | Pi Signal / BCM | Physical Pin | Notes |
| :--- | :--- | :--- | :---: | :--- |
| **INMP441 I2S Mic** | `VDD` | `3.3V` | `1` | Strictly `3.3V` (never `5V`) |
| **INMP441 I2S Mic** | `GND` | `GND` | `6` | Common ground |
| **INMP441 I2S Mic** | `SCK` (`BCLK`) | `GPIO18 (PCM_CLK)` | `12` | ALSA I2S bit clock |
| **INMP441 I2S Mic** | `WS` (`LRCLK`) | `GPIO19 (PCM_FS)` | `35` | Word select / left-right clock |
| **INMP441 I2S Mic** | `SD` (`DOUT`) | `GPIO20 (PCM_DIN)` | `38` | 24-bit I2S serial audio data |
| **INMP441 I2S Mic** | `L/R` | `GND` | `39` | Ties mic to Left mono channel |
| **1.3" SH1106 OLED** | `VCC` | `3.3V` | `17` | Check silkscreen `VCC`/`GND` order |
| **1.3" SH1106 OLED** | `GND` | `GND` | `20` | Common ground |
| **1.3" SH1106 OLED** | `SDA` | `GPIO2 (I2C1_SDA)` | `3` | Enable `dtparam=i2c_arm=on` |
| **1.3" SH1106 OLED** | `SCL` | `GPIO3 (I2C1_SCL)` | `5` | `400 kHz` I2C bus (`i2c-1`) |
| **12mm Tactile Button** | Terminal A | `GPIO17` | `11` | `gpiod` edge interrupt + internal pull-up |
| **12mm Tactile Button** | Terminal B | `GND` | `9` | Active-low press |
| **Coin Haptic Driver** | Gate / Base (`1kΩ`) | `GPIO27` | `13` | PWM / timed pulse via `2N2222` or N-MOSFET |
| **Power Rail (`5V`)** | `MT3608 OUT+` | `5V` | `2` / `4` | Pre-calibrated to `5.05V – 5.10V` |
| **Power Rail (`GND`)** | `MT3608 OUT-` | `GND` | `14` | Star ground with charger/boost |

---

## 2. Haptic Motor Low-Side Driver Circuit
Raspberry Pi GPIO pins are rated for `≤ 16 mA` (`3.3V`), whereas a `10mm` coin vibration motor draws `~60–90 mA` at startup. Wire a low-side transistor switch:

```text
  5V (or switched 3.7V rail) ──┬──► [1N5819 Cathode |◄── Anode] ──┐
                               │                                  │
                               └──► (+) Coin Vibration Motor (-) ─┼──► Collector (2N2222) / Drain (N-MOSFET)
                                                                  │
  Pi GPIO27 (Pin 13) ──► [1kΩ Resistor] ──────────────────────────┼──► Base (2N2222) / Gate (+10kΩ to GND if MOSFET)
                                                                  │
  Pi GND ◄────────────────────────────────────────────────────────┴──► Emitter / Source
```

- **Flyback Diode (`1N5819` or `1N4148`)**: Placed directly across the motor leads (cathode stripe toward `+` rail) to clamp inductive voltage spikes when PWM switches off.

---

## 3. Power & Intentional Cutoff Chain

```text
  [3.7V 2000mAh LiPo] ──► [TP4056 USB-C B+/B-]
                              │
                         OUT+ / OUT-
                              │
                     [SPDT Slide Switch]  (Breaks OUT+ cleanly — 0 standby drain when OFF)
                              │
                        [MT3608 Boost]    (Set trimpot to 5.05V–5.10V BEFORE connecting Pi)
                              │
                     [Pi Zero 2 W Pin 2/4 & 6]
```

> [!CAUTION]
> **Mandatory MT3608 Pre-Calibration Check**: New `MT3608` boards often ship with the trimpot turned to `9V–15V+`. Always power the `MT3608` from the LiPo/TP4056 **disconnected from the Raspberry Pi**, turn the trimpot counter-clockwise/clockwise while reading `OUT+`/`OUT-` on a multimeter until steady at **`5.05V – 5.10V`**, and only then solder/connect to Pi Pin 2/4.

---

## 4. Raspberry Pi `/boot/firmware/config.txt` Requirements (`M4`)
- `dtparam=i2c_arm=on,i2c_arm_baudrate=400000` (fast SH1106 OLED refresh)
- `dtparam=i2s=on` + `dtoverlay=googlevoicehat-soundcard` or generic `i2s-mmap` / `rpi-i2s-audio` kernel overlay for `INMP441`
- `dtoverlay=disable-wifi` (enabled in daily gym profile to reduce idle power & 2.4 GHz BLE contention; commented out when SSH debugging)
- `hdmi_blanking=1` / disable HDMI output (`vcgencmd display_power 0`)
