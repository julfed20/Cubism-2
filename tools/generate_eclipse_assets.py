#!/usr/bin/env python3
"""Eclipse event assets: sounds/eclipse_bell.wav -- two low bell
tolls with a cold shimmer, the "sun goes out" announcement.
Synthesized, no external samples. Run from the repo root."""
import math
import os
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, "sounds")
RATE = 22050


def make_bell(path: str) -> None:
    seconds = 1.8
    frames = []
    tolls = [(0.0, 98.0), (0.55, 73.5)]  # G2, then lower D2
    for i in range(int(RATE * seconds)):
        t = i / RATE
        sample = 0.0
        for start, freq in tolls:
            lt = t - start
            if lt < 0:
                continue
            env = math.exp(-lt * 2.6) * min(lt * 60.0, 1.0)
            sample += env * (
                0.62 * math.sin(2 * math.pi * freq * lt)
                + 0.30 * math.sin(2 * math.pi * freq * 2.02 * lt)
                + 0.16 * math.sin(2 * math.pi * freq * 2.74 * lt)
                + 0.08 * math.sin(2 * math.pi * freq * 4.1 * lt)
            )
        # Cold shimmer above the tolls, fading with the dark.
        sample += 0.05 * math.exp(-t * 1.8) * math.sin(
            2 * math.pi * 1568.0 * t + 3.0 * math.sin(2 * math.pi * 5.0 * t))
        frames.append(struct.pack("<h", int(max(-1.0, min(1.0, sample)) * 32767)))
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(frames))


if __name__ == "__main__":
    make_bell(os.path.join(SOUNDS, "eclipse_bell.wav"))
    print("wrote sounds/eclipse_bell.wav")
