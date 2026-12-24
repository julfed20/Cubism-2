#!/usr/bin/env python3
"""Lobber elite sounds: gurgling channel, mortar spit, acid splash.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261231)
def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
def channel(path):
    s = []
    for i in range(int(RATE * 0.80)):
        t = i / RATE
        frac = t / 0.80
        # Wet gurgle: low wobbling tone, bubbles speeding up.
        freq = 140 + 260 * frac
        wobble = 1.0 + 0.35 * math.sin(2 * math.pi * (6 + 14 * frac) * t)
        tone = 0.42 * math.sin(2 * math.pi * freq * wobble * t)
        bubble = 0.20 * math.sin(2 * math.pi * (500 + 900 * frac) * t) \
            * max(0.0, math.sin(2 * math.pi * (9 + 18 * frac) * t))
        s.append((tone + bubble) * (0.35 + 0.65 * frac))
    write(path, s)
def spit(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        noise = random.uniform(-1, 1)
        last = last * 0.72 + noise * 0.28
        thump = 0.65 * math.exp(-t * 14) * math.sin(2 * math.pi * (180 - 90 * t) * t)
        whoosh = 0.40 * math.exp(-t * 6) * last
        s.append(thump + whoosh)
    write(path, s)
def splash(path):
    s = []
    last = 0.0
    for i in range(int(RATE * 0.70)):
        t = i / RATE
        noise = random.uniform(-1, 1)
        last = last * 0.35 + noise * 0.65
        sizzle = 0.38 * math.exp(-t * 4.5) * last
        plop = 0.55 * math.exp(-t * 18) * math.sin(2 * math.pi * (320 - 200 * t) * t)
        fizz = 0.14 * math.exp(-t * 3) * math.sin(2 * math.pi * 3400 * t) \
            * (0.5 + 0.5 * math.sin(2 * math.pi * 23 * t))
        s.append(sizzle + plop + fizz)
    write(path, s)
if __name__ == "__main__":
    channel(os.path.join(ROOT, "sounds", "lobber_channel.wav"))
    spit(os.path.join(ROOT, "sounds", "lobber_spit.wav"))
    splash(os.path.join(ROOT, "sounds", "lobber_splash.wav"))
