#!/usr/bin/env python3
"""Generate Cubism 2's procedural tar-bomb explosion sound.

The sample is original synthesized audio: a short crack, filtered noise,
and a falling low sine thump. It is deterministic so rebuilds do not
change the asset unexpectedly.
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path


SAMPLE_RATE = 44_100
DURATION_SECONDS = 0.9


def main() -> None:
    rng = random.Random(20261223)
    frames = int(SAMPLE_RATE * DURATION_SECONDS)
    samples: list[float] = []
    low_noise = 0.0
    rumble_noise = 0.0
    phase = 0.0

    for index in range(frames):
        t = index / SAMPLE_RATE
        white = rng.uniform(-1.0, 1.0)
        # Two one-pole filters give the blast body without harsh hiss.
        low_noise += 0.16 * (white - low_noise)
        rumble_noise += 0.035 * (white - rumble_noise)

        frequency = 118.0 * math.exp(-3.4 * t) + 34.0
        phase += math.tau * frequency / SAMPLE_RATE
        thump = math.sin(phase) * math.exp(-5.2 * t)
        crack = white * math.exp(-55.0 * t)
        body = low_noise * 2.15 * math.exp(-4.4 * t)
        rumble = rumble_noise * 2.6 * math.exp(-2.7 * t)
        tail = math.sin(math.tau * 46.0 * t) * 0.16 * math.exp(-3.1 * t)
        sample = 0.72 * thump + 0.48 * crack + body + rumble + tail
        # Gentle saturation keeps the peak punchy without clipping.
        samples.append(math.tanh(sample * 1.25))

    peak = max(abs(sample) for sample in samples) or 1.0
    scale = 0.92 / peak
    pcm = b"".join(
        struct.pack("<h", int(max(-1.0, min(1.0, sample * scale)) * 32767))
        for sample in samples
    )
    output = Path(__file__).resolve().parents[1] / "sounds" / "bomb_explosion.wav"
    output.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(output), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(pcm)
    print(f"Wrote {output} ({len(pcm) + 44} bytes)")


if __name__ == "__main__":
    main()
