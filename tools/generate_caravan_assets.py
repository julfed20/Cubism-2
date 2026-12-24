#!/usr/bin/env python3
"""Loot caravan assets for Cubism 2 (backlog #2, random match event).

The golden caravan zombie carries a painted loot sack on its back --
chunky shapes, ink outline, warm cartoon palette, grain, same family
as the shield/perk art (sprites/zombie/loot_sack.png). Also synthesizes
caravan_jingle.wav: a short coin arpeggio for the event announcement
and the catch.

    python3 tools/generate_caravan_assets.py [--preview /tmp/sack.png]
"""

import argparse
import math
import os
import random
import struct
import wave

from PIL import Image, ImageDraw, ImageFilter

S = 4
SIZE = 128 * S
ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "sprites", "zombie")
SOUNDS = os.path.join(ROOT, "sounds")

INK = (42, 50, 71, 255)
BURLAP = (196, 154, 92, 255)
BURLAP_LIGHT = (224, 186, 124, 255)
BURLAP_DARK = (146, 106, 58, 255)
ROPE = (120, 82, 44, 255)
GOLD = (242, 192, 99, 255)
GOLD_LIGHT = (255, 224, 150, 255)
GOLD_DARK = (184, 124, 42, 255)
CORAL = (222, 91, 77, 255)
TEAL = (62, 142, 138, 255)


def _coin(draw, cx, cy, r):
    draw.ellipse([cx - r, cy - r, cx + r, cy + r],
                 fill=GOLD, outline=INK, width=3 * S)
    draw.ellipse([cx - r * 0.62, cy - r * 0.62, cx + r * 0.62, cy + r * 0.62],
                 outline=GOLD_DARK, width=2 * S)
    draw.ellipse([cx - r * 0.45, cy - r * 0.55, cx - r * 0.05, cy - r * 0.15],
                 fill=GOLD_LIGHT)


def make_sack():
    rng = random.Random(20261224)
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    cx = SIZE // 2

    # Floppy tied top above the neck.
    draw.polygon([(cx - 20 * S, 38 * S), (cx - 26 * S, 12 * S),
                  (cx - 6 * S, 24 * S), (cx + 2 * S, 8 * S),
                  (cx + 14 * S, 22 * S), (cx + 26 * S, 14 * S),
                  (cx + 20 * S, 38 * S)],
                 fill=BURLAP_DARK, outline=INK, width=4 * S)
    # Belly: a round blob, light upper-left, dark lower-right.
    belly = [cx - 42 * S, 36 * S, cx + 42 * S, 120 * S]
    draw.ellipse(belly, fill=BURLAP, outline=INK, width=5 * S)
    shade = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    sd.ellipse([cx - 36 * S, 42 * S, cx + 4 * S, 94 * S],
               fill=(224, 186, 124, 120))
    sd.ellipse([cx + 2 * S, 74 * S, cx + 44 * S, 124 * S],
               fill=(146, 106, 58, 130))
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).ellipse(
        [belly[0] + 4 * S, belly[1] + 4 * S, belly[2] - 4 * S,
         belly[3] - 4 * S], fill=255)
    shade.putalpha(Image.composite(shade.split()[3],
                                   Image.new("L", (SIZE, SIZE), 0), mask))
    img.alpha_composite(shade)
    draw = ImageDraw.Draw(img)
    # Stitched patch.
    px, py, pw, ph = cx - 30 * S, 76 * S, 26 * S, 22 * S
    draw.rounded_rectangle([px, py, px + pw, py + ph], radius=4 * S,
                           fill=TEAL, outline=INK, width=3 * S)
    for i in range(5):
        x = px + (3 + i * 5) * S
        draw.line([x, py + 2 * S, x, py + 6 * S], fill=GOLD_LIGHT, width=2 * S)
        draw.line([x, py + ph - 6 * S, x, py + ph - 2 * S],
                  fill=GOLD_LIGHT, width=2 * S)
    # Rope tie at the neck with a coral knot.
    draw.rounded_rectangle([cx - 22 * S, 32 * S, cx + 22 * S, 44 * S],
                           radius=5 * S, fill=ROPE, outline=INK, width=3 * S)
    for i in range(6):
        x = cx + (-18 + i * 7) * S
        draw.line([x, 34 * S, x + 4 * S, 42 * S], fill=BURLAP_DARK, width=2 * S)
    draw.ellipse([cx + 12 * S, 30 * S, cx + 28 * S, 46 * S],
                 fill=CORAL, outline=INK, width=3 * S)
    # Coins spilling over the belly: the loot reads at a glance.
    _coin(draw, cx + 16 * S, 62 * S, 13 * S)
    _coin(draw, cx - 4 * S, 84 * S, 15 * S)
    _coin(draw, cx + 24 * S, 92 * S, 11 * S)
    # Grain.
    grain = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grain)
    for _ in range(2600):
        x, y = rng.uniform(0, SIZE), rng.uniform(0, SIZE)
        a = rng.randint(10, 34)
        c = (255, 240, 210, a) if rng.random() < 0.5 else (60, 40, 20, a)
        gd.point((x, y), fill=c)
    alpha = img.split()[3]
    img.paste(grain, (0, 0), Image.composite(
        grain.split()[3], Image.new("L", (SIZE, SIZE), 0), alpha))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    return img.resize((128, 128), Image.LANCZOS)


def make_jingle(path):
    """Coin arpeggio: three bright plinks and a little sparkle tail."""
    rate = 44100
    notes = [(1318.5, 0.00), (1760.0, 0.09), (2637.0, 0.18), (3520.0, 0.30)]
    duration = 0.62
    frames = []
    for i in range(int(rate * duration)):
        t = i / rate
        sample = 0.0
        for freq, start in notes:
            if t >= start:
                lt = t - start
                env = math.exp(-lt * 14.0)
                sample += env * (0.55 * math.sin(2 * math.pi * freq * lt)
                                 + 0.22 * math.sin(2 * math.pi * freq * 2.76 * lt))
        sample = max(-1.0, min(1.0, sample * 0.8))
        frames.append(struct.pack("<h", int(sample * 32767)))
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(rate)
        out.writeframes(b"".join(frames))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(SOUNDS, exist_ok=True)
    sack = make_sack()
    sack.save(os.path.join(OUT, "loot_sack.png"))
    if args.preview:
        sack.resize((512, 512), Image.NEAREST).save(args.preview)
    make_jingle(os.path.join(SOUNDS, "caravan_jingle.wav"))
    print("wrote sprites/zombie/loot_sack.png, sounds/caravan_jingle.wav")


if __name__ == "__main__":
    main()
