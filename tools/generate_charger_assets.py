#!/usr/bin/env python3
"""Charger elite assets: sounds/charger_snort.wav (pawing snorts
before the charge) and sounds/charger_crash.wav (wall crash thud).
Synthesized, no external samples. Run from the repo root."""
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


def make_snort(path: str) -> None:
    rng = random.Random(20261227)
    seconds = 0.8
    samples = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        # Three pawing snorts, each a noisy low grunt, rising.
        value = 0.0
        for k in range(3):
            start = 0.05 + 0.24 * k
            if start <= t < start + 0.18:
                lt = t - start
                env = math.sin(math.pi * lt / 0.18)
                freq = 95.0 + 35.0 * k
                value += env * (0.55 * math.sin(2 * math.pi * freq * lt)
                                + 0.35 * rng.uniform(-1.0, 1.0))
        samples.append(value)
    _write(path, samples)


def make_crash(path: str) -> None:
    rng = random.Random(20261228)
    seconds = 0.6
    samples = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        thud = 0.9 * math.exp(-t * 16.0) * math.sin(
            2 * math.pi * (70.0 * math.exp(-t * 6.0) + 38.0) * t)
        rubble = rng.uniform(-1.0, 1.0) * 0.45 * math.exp(-t * 11.0)
        samples.append(thud + rubble)
    _write(path, samples)


if __name__ == "__main__":
    make_snort(os.path.join(ROOT, "sounds", "charger_snort.wav"))
    make_crash(os.path.join(ROOT, "sounds", "charger_crash.wav"))
    print("charger assets written")
