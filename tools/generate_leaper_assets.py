#!/usr/bin/env python3
"""Leaper elite sounds: crouch creak, jump whoosh, landing slam.
Synthesized locally, no external assets."""
import math, os, random, struct, wave
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050
random.seed(20261225)


def write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(
            struct.pack("<h", int(max(-1, min(1, s)) * 32767))
            for s in samples))


def crouch(path):
    # Spring compressing: pitch sag + creak pulses.
    s = []
    for i in range(int(RATE * 0.45)):
        t = i / RATE
        env = 0.3 + 0.7 * t / 0.45
        creak = 0.5 + 0.5 * math.sin(2 * math.pi * 13 * t)
        s.append(env * creak * 0.55
                 * math.sin(2 * math.pi * (240 - 110 * t) * t))
    write(path, s)


def jump(path):
    # Whoosh up: filtered noise swell with rising tone.
    s = []
    noise = 0.0
    for i in range(int(RATE * 0.55)):
        t = i / RATE
        env = math.sin(math.pi * t / 0.55)
        noise = noise * 0.72 + random.uniform(-1, 1) * 0.28
        s.append(env * (0.55 * noise
                        + 0.30 * math.sin(2 * math.pi * (300 + 700 * t) * t)))
    write(path, s)


def land(path):
    # Slam: deep thump + dust burst decaying.
    s = []
    noise = 0.0
    for i in range(int(RATE * 0.7)):
        t = i / RATE
        noise = noise * 0.6 + random.uniform(-1, 1) * 0.4
        s.append(0.8 * math.exp(-t * 8) * math.sin(2 * math.pi * 48 * t)
                 + 0.55 * math.exp(-t * 6) * noise)
    write(path, s)


if __name__ == "__main__":
    crouch(os.path.join(ROOT, "sounds", "leap_crouch.wav"))
    jump(os.path.join(ROOT, "sounds", "leap_jump.wav"))
    land(os.path.join(ROOT, "sounds", "leap_land.wav"))
