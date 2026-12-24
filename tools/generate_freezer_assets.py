#!/usr/bin/env python3
"""Freezer elite sounds: crystalline channel, ice nova, shatter.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261230)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def channel(path):
    s = []
    for i in range(int(RATE * 0.85)):
        t = i / RATE
        frac = t / 0.85
        freq = 900 + 1600 * frac
        tone = 0.30 * math.sin(2 * math.pi * freq * t)
        harm = 0.18 * math.sin(2 * math.pi * freq * 1.5 * t)
        sparkle = 0.12 * math.sin(2 * math.pi * (3200 + 900 * math.sin(t * 40)) * t)
        s.append((tone + harm + sparkle) * (0.35 + 0.65 * frac))
    write(path, s)
def nova(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.65)):
        t = i / RATE
        noise = random.uniform(-1, 1)
        last = last * 0.55 + noise * 0.45
        crack = 1.5 * math.exp(-t * 16) * last
        body = 0.55 * math.exp(-t * 8) * math.sin(2 * math.pi * (420 - 220 * t) * t)
        ring = 0.25 * math.exp(-t * 10) * math.sin(2 * math.pi * 2637 * t)
        s.append(crack + body + ring)
    write(path, s)
def shatter(path):
    s = []
    for i in range(int(RATE * 0.4)):
        t = i / RATE
        shards = 0.0
        for k, f in enumerate((2093, 2637, 3136, 4186)):
            start = 0.03 * k
            if t > start:
                lt = t - start
                shards += 0.22 * math.exp(-lt * 22) * math.sin(2 * math.pi * f * lt)
        s.append(shards + 0.35 * math.exp(-t * 30) * random.uniform(-1, 1))
    write(path, s)
if __name__ == "__main__":
    channel(os.path.join(ROOT, "sounds", "freezer_channel.wav"))
    nova(os.path.join(ROOT, "sounds", "freezer_nova.wav"))
    shatter(os.path.join(ROOT, "sounds", "freezer_shatter.wav"))
