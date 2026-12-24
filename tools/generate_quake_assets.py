#!/usr/bin/env python3
"""Earthquake event assets: sounds/quake_start.wav (deep rolling
rumble announcing the quake wave) and sounds/quake_rumble.wav
(one ground rupture: sub thump + grinding rocks). Synthesized,
no external samples. Run from the repo root."""
import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, "sounds")
RATE = 22050


def _write(path: str, samples: list) -> None:
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767))
            for s in samples))


def make_rupture(path: str) -> None:
    rng = random.Random(20261225)
    seconds = 1.1
    samples = []
    low = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        # Grinding rocks: lowpassed noise with gritty bursts.
        low += 0.06 * (noise - low)
        grind_env = min(t * 14.0, 1.0) * math.exp(-t * 3.2)
        grind = low * 3.2 * grind_env
        grit = noise * 0.35 * math.exp(-t * 9.0)
        # Sub thump as the fissure opens.
        thump = 0.65 * math.exp(-t * 10.0) * math.sin(
            2 * math.pi * 40.0 * t)
        samples.append(grind + grit + thump)
    _write(path, samples)


def make_start(path: str) -> None:
    rng = random.Random(20261226)
    seconds = 2.4
    samples = []
    low = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        low += 0.025 * (noise - low)
        # Two deep swells rolling under the arena.
        swell = (math.exp(-((t - 0.5) ** 2) / 0.14)
                 + 0.9 * math.exp(-((t - 1.5) ** 2) / 0.26))
        wobble = 0.8 + 0.2 * math.sin(2 * math.pi * 1.3 * t)
        samples.append(low * 4.2 * swell * wobble
                       + 0.22 * swell * math.sin(
                           2 * math.pi * 36.0 * t))
    _write(path, samples)


if __name__ == "__main__":
    make_rupture(os.path.join(SOUNDS, "quake_rumble.wav"))
    make_start(os.path.join(SOUNDS, "quake_start.wav"))
    print("quake assets written")
