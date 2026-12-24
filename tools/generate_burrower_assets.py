#!/usr/bin/env python3
"""Burrower elite sounds: dive rumble, underground shake, eruption.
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


def dive(path):
    # Sinking dirt: low sine sliding down + filtered noise wash.
    s = []
    noise = 0.0
    for i in range(int(RATE * 0.5)):
        t = i / RATE
        env = math.sin(math.pi * t / 0.5)
        noise = noise * 0.82 + random.uniform(-1, 1) * 0.18
        s.append(env * (0.55 * math.sin(2 * math.pi * (150 - 90 * t) * t)
                        + 0.5 * noise))
    write(path, s)


def rumble(path):
    # Final shake: pulsing low thumps that speed up and grow.
    s = []
    noise = 0.0
    for i in range(int(RATE * 0.6)):
        t = i / RATE
        env = 0.35 + 0.65 * t / 0.6
        pulse = 0.5 + 0.5 * math.sin(2 * math.pi * (6 + 14 * t) * t)
        noise = noise * 0.75 + random.uniform(-1, 1) * 0.25
        s.append(env * pulse * (0.6 * math.sin(2 * math.pi * 65 * t)
                                + 0.35 * noise))
    write(path, s)


def emerge(path):
    # Eruption: deep thump + dirt burst decaying.
    s = []
    noise = 0.0
    for i in range(int(RATE * 0.7)):
        t = i / RATE
        noise = noise * 0.6 + random.uniform(-1, 1) * 0.4
        s.append(0.75 * math.exp(-t * 9) * math.sin(2 * math.pi * 55 * t)
                 + 0.55 * math.exp(-t * 7) * noise)
    write(path, s)


if __name__ == "__main__":
    dive(os.path.join(ROOT, "sounds", "burrow_dive.wav"))
    rumble(os.path.join(ROOT, "sounds", "burrow_rumble.wav"))
    emerge(os.path.join(ROOT, "sounds", "burrow_emerge.wav"))
