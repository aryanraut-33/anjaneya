"""128x64 monochrome SH1106 OLED framebuffer renderer and optional macOS Tk preview."""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from typing import Optional

from PIL import Image, ImageDraw, ImageFont


class OledScreenState(str, Enum):
    OFF = "OFF"
    BOOT = "BOOT"
    READY = "READY"
    RECORDING = "RECORDING"
    TRANSCRIPT = "TRANSCRIPT"
    TIMER_SET_75 = "TIMER_SET_75"
    TIMER_EX_100 = "TIMER_EX_100"
    TIMER_ALARM = "TIMER_ALARM"


@dataclass(frozen=True)
class DisplaySnapshot:
    screen: OledScreenState
    queued_count: int = 0
    ble_status: str = "ADV"
    session_elapsed_s: int = 0
    rec_elapsed_s: float = 0.0
    timer_remaining_s: float = 0.0
    timer_total_s: int = 75
    transcript_snippet: str = ""
    saved_seq_id: int = 0
    asleep: bool = False


def _fmt_mm_ss(total_s: int) -> str:
    m = max(0, int(total_s)) // 60
    s = max(0, int(total_s)) % 60
    return f"{m:02d}:{s:02d}"


class OledRenderer:
    """Renders pixel-accurate 128x64 1-bit frames matching the SH1106 spec."""

    WIDTH = 128
    HEIGHT = 64

    def __init__(self) -> None:
        self._font = ImageFont.load_default()

    def render(self, snap: DisplaySnapshot) -> Image.Image:
        img = Image.new("1", (self.WIDTH, self.HEIGHT), 0)
        if snap.screen == OledScreenState.OFF or snap.asleep:
            return img

        draw = ImageDraw.Draw(img)
        if snap.screen == OledScreenState.BOOT:
            draw.text((28, 22), "ANJANEYA", fill=1, font=self._font)
            draw.text((16, 36), "Loading STT...", fill=1, font=self._font)
            return img

        # Top telemetry bar (all active states)
        draw.text((2, 1), f"BLE:{snap.ble_status} Q:{snap.queued_count}", fill=1, font=self._font)
        draw.text((92, 1), _fmt_mm_ss(snap.session_elapsed_s), fill=1, font=self._font)
        draw.line([(0, 12), (127, 12)], fill=1)

        if snap.screen == OledScreenState.READY:
            draw.text((2, 18), "PWR OK  READY", fill=1, font=self._font)
            snip = (snap.transcript_snippet or "Hold: Voice Log")[:20]
            draw.text((2, 32), snip, fill=1, font=self._font)
            draw.text((2, 52), "1x:Wake 2x:75s 3x:100s", fill=1, font=self._font)
        elif snap.screen == OledScreenState.RECORDING:
            draw.ellipse([(4, 20), (12, 28)], fill=1)
            draw.text((18, 19), f"REC {snap.rec_elapsed_s:04.1f}s / 30s", fill=1, font=self._font)
            draw.text((2, 36), "PTT GATED MIC ACTIVE", fill=1, font=self._font)
            draw.text((2, 52), "Release to Transcribe", fill=1, font=self._font)
        elif snap.screen == OledScreenState.TRANSCRIPT:
            draw.text((2, 16), f"Saved #{snap.saved_seq_id}", fill=1, font=self._font)
            snippet = snap.transcript_snippet or ""
            draw.text((2, 30), snippet[:20], fill=1, font=self._font)
            draw.text((2, 42), snippet[20:40], fill=1, font=self._font)
        elif snap.screen in (OledScreenState.TIMER_SET_75, OledScreenState.TIMER_EX_100):
            mode_lbl = "SET REST 75s" if snap.screen == OledScreenState.TIMER_SET_75 else "COMPOUND 100s"
            rem = max(0, int(round(snap.timer_remaining_s)))
            draw.text((2, 16), mode_lbl, fill=1, font=self._font)
            draw.text((34, 30), f"{rem:02d}s", fill=1, font=self._font)
            pct = max(0.0, min(1.0, snap.timer_remaining_s / max(1, snap.timer_total_s)))
            draw.rectangle([(4, 48), (123, 55)], outline=1, fill=0)
            fill_w = int(round(117 * pct))
            if fill_w > 0:
                draw.rectangle([(5, 49), (5 + fill_w, 54)], fill=1)
        elif snap.screen == OledScreenState.TIMER_ALARM:
            draw.rectangle([(0, 14), (127, 63)], fill=1)
            draw.text((24, 24), "REST COMPLETE", fill=0, font=self._font)
            draw.text((16, 40), "Press 1x to Stop", fill=0, font=self._font)

        return img


class TkOledWindow:
    """Optional macOS Tkinter desktop preview window scaled 4x from the 128x64 buffer."""

    def __init__(self, on_key_event) -> None:
        import tkinter as tk  # noqa: PLC0415
        from PIL import ImageTk  # noqa: PLC0415

        self._tk = tk
        self._image_tk = ImageTk
        self.root = tk.Tk()
        self.root.title("Anjaneya SH1106 128x64 Simulator")
        self.root.configure(bg="#0B0B0C")
        self._label = tk.Label(self.root, bg="#000000", bd=2, relief="solid")
        self._label.pack(padx=16, pady=12)
        self._help = tk.Label(
            self.root,
            text="Keys: [1] 1x  [2] 75s  [3] 100s  [v] Sample PTT Log  [Space] Hold Mic  [p] Power  [q] Quit",
            fg="#D4AF7A",
            bg="#0B0B0C",
            font=("Courier", 11),
        )
        self._help.pack(padx=12, pady=(0, 12))
        self._photo: Optional[object] = None
        self.root.bind("<KeyPress>", lambda e: on_key_event("press", e.keysym))
        self.root.bind("<KeyRelease>", lambda e: on_key_event("release", e.keysym))

    def show(self, mono_image: Image.Image) -> None:
        rgb = mono_image.convert("RGB")
        # Tint monochrome white pixels toward crisp OLED phosphor
        scaled = rgb.resize((OledRenderer.WIDTH * 4, OledRenderer.HEIGHT * 4), Image.Resampling.NEAREST)
        self._photo = self._image_tk.PhotoImage(scaled)
        self._label.configure(image=self._photo)
