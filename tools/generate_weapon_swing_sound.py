#!/usr/bin/env python3
"""Synthesize sounds/weapon_swing.wav: a short filtered-noise whoosh
for swinging an empty gun (pistol-whip / buttstock arc). No samples,
pure math, so it is reproducible like the other generated assets."""
import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100
DURATION = 0.22


def main() -> None:
    random.seed(20261223)
    frames = int(SAMPLE_RATE * DURATION)
    samples = []
    low = 0.0
    for i in range(frames):
        t = i / frames
        # Envelope peaks just past the middle, like air pushed by the arc.
        envelope = math.sin(math.pi * min(1.0, t * 1.08)) ** 1.6
        # Sweeping one-pole lowpass: brighter as the gun accelerates.
        cutoff = 0.04 + 0.30 * math.sin(math.pi * t)
        noise = random.uniform(-1.0, 1.0)
        low += cutoff * (noise - low)
        # A faint descending body tone under the noise = heavy object.
        tone = 0.18 * math.sin(2.0 * math.pi * (320.0 - 180.0 * t) * i / SAMPLE_RATE)
        value = (low * 2.4 + tone) * envelope
        samples.append(max(-1.0, min(1.0, value)))
    # Normalize to a safe peak.
    peak = max(abs(s) for s in samples) or 1.0
    gain = 0.82 / peak
    out = Path(__file__).resolve().parent.parent / "sounds" / "weapon_swing.wav"
    with wave.open(str(out), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(b"".join(
            struct.pack("<h", int(s * gain * 32767)) for s in samples))
    print(f"wrote {out} ({frames} frames)")


if __name__ == "__main__":
    main()
