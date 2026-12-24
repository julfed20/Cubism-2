#!/usr/bin/env python3
"""Splitter elite assets: sounds/splitter_pop.wav -- a wet cartoon
pop with three quick squeaks as the minis burst out. Synthesized,
no external samples. Run from the repo root."""
import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RATE = 22050


def _write(path: str, samples: list) -> None:
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767))
            for s in samples))


def make_pop(path: str) -> None:
    rng = random.Random(20261226)
    seconds = 0.55
    samples = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        # Wet pop: pitch drops fast, noise splash on top.
        freq = 320.0 * math.exp(-t * 14.0) + 70.0
        pop = 0.85 * math.exp(-t * 22.0) * math.sin(
            2 * math.pi * freq * t)
        splash = rng.uniform(-1.0, 1.0) * 0.30 * math.exp(-t * 30.0)
        # Three mini squeaks, staggered, pitch rising.
        squeak = 0.0
        for k in range(3):
            start = 0.06 + 0.09 * k
            if t >= start:
                lt = t - start
                sf = 700.0 + 260.0 * k + 900.0 * lt
                squeak += 0.22 * math.exp(-lt * 26.0) * math.sin(
                    2 * math.pi * sf * lt)
        samples.append(pop + splash + squeak)
    _write(path, samples)


if __name__ == "__main__":
    make_pop(os.path.join(ROOT, "sounds", "splitter_pop.wav"))
    print("splitter assets written")
