#!/usr/bin/env python3
"""Shocker elite sounds: crackling channel, lightning nova.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261232)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def channel(path):
    s = []
    for i in range(int(RATE * 0.85)):
        t = i / RATE
        frac = t / 0.85
        # Rising hum with crackle bursts speeding up.
        hum = 0.30 * math.sin(2 * math.pi * (90 + 160 * frac) * t)
        crackle = 0.0
        if random.random() < 0.004 + 0.03 * frac:
            crackle = random.uniform(-0.8, 0.8)
        s.append((hum + crackle) * (0.35 + 0.65 * frac))
    write(path, s)
def nova(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.70)):
        t = i / RATE
        noise = random.uniform(-1, 1)
        last = last * 0.30 + noise * 0.70
        zap = 0.55 * math.exp(-t * 9) * last
        boom = 0.60 * math.exp(-t * 12) * math.sin(2 * math.pi * (140 - 60 * t) * t)
        buzz = 0.16 * math.exp(-t * 5) * math.sin(2 * math.pi * 2400 * t) \
            * (0.5 + 0.5 * math.sin(2 * math.pi * 31 * t))
        s.append(zap + boom + buzz)
    write(path, s)
if __name__ == "__main__":
    channel(os.path.join(ROOT, "sounds", "shocker_channel.wav"))
    nova(os.path.join(ROOT, "sounds", "shocker_nova.wav"))
