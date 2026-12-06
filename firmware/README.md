# Anjaneya Firmware (`firmware/`)

Raspberry Pi Zero 2 W edge runtime & macOS desktop simulator (`anjaneya --sim`).

## Modules
- `anjaneya/button.py`: `20ms` switch debounce, `1x`/`2x`/`3x` clicks (`400ms` window), `> 450ms` PTT hold gating, `30s` stuck-button cap.
- `anjaneya/timer.py`: Monotonic `75s` / `100s` rest timers with staged haptic alerts and `1x` dismiss / `10s` auto-stop.
- `anjaneya/storage.py`: Crash-safe SQLite `WAL` (`synchronous=FULL`) queue (`raw_logs`) with two-phase `ACK:<max_seq_id>` purge.
- `anjaneya/protocol.py`: Binary BLE GATT chunker/reassembler (`247B` MTU, `CRC16-CCITT-FALSE`, `0xFFFF` sentinel).
- `anjaneya/stt.py`: Resident `Moonshine Tiny` ONNX engine with RAM-only `EphemeralAudioBuffer` (`0` audio files on disk).
- `anjaneya/display.py` & `anjaneya/sim.py`: Pixel-accurate `128×64` SH1106 renderer + macOS Tkinter simulator window.

## Commands
```bash
cd firmware
uv run pytest -v
uv run anjaneya --benchmark-stt
uv run anjaneya --sim
```
