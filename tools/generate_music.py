"""Génère les musiques de fond de GreenCooling par synthèse additive (aucun asset externe).

Sortie : assets/music/harpe_septentrionaux.wav et assets/music/flute_tropicaux.wav
Mono, 22 050 Hz, 16 bits, bouclables (la queue de réverbération est repliée sur le début).

Usage : python3 tools/generate_music.py
"""
import os
import wave

import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "assets", "music")
rng = np.random.default_rng(7)

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def freq(note):
    """'D4' -> fréquence en Hz."""
    semis = NAMES[note[0]] + 12 * (int(note[1:]) + 1)
    return 440.0 * 2 ** ((semis - 69) / 12.0)


def harp_note(f, dur, amp=1.0):
    """Corde pincée par Karplus-Strong."""
    n = int(dur * SR)
    period = max(2, int(round(SR / f)))
    buf = rng.uniform(-1, 1, period)
    buf = 0.5 * (buf + np.roll(buf, 1))  # pincement doux
    out = np.empty(n)
    idx = 0
    damp = 0.996
    for i in range(n):
        out[i] = buf[idx]
        nxt = (idx + 1) % period
        buf[idx] = damp * 0.5 * (buf[idx] + buf[nxt])
        idx = nxt
    t = np.arange(n) / SR
    return amp * out * np.exp(-t * 0.9)


def flute_note(f, dur, amp=1.0):
    """Flûte : fondamentale + harmoniques faibles, vibrato, souffle."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    vib = 1.0 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.25, 0, 1)
    phase = 2 * np.pi * np.cumsum(f * vib) / SR
    tone = np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    noise = rng.normal(0, 1, n)
    noise = np.convolve(noise, np.ones(6) / 6, mode="same")
    breath = 0.12 * noise * (0.4 + 0.6 * np.clip(t / 0.05, 0, 1))
    env = np.minimum(1.0, t / 0.05) * np.minimum(1.0, (dur - t) / 0.08)
    return amp * (tone + breath) * np.clip(env, 0, 1)


def render(events, length, voice):
    """events : liste (début en s, note, durée en s, amplitude)."""
    total = int(length * SR) + SR * 3
    out = np.zeros(total)
    for start, note, dur, amp in events:
        snd = voice(freq(note), dur)
        i = int(start * SR)
        out[i:i + len(snd)] += snd[: max(0, total - i)]
    # Réverbération simple (quelques échos décroissants).
    wet = out.copy()
    for delay, gain in ((0.11, 0.28), (0.23, 0.2), (0.37, 0.14), (0.53, 0.09)):
        d = int(delay * SR)
        wet[d:] += gain * out[:-d]
    n = int(length * SR)
    loop = wet[:n].copy()
    tail = wet[n:]
    loop[: len(tail)] += tail  # la queue se replie sur le début : boucle sans coupure
    return _finish(loop)


def _finish(loop):
    """Normalise et adoucit la jonction de boucle (fondu croisé de 60 ms)."""
    k = int(0.06 * SR)
    ramp = np.linspace(0, 1, k)
    loop[:k] = loop[:k] * ramp + loop[-k:] * (1 - ramp)
    loop = loop[:-k]
    loop /= np.max(np.abs(loop)) + 1e-9
    return (loop * 0.55 * 32767).astype(np.int16)


def save(name, data):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("écrit", os.path.relpath(path, ROOT), "%.1f s" % (len(data) / SR))


def harp():
    """Arpèges en ré dorien, façon harpe celtique (Septentrionaux)."""
    beat = 60.0 / 84.0 / 2.0  # croches lentes
    chords = [
        ["D3", "A3", "D4", "F4", "A4", "D5", "A4", "F4"],
        ["C3", "G3", "C4", "E4", "G4", "C5", "G4", "E4"],
        ["G2", "D3", "G3", "B3", "D4", "G4", "D4", "B3"],
        ["A2", "E3", "A3", "C4", "E4", "A4", "E4", "C4"],
    ]
    bars = 14
    events = []
    for b in range(bars):
        chord = chords[(b // 2) % len(chords)] if b < bars - 2 else chords[0]
        for k, note in enumerate(chord):
            events.append(((b * 8 + k) * beat, note, 2.4, 0.8 if k else 1.0))
        if b % 4 == 3:  # petite mélodie en cloche au-dessus
            for k, note in enumerate(["A5", "G5", "F5"]):
                events.append(((b * 8 + 2 + k * 2) * beat, note, 2.0, 0.45))
    return render(events, bars * 8 * beat, harp_note)


def flute():
    """Air en 6/8, façon gigue légère (Tropicaux)."""
    e = 60.0 / 120.0 / 2.0  # croches
    # (note ou None pour silence, durée en croches)
    phrases = [
        [("G4", 1), ("A4", 1), ("B4", 1), ("D5", 2), ("B4", 1)],
        [("A4", 1), ("G4", 1), ("E4", 1), ("G4", 3)],
        [("G4", 1), ("A4", 1), ("B4", 1), ("D5", 2), ("E5", 1)],
        [("D5", 1), ("B4", 1), ("A4", 1), ("G4", 3)],
        [("E5", 1), ("D5", 1), ("B4", 1), ("A4", 2), ("B4", 1)],
        [("D5", 1), ("E5", 1), ("G5", 1), ("E5", 3)],
        [("D5", 1), ("B4", 1), ("G4", 1), ("A4", 2), ("B4", 1)],
        [("A4", 1), ("G4", 1), ("E4", 1), ("D4", 2), (None, 1)],
    ]
    events = []
    t = 0.0
    reps = 3
    for _ in range(reps):
        for ph in phrases:
            for note, d in ph:
                if note:
                    events.append((t, note, d * e * 0.95 + 0.05, 0.9))
                t += d * e
    length = t
    # Bourdon léger (quinte ré-la) sous la mélodie.
    drone = []
    for start in np.arange(0, length, 3.0):
        drone.append((start, "D3", 3.2, 0.18))
        drone.append((start, "A3", 3.2, 0.12))
    total = int(length * SR) + SR * 3
    mel = np.zeros(total)
    for start, note, dur, amp in events:
        snd = flute_note(freq(note), dur, amp)
        i = int(start * SR)
        mel[i:i + len(snd)] += snd[: max(0, total - i)]
    for start, note, dur, amp in drone:
        snd = harp_note(freq(note), dur, amp)
        i = int(start * SR)
        mel[i:i + len(snd)] += snd[: max(0, total - i)]
    wet = mel.copy()
    for delay, gain in ((0.13, 0.25), (0.27, 0.16), (0.41, 0.1)):
        d = int(delay * SR)
        wet[d:] += gain * mel[:-d]
    n = int(length * SR)
    loop = wet[:n].copy()
    loop[: len(wet) - n] += wet[n:]
    return _finish(loop)



def title():
    """Musique d'accueil douce : arpèges de harpe en la pentatonique mineur, très lents."""
    beat = 60.0 / 66.0 / 2.0
    chords = [["A2", "E3", "A3", "C4", "E4", "A4"], ["F2", "C3", "F3", "A3", "C4", "F4"],
              ["C3", "G3", "C4", "E4", "G4", "C5"], ["G2", "D3", "G3", "B3", "D4", "G4"]]
    bars = 8
    events = []
    for b in range(bars):
        chord = chords[b % 4]
        for k in range(8):
            note = chord[[0, 1, 2, 3, 4, 3, 2, 1][k]]
            events.append(((b * 8 + k) * beat, note, 2.6, 0.9 if k else 1.0))
    return render(events, bars * 8 * beat, harp_note)


def beep():
    """Petit bip de sélection (0,09 s)."""
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    snd = (np.sin(2 * np.pi * 988 * t) + 0.5 * np.sin(2 * np.pi * 1319 * t)) * np.exp(-t * 38)
    snd *= np.minimum(1.0, t / 0.004)
    return (snd / np.max(np.abs(snd)) * 0.5 * 32767).astype(np.int16)


def save_sfx(name, data):
    out = os.path.join(ROOT, "assets", "sfx")
    os.makedirs(out, exist_ok=True)
    with wave.open(os.path.join(out, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("écrit assets/sfx/" + name)


if __name__ == "__main__":
    save("harpe_septentrionaux.wav", harp())
    save("flute_tropicaux.wav", flute())
    save("title_gentle.wav", title())
    save_sfx("beep.wav", beep())
