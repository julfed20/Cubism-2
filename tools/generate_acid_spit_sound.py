#!/usr/bin/env python3
"""Synthesize sounds/acid_spit.wav: a wet descending spit for the
spitter zombie's acid glob. No samples, pure math, reproducible
like the other generated assets."""
import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 44100
DURATION = 0.28


def main() -> None:
    random.seed(20261223)
    frames = int(SAMPLE_RATE * DURATION)
    samples = []
    low = 0.0
    phase = 0.0
    for i in range(frames):
        t = i / frames
        # Fast attack, wet decay.
        envelope = min(1.0, t * 14.0) * (1.0 - t) ** 1.4
        # Descending glug tone: pitch drops as the glob leaves.
        freq = 620.0 - 430.0 * t + 60.0 * math.sin(2.0 * math.pi * 22.0 * t)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        tone = 0.55 * math.sin(phase) + 0.25 * math.sin(2.0 * phase)
        # Sputtering noise through a closing lowpass = liquid spray.
        cutoff = 0.35 - 0.25 * t
        noise = random.uniform(-1.0, 1.0)
        low += cutoff * (noise - low)
        sputter = 0.7 + 0.3 * math.sin(2.0 * math.pi * 47.0 * t)
        value = (tone + low * 1.7 * sputter) * envelope
        samples.append(max(-1.0, min(1.0, value)))
    peak = max(abs(s) for s in samples) or 1.0
    gain = 0.82 / peak
    out = Path(__file__).resolve().parent.parent / "sounds" / "acid_spit.wav"
    with wave.open(str(out), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(b"".join(
            struct.pack("<h", int(s * gain * 32767)) for s in samples))
    print(f"wrote {out} ({frames} frames)")


if __name__ == "__main__":
    main()
