#!/usr/bin/env python3
"""Elite shieldbearer assets for Cubism 2 (backlog #2, third elite).

The shield is a painted sprite, not a vector sticker: a chunky wooden
door-shield with steel bands and a gold boss, in the same family as the
weapon/perk art (thick shapes, ink outline, warm cartoon palette,
grain). Three crack stages so frontal fire visibly wears it down
before it breaks: sprites/zombie/shield_0.png (intact), shield_1.png
(cracked), shield_2.png (about to break).

Also synthesizes the two sounds: shield_clank.wav (a blocked bullet)
and shield_break.wav (the shield shatters).

    python3 tools/generate_shieldbearer_assets.py [--preview /tmp/shield.png]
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
WOOD = (176, 124, 78, 255)
WOOD_LIGHT = (205, 156, 102, 255)
WOOD_DARK = (128, 86, 50, 255)
STEEL = (140, 153, 164, 255)
STEEL_LIGHT = (186, 198, 208, 255)
STEEL_DARK = (75, 85, 95, 255)
GOLD = (242, 192, 99, 255)
GOLD_DARK = (169, 111, 40, 255)
CORAL = (222, 91, 77, 255)


def _shield_points(inset=0):
    """Heater-shield silhouette: flat-ish top, sides curving to a point."""
    cx = SIZE // 2
    top = 14 * S + inset
    bottom = 118 * S - inset
    half = 44 * S - inset
    pts = [(cx - half, top + 10 * S), (cx - half + 6 * S, top),
           (cx + half - 6 * S, top), (cx + half, top + 10 * S),
           (cx + half, 62 * S)]
    for i in range(1, 13):
        t = i / 12.0
        x = cx + half * (1.0 - t * t)
        y = 62 * S + (bottom - 62 * S) * t
        pts.append((x, y))
    for i in range(11, 0, -1):
        t = i / 12.0
        x = cx - half * (1.0 - t * t)
        y = 62 * S + (bottom - 62 * S) * t
        pts.append((x, y))
    pts.append((cx - half, 62 * S))
    return pts


def _cracks(draw, stage, rng):
    if stage == 0:
        return
    cx, cy = SIZE // 2, 52 * S
    starts = [(cx - 20 * S, 30 * S), (cx + 24 * S, 44 * S)]
    if stage == 2:
        starts += [(cx - 30 * S, 66 * S), (cx + 10 * S, 26 * S),
                   (cx, 88 * S)]
    for sx, sy in starts:
        x, y = sx, sy
        angle = rng.uniform(0, math.tau)
        for _ in range(7 if stage == 2 else 5):
            step = rng.uniform(6, 11) * S
            angle += rng.uniform(-0.7, 0.7)
            nx, ny = x + math.cos(angle) * step, y + math.sin(angle) * step
            draw.line([x, y, nx, ny], fill=(52, 38, 28, 255),
                      width=3 * S)
            draw.line([x + S, y + S, nx + S, ny + S],
                      fill=(230, 205, 170, 160), width=S)
            x, y = nx, ny


def _shield(stage):
    rng = random.Random(7100 + stage)
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    mask = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(mask).polygon(_shield_points(), fill=255)
    body = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(body)
    cx = SIZE // 2
    # Vertical planks with alternating warm tones + grain streaks.
    plank_w = 18 * S
    tones = [WOOD, WOOD_LIGHT, WOOD, WOOD_DARK, WOOD_LIGHT]
    for i, tone in enumerate(tones):
        x0 = cx - 45 * S + i * plank_w
        d.rectangle([x0, 0, x0 + plank_w, SIZE], fill=tone)
        d.line([x0, 0, x0, SIZE], fill=WOOD_DARK, width=2 * S)
        for _ in range(9):
            gx = x0 + rng.uniform(2, 16) * S
            gy = rng.uniform(16, 100) * S
            d.line([gx, gy, gx + rng.uniform(-2, 2) * S,
                    gy + rng.uniform(8, 20) * S],
                   fill=(140, 96, 58, 110), width=S)
    # Painted coral chevron so the front reads at a glance.
    d.polygon([(cx - 30 * S, 34 * S), (cx, 52 * S), (cx + 30 * S, 34 * S),
               (cx + 30 * S, 46 * S), (cx, 64 * S), (cx - 30 * S, 46 * S)],
              fill=CORAL)
    # Steel bands top and bottom with rivets.
    for band_y in (20 * S, 84 * S):
        d.rectangle([0, band_y, SIZE, band_y + 11 * S], fill=STEEL)
        d.rectangle([0, band_y, SIZE, band_y + 3 * S], fill=STEEL_LIGHT)
        d.line([0, band_y + 11 * S, SIZE, band_y + 11 * S],
               fill=STEEL_DARK, width=2 * S)
        for rx in range(cx - 36 * S, cx + 37 * S, 18 * S):
            d.ellipse([rx - 3 * S, band_y + 2 * S, rx + 3 * S,
                       band_y + 9 * S], fill=STEEL_DARK)
            d.ellipse([rx - 2 * S, band_y + 3 * S, rx + S,
                       band_y + 6 * S], fill=STEEL_LIGHT)
    img.paste(body, (0, 0), mask)
    d = ImageDraw.Draw(img)
    # Steel rim following the silhouette.
    d.line(_shield_points(3 * S) + [_shield_points(3 * S)[0]],
           fill=STEEL, width=6 * S, joint="curve")
    d.line(_shield_points(6 * S) + [_shield_points(6 * S)[0]],
           fill=STEEL_LIGHT, width=2 * S, joint="curve")
    # Gold boss in the centre.
    by = 58 * S
    d.ellipse([cx - 15 * S, by - 15 * S, cx + 15 * S, by + 15 * S],
              fill=GOLD_DARK)
    d.ellipse([cx - 12 * S, by - 12 * S, cx + 12 * S, by + 12 * S],
              fill=GOLD)
    d.ellipse([cx - 8 * S, by - 10 * S, cx + 2 * S, by - S],
              fill=(255, 226, 160, 255))
    # Cracks stay inside the silhouette: draw on their own layer and
    # clip by the shield mask (stage 2 also loses a bite of the edge).
    crack_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    _cracks(ImageDraw.Draw(crack_layer), stage, rng)
    crack_layer.putalpha(Image.composite(
        crack_layer.getchannel("A"),
        Image.new("L", (SIZE, SIZE), 0), mask))
    img.alpha_composite(crack_layer)
    if stage == 2:
        bite = Image.new("L", (SIZE, SIZE), 255)
        ImageDraw.Draw(bite).ellipse(
            [cx - 54 * S, 76 * S, cx - 28 * S, 102 * S], fill=0)
        img.putalpha(Image.composite(
            img.getchannel("A"), Image.new("L", (SIZE, SIZE), 0), bite))
    # Ink outline around the silhouette + grain, then downscale.
    alpha = img.getchannel("A")
    grown = alpha.filter(ImageFilter.MaxFilter(15))
    outline = Image.new("RGBA", (SIZE, SIZE), INK)
    outline.putalpha(grown)
    outline.alpha_composite(img)
    noise = Image.effect_noise((SIZE, SIZE), 22).convert("L")
    grain = Image.merge("RGBA", (noise, noise, noise,
                                 outline.getchannel("A").point(
                                     lambda a: 26 if a else 0)))
    outline.alpha_composite(grain)
    return outline.resize((128, 128), Image.LANCZOS)


def _write_wav(path, samples, rate=44100):
    frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s))))
                       for s in samples)
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(rate)
        wav.writeframes(frames)


def _clank():
    rng = random.Random(99)
    rate, dur = 44100, 0.22
    out = []
    partials = [(1244, 0.50), (1865, 0.34), (2637, 0.26), (3520, 0.16),
                (4978, 0.10)]
    for i in range(int(rate * dur)):
        t = i / rate
        env = math.exp(-t * 26.0)
        s = sum(a * math.sin(math.tau * f * t) for f, a in partials) * env
        s += rng.uniform(-1, 1) * 0.35 * math.exp(-t * 160.0)
        out.append(s * 0.62 * 32767)
    return out


def _break():
    rng = random.Random(7)
    rate, dur = 44100, 0.55
    out = []
    for i in range(int(rate * dur)):
        t = i / rate
        # Wood splinter crackle: noise bursts with falling pitch body.
        crackle = rng.uniform(-1, 1) * (0.8 if rng.random() < 0.25 else 0.25)
        body = math.sin(math.tau * (320 - 380 * t) * t) * 0.45
        clank = math.sin(math.tau * 1560 * t) * 0.30 * math.exp(-t * 18.0)
        env = math.exp(-t * 6.5) * min(1.0, t * 90.0)
        out.append((crackle * 0.55 + body + clank) * env * 0.7 * 32767)
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    os.makedirs(OUT, exist_ok=True)
    stages = [_shield(stage) for stage in range(3)]
    for stage, img in enumerate(stages):
        path = os.path.join(OUT, "shield_%d.png" % stage)
        img.save(path)
        print("wrote", path)
    _write_wav(os.path.join(SOUNDS, "shield_clank.wav"), _clank())
    _write_wav(os.path.join(SOUNDS, "shield_break.wav"), _break())
    print("wrote shield_clank.wav, shield_break.wav")
    if args.preview:
        sheet = Image.new("RGBA", (128 * 3 + 32, 160), (90, 140, 80, 255))
        for i, img in enumerate(stages):
            sheet.alpha_composite(img, (8 + i * 136, 16))
        sheet = sheet.resize((sheet.width * 3, sheet.height * 3),
                             Image.NEAREST)
        sheet.save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
