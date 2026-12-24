#!/usr/bin/env python3
"""Vortex elite sounds: rising whirlpool channel, spinning drag.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261233)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def channel(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.85)):
        t = i / RATE
        frac = t / 0.85
        # Filtered noise sweeping up, swirl rate rising with it.
        noise = random.uniform(-1, 1)
        alpha = 0.04 + 0.30 * frac
        last = last * (1 - alpha) + noise * alpha
        swirl = 0.55 + 0.45 * math.sin(2 * math.pi * (2 + 7 * frac) * t)
        hum = 0.18 * math.sin(2 * math.pi * (70 + 130 * frac) * t)
        s.append((last * 1.6 * swirl + hum) * (0.30 + 0.70 * frac))
    write(path, s)
def spin(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 1.60)):
        t = i / RATE
        frac = t / 1.60
        noise = random.uniform(-1, 1)
        last = last * 0.72 + noise * 0.28
        swirl = 0.45 + 0.55 * math.sin(2 * math.pi * 5.5 * t)
        env = min(1.0, frac * 6) * (1.0 - 0.55 * frac)
        s.append(last * 1.5 * swirl * env)
    write(path, s)
if __name__ == "__main__":
    channel(os.path.join(ROOT, "sounds", "vortex_channel.wav"))
    spin(os.path.join(ROOT, "sounds", "vortex_spin.wav"))
