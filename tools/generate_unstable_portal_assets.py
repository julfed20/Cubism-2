#!/usr/bin/env python3
"""Unstable-portals event asset: sounds/portal_unstable.wav -- a
warbling magenta crackle, pitch bending up then snapping down.
Synthesized, no external samples. Run from the repo root."""
import math
import os
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOUNDS = os.path.join(ROOT, "sounds")
RATE = 22050


def make_crackle(path: str) -> None:
    seconds = 1.1
    frames = []
    phase = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        progress = t / seconds
        # Pitch sweeps up, wobbles hard, then drops: unstable.
        freq = 420.0 + 900.0 * progress + 260.0 * math.sin(2 * math.pi * 13.0 * t)
        if progress > 0.82:
            freq *= 0.55
        phase += 2 * math.pi * freq / RATE
        env = min(t * 40.0, 1.0) * (1.0 - progress) ** 1.4
        crackle = 0.35 * math.sin(phase * 3.01) * (1.0 if math.sin(2 * math.pi * 31.0 * t) > 0.2 else 0.25)
        sample = env * (0.55 * math.sin(phase) + crackle)
        frames.append(struct.pack("<h", int(max(-1.0, min(1.0, sample)) * 32767)))
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(frames))


if __name__ == "__main__":
    make_crackle(os.path.join(SOUNDS, "portal_unstable.wav"))
    print("wrote sounds/portal_unstable.wav")
