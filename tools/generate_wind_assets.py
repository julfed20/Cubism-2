#!/usr/bin/env python3
"""Windstorm event assets: sounds/wind_start.wav (rising howl
announcing the wind wave) and sounds/wind_gust.wav (one gust
whoosh under the arrows). Synthesized, no external samples.
Run from the repo root."""
import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, "sounds")
RATE = 22050


def _write(path, samples):
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(
            struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767))
            for s in samples))


def make_gust(path, seconds, seed, peak):
    rng = random.Random(seed)
    samples = []
    low = 0.0
    band = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        frac = t / seconds
        noise = rng.uniform(-1.0, 1.0)
        # Band-passed noise: lowpass minus slower lowpass = howl.
        low += 0.16 * (noise - low)
        band += 0.035 * (noise - band)
        howl = (low - band) * 2.6
        whistle = 0.12 * math.sin(
            2 * math.pi * (620.0 + 380.0 * math.sin(
                2 * math.pi * 0.7 * t)) * t)
        env = math.sin(math.pi * min(frac, 1.0)) ** 1.5
        samples.append((howl + whistle) * env * peak)
    _write(path, samples)


def main():
    make_gust(os.path.join(SOUNDS, "wind_start.wav"), 2.2,
              20261227, 0.85)
    make_gust(os.path.join(SOUNDS, "wind_gust.wav"), 1.6,
              20261228, 0.75)
    print("wind sounds written")


if __name__ == "__main__":
    main()
