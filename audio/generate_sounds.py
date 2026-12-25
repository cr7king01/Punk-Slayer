#!/usr/bin/env python3
"""Erzeugt alle Platzhaltersounds von NACHHALL als WAV. Braucht nur Python 3.

Aufruf im Projektordner:  python3 audio/generate_sounds.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).parent / "sfx"
# Teiltöne einer Glocke: (Frequenzverhältnis, Lautstärke, Abklingfaktor)
BELL = [(0.5, 0.6, 0.6), (1.0, 1.0, 1.0), (1.2, 0.55, 1.3), (1.5, 0.4, 1.6),
        (2.0, 0.5, 1.8), (2.74, 0.3, 2.6), (3.76, 0.2, 3.6), (5.4, 0.12, 5.0)]


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def add_bell(buf, freq, volume, decay, start=0.0):
    first = int(start * RATE)
    for ratio, amp, damp in BELL:
        w = 2 * math.pi * freq * ratio / RATE
        for i in range(first, len(buf)):
            n = i - first
            t = n / RATE
            buf[i] += volume * amp * math.exp(-t * decay * damp) * math.sin(w * n) * min(1.0, n / 60)


def add_thump(buf, f_start, f_end, volume, decay):
    phase = 0.0
    for i in range(len(buf)):
        t = i / RATE
        phase += 2 * math.pi * (f_end + (f_start - f_end) * math.exp(-t * 30)) / RATE
        buf[i] += volume * math.exp(-t * decay) * math.sin(phase)


def add_noise(buf, volume, envelope, cutoff):
    """Gefiltertes Rauschen. envelope(x) und cutoff(x) mit x von 0 bis 1."""
    low = band = 0.0
    for i in range(len(buf)):
        x = i / len(buf)
        f = 2 * math.sin(math.pi * min(cutoff(x), 9000) / RATE)
        low += f * band
        band += f * (random.uniform(-1, 1) - low - 0.9 * band)
        buf[i] += volume * envelope(x) * band


def swell(x):
    return math.sin(math.pi * x) ** 2


def burst(rate):
    return lambda x: math.exp(-x * rate)


def save(name, buf, peak=0.8):
    top = max(abs(s) for s in buf) or 1.0
    fade = int(0.01 * RATE)
    for i in range(fade):
        buf[-1 - i] *= i / fade
    data = b"".join(struct.pack("<h", int(s / top * peak * 32767)) for s in buf)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def main():
    random.seed(7)
    OUT.mkdir(exist_ok=True)

    b = silence(0.26)
    add_noise(b, 1.0, swell, lambda x: 500 + 1900 * swell(x))
    save("swing_light", b, 0.45)

    b = silence(0.42)
    add_noise(b, 1.0, swell, lambda x: 220 + 1100 * swell(x))
    save("swing_heavy", b, 0.6)

    b = silence(0.22)
    add_noise(b, 1.0, swell, lambda x: 2600 - 1800 * x)
    save("dash", b, 0.35)

    b = silence(0.55)
    add_thump(b, 190, 65, 1.3, 16)
    add_noise(b, 1.2, burst(26), lambda x: 3200)
    add_bell(b, 392, 0.35, 8)
    save("hit_light", b, 0.8)

    b = silence(0.95)
    add_thump(b, 150, 42, 1.8, 8)
    add_noise(b, 1.6, burst(18), lambda x: 2200 - 1500 * x)
    add_bell(b, 196, 0.45, 5)
    save("hit_heavy", b, 0.95)

    b = silence(0.8)
    add_thump(b, 120, 38, 1.8, 9)
    add_noise(b, 1.4, burst(9), lambda x: 1100 - 800 * x)
    save("ground_slam", b, 0.8)

    b = silence(0.4)
    add_thump(b, 170, 90, 0.9, 20)
    add_noise(b, 0.8, burst(30), lambda x: 2400)
    add_bell(b, 233, 0.5, 15)
    save("block", b, 0.7)

    b = silence(1.1)
    add_noise(b, 0.8, burst(60), lambda x: 7000)
    add_bell(b, 1175, 0.6, 5)
    add_bell(b, 1760, 0.35, 6)
    save("parry", b, 0.75)

    b = silence(1.3)
    add_noise(b, 1.8, burst(14), lambda x: 5000 - 4000 * x)
    add_thump(b, 210, 50, 1.4, 9)
    add_bell(b, 587, 0.35, 4)
    add_bell(b, 622, 0.30, 4, 0.05)
    save("posture_break", b, 0.9)

    b = silence(3.0)
    add_thump(b, 130, 36, 1.5, 6)
    add_noise(b, 1.2, burst(60), lambda x: 3000)
    add_bell(b, 147, 1.0, 1.5)
    add_bell(b, 294, 0.3, 2.2)
    save("bell_critical", b, 0.98)

    b = silence(0.35)
    add_thump(b, 230, 55, 1.6, 14)
    add_noise(b, 0.9, burst(20), lambda x: 900)
    save("hurt", b, 0.85)

    b = silence(0.16)
    add_bell(b, 1480, 0.8, 22)
    save("enemy_cue", b, 0.45)

    b = silence(0.12)
    add_thump(b, 110, 80, 1.0, 35)
    save("denied", b, 0.5)

    b = silence(2.2)
    add_bell(b, 220, 0.7, 2.0)
    add_bell(b, 208, 0.6, 2.0, 0.12)
    add_noise(b, 0.5, burst(5), lambda x: 1500 - 1200 * x)
    save("death", b, 0.8)


if __name__ == "__main__":
    main()
