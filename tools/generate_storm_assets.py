#!/usr/bin/env python3
"""Storm event assets: sounds/thunder_strike.wav (sharp crack into a
rolling rumble, one per lightning strike), sounds/storm_start.wav
(distant rolling thunder announcing the storm wave) and
sprites/effects/rain_streak.png (rain particle streak). Synthesized,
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


def make_strike(path: str) -> None:
    rng = random.Random(20261224)
    seconds = 1.6
    samples = []
    low = 0.0  # one-pole lowpass state for the rumble body
    for i in range(int(RATE * seconds)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        # Crack: bright noise burst, gone in ~90 ms.
        crack = noise * math.exp(-t * 38.0) * 0.95
        # Rumble: lowpassed noise swelling then rolling off, with a
        # slow amplitude wobble so it feels like distant thunder.
        low += 0.045 * (noise - low)
        rumble_env = min(t * 9.0, 1.0) * math.exp(-t * 2.1)
        wobble = 0.75 + 0.25 * math.sin(2 * math.pi * 2.3 * t)
        rumble = low * 3.4 * rumble_env * wobble
        # Sub thump under the crack.
        thump = 0.5 * math.exp(-t * 16.0) * math.sin(2 * math.pi * 52.0 * t)
        samples.append(crack + rumble + thump)
    _write(path, samples)


def make_start(path: str) -> None:
    rng = random.Random(20261225)
    seconds = 2.6
    samples = []
    low = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        low += 0.03 * (noise - low)
        # Two rolling swells: the storm arriving over the map.
        swell = (math.exp(-((t - 0.55) ** 2) / 0.16)
                 + 0.8 * math.exp(-((t - 1.55) ** 2) / 0.30))
        wobble = 0.8 + 0.2 * math.sin(2 * math.pi * 1.7 * t + 1.0)
        samples.append(low * 3.8 * swell * wobble
                       + 0.18 * swell * math.sin(2 * math.pi * 44.0 * t))
    _write(path, samples)


def make_rain_streak(path: str) -> None:
    """sprites/effects/rain_streak.png -- one soft vertical streak,
    alpha fading at both ends, for the storm rain particles."""
    import zlib
    width, height = 6, 42
    rows = []
    for y in range(height):
        v = y / (height - 1)
        alpha = int(255 * (1.0 - abs(v - 0.5) * 2.0) ** 1.5)
        row = b"\x00"
        for x in range(width):
            u = abs(x - (width - 1) / 2.0) / ((width - 1) / 2.0)
            a = int(alpha * max(0.0, 1.0 - u * u))
            row += bytes((190, 215, 255, a))
        rows.append(row)
    raw = b"".join(rows)

    def chunk(tag: bytes, data: bytes) -> bytes:
        body = tag + data
        return (struct.pack(">I", len(data)) + body
                + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF))

    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height,
                                        8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw))
           + chunk(b"IEND", b""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as out:
        out.write(png)


if __name__ == "__main__":
    make_strike(os.path.join(SOUNDS, "thunder_strike.wav"))
    make_start(os.path.join(SOUNDS, "storm_start.wav"))
    make_rain_streak(os.path.join(
        ROOT, "sprites", "effects", "rain_streak.png"))
    print("storm assets written")
