#!/usr/bin/env python3
"""Generate lightweight procedural 3D ambient, SFX and 4-station radio WAVs (16kHz mono 16-bit)."""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "audio3d"
OUT.mkdir(parents=True, exist_ok=True)
SR = 16000

def write_wav(name: str, samples: list[float]):
    path = OUT / name
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            buf += struct.pack("<h", int(v * 32767))
        wf.writeframes(buf)

def gen_loop(dur: float, fn):
    n = int(SR * dur)
    fade = int(SR * 0.05)
    out = []
    for i in range(n):
        t = i / SR
        v = fn(t, i)
        if i < fade:
            v *= i / fade
        elif i > n - fade:
            v *= (n - i) / fade
        out.append(v)
    return out

rng = random.Random(42)

# 1. Radio 88.5 FM - Oasis Acoustic (pentatonic kora pluck)
notes_oasis = [293.66, 329.63, 392.00, 440.00, 523.25, 587.33]
write_wav("radio_88_5.wav", gen_loop(4.0, lambda t, i: (
    0.28 * math.sin(2 * math.pi * notes_oasis[int(t * 4) % len(notes_oasis)] * t) * math.exp(-((t * 4) % 1.0) * 4.5)
    + 0.14 * math.sin(2 * math.pi * 146.83 * t)
)))

# 2. Radio 94.2 FM - Velo-Electro (upbeat cycling synth pulse)
notes_velo = [261.63, 329.63, 392.00, 523.25, 392.00, 329.63, 349.23, 440.00]
write_wav("radio_94_2.wav", gen_loop(4.0, lambda t, i: (
    0.22 * math.sin(2 * math.pi * notes_velo[int(t * 4) % len(notes_velo)] * t) * (0.4 + 0.6 * math.exp(-((t * 4) % 1.0) * 6.0))
    + 0.16 * (1.0 if math.sin(2 * math.pi * 130.81 * t) > 0 else -1.0) * math.exp(-((t * 2) % 1.0) * 8.0)
)))

# 3. Radio 101.7 FM - Radio Terre & Climat (warm ambient pad + chime)
write_wav("radio_101_7.wav", gen_loop(4.0, lambda t, i: (
    0.16 * math.sin(2 * math.pi * 220.0 * t)
    + 0.13 * math.sin(2 * math.pi * 277.18 * t)
    + 0.11 * math.sin(2 * math.pi * 329.63 * t)
    + 0.12 * math.sin(2 * math.pi * 659.25 * t) * math.exp(-((t * 0.5) % 1.0) * 5.0)
)))

# 4. Radio 107.3 FM - Chantier Groove (rhythmic workshop percussion + bass)
write_wav("radio_107_3.wav", gen_loop(4.0, lambda t, i: (
    0.24 * math.sin(2 * math.pi * (98.0 if int(t * 2) % 2 == 0 else 110.0) * t) * math.exp(-((t * 4) % 1.0) * 5.0)
    + 0.14 * math.sin(2 * math.pi * 392.0 * t) * math.exp(-(((t * 4) + 0.5) % 1.0) * 10.0)
)))

# 5. Spatial 3D ambients & SFX
write_wav("ambient_desert.wav", gen_loop(3.0, lambda t, i: 0.08 * math.sin(2 * math.pi * 90.0 * t) + 0.04 * (rng.random() * 2 - 1)))
write_wav("ambient_engine.wav", gen_loop(1.5, lambda t, i: 0.18 * math.sin(2 * math.pi * 62.0 * t) + 0.09 * math.sin(2 * math.pi * 124.0 * t)))
write_wav("sfx_cannon.wav", gen_loop(0.6, lambda t, i: (0.45 * math.sin(2 * math.pi * (110.0 - 80.0 * t) * t) + 0.35 * (rng.random() * 2 - 1)) * math.exp(-t * 6.5)))
write_wav("sfx_printer.wav", gen_loop(0.8, lambda t, i: 0.22 * math.sin(2 * math.pi * (440.0 + 220.0 * math.sin(2 * math.pi * 6.0 * t)) * t) * math.exp(-t * 2.0)))
write_wav("sfx_locust.wav", gen_loop(1.5, lambda t, i: 0.15 * (rng.random() * 2 - 1) * (0.5 + 0.5 * math.sin(2 * math.pi * 18.0 * t))))
write_wav("sfx_radio_jingle.wav", gen_loop(0.5, lambda t, i: 0.25 * math.sin(2 * math.pi * (523.25 if t < 0.25 else 659.25) * t) * math.exp(-((t % 0.25) * 8.0))))

total_kb = sum(p.stat().st_size for p in OUT.glob("*.wav")) / 1024.0
print(f"Generated {len(list(OUT.glob('*.wav')))} WAV files in {OUT} ({total_kb:.1f} KB total)")
