#!/usr/bin/env python3
"""Planter elite sounds: plant thud+beep, fuse beep, boom.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261229)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def plant(path):
    s = []
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        thud = 0.7 * math.exp(-t * 22) * math.sin(2 * math.pi * (120 - 60 * t) * t)
        beep = 0.0
        if t > 0.22:
            lt = t - 0.22
            beep = 0.35 * math.exp(-lt * 14) * math.sin(2 * math.pi * 1568 * lt)
        s.append(thud + beep)
    write(path, s)
def fuse(path):
    s = []
    for i in range(int(RATE * 0.12)):
        t = i / RATE
        s.append(0.4 * math.exp(-t * 30) * math.sin(2 * math.pi * 2093 * t))
    write(path, s)
def boom(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.7)):
        t = i / RATE
        noise = random.uniform(-1, 1)
        last = last * 0.82 + noise * 0.18
        body = 0.8 * math.exp(-t * 7) * math.sin(2 * math.pi * (90 - 45 * t) * t)
        crack = 1.6 * math.exp(-t * 26) * last
        s.append(body + crack)
    write(path, s)
if __name__ == "__main__":
    plant(os.path.join(ROOT, "sounds", "planter_plant.wav"))
    fuse(os.path.join(ROOT, "sounds", "planter_fuse.wav"))
    boom(os.path.join(ROOT, "sounds", "planter_boom.wav"))
