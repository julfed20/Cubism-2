#!/usr/bin/env python3
"""Pre-render the fictional tar-bomb effects as textured sprite sheets.

Play-test feedback (2026-12-23): the tar bomb lagged on the phone. The
explosion, the resin puddle and the blast warning ring were all drawn
with vector draw calls every frame (large translucent circles, arcs and
polygons rebuilt 60x/s, plus 70 CPU particles). They are now baked
offline into textures and played back as plain sprites:

- sprites/effects/tar_bomb_explosion_sheet.png  12 frames, 4x3, 256 px
- sprites/effects/resin_puddle_sheet.png        4 frames, 4x1, 256 px
- sprites/effects/tar_bomb_scorch.png           static crater, 256 px
- sprites/effects/blast_warning_ring.png        static ring, 256 px

Colours match the cartoon palette of the old vector version, so the
game looks the same, just without the per-frame redraw cost. Sparks,
smoke and flying tar droplets are baked into the explosion frames.

Run: python3 tools/generate_tar_bomb_sprites.py [--preview /tmp/bomb.png]
"""

import argparse
import math
import os
import random

from PIL import Image, ImageDraw

FRAME = 256
SS = 2  # supersample, then downscale for smooth cartoon edges
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "sprites", "effects")

OUTLINE = (43, 18, 10, 255)
FIRE_DARK = (173, 55, 34, 255)
FIRE = (217, 103, 48, 255)
FIRE_LIGHT = (220, 167, 66, 255)
CORE = (244, 237, 195, 255)
SMOKE = (52, 48, 54)
TAR = (70, 29, 15, 255)
TAR_LIGHT = (97, 43, 21, 255)
RIM = (218, 118, 57, 255)
BUBBLE = (220, 148, 66, 255)
BUBBLE_LIGHT = (230, 208, 122, 255)


def _canvas() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (FRAME * SS, FRAME * SS), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img, "RGBA")


def _finish(img: Image.Image) -> Image.Image:
    return img.resize((FRAME, FRAME), Image.LANCZOS)


def _circle(d: ImageDraw.ImageDraw, cx: float, cy: float, r: float, fill) -> None:
    d.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS],
              fill=fill)


def _blob_points(rng: random.Random, radius: float, squash: float,
                 count: int = 72, wobble: float = 0.16,
                 phase: float = 0.0) -> list[tuple[float, float]]:
    # Smooth organic outline: a few sine harmonics, not per-point spikes,
    # so puddles and craters read as liquid/ground, not as rocks.
    harmonics = [(k, rng.uniform(0.35, 1.0), rng.uniform(0, math.tau))
                 for k in (2, 3, 5)]
    points = []
    for i in range(count):
        angle = phase + math.tau * i / count
        wave = sum(amp * math.sin(k * angle + ph) for k, amp, ph in harmonics)
        r = radius * (1.0 + wobble * 0.45 * wave)
        points.append((128 + math.cos(angle) * r,
                       128 + math.sin(angle) * r * squash))
    return points


def _polygon(d: ImageDraw.ImageDraw, points, fill) -> None:
    d.polygon([(x * SS, y * SS) for x, y in points], fill=fill)


# ---------------------------------------------------------------- explosion

_LOBES = [(0.3, 0.55, 0.5), (1.05, 0.44, 0.4), (1.72, 0.58, 0.47),
          (2.4, 0.47, 0.42), (3.12, 0.56, 0.5), (3.8, 0.43, 0.38),
          (4.5, 0.57, 0.46), (5.2, 0.46, 0.41), (5.85, 0.53, 0.45)]
_SPARKS = [(math.tau * i / 16 + 0.17 + (i % 3) * 0.09,
            0.78 + ((i * 37) % 5) * 0.11) for i in range(16)]
_DROPS = [(math.tau * i / 9 + 0.45 + (i % 3) * 0.14,
           0.92 + ((i * 53) % 4) * 0.13) for i in range(9)]
_PUFFS = [(-0.42, -0.1, 0.9), (0.05, -0.3, 1.15), (0.45, -0.05, 0.85),
          (-0.2, 0.18, 0.75), (0.28, 0.22, 0.8), (0.0, 0.02, 1.0)]


def explosion_frame(index: int, total: int = 12) -> Image.Image:
    t = index / (total - 1)
    img, d = _canvas()

    # Smoke rises behind the fireball and takes over at the end.
    if t > 0.18:
        smoke_t = min(1.0, (t - 0.18) / 0.82)
        for px, py, ps in _PUFFS:
            cx = 128 + px * 92 * (0.4 + smoke_t * 0.7)
            cy = 128 + py * 80 - smoke_t * 46
            r = (20 + smoke_t * 30) * ps
            alpha = int(185 * smoke_t * (1.0 - smoke_t * 0.35))
            _circle(d, cx, cy, r, SMOKE + (alpha,))
            _circle(d, cx - r * 0.3, cy - r * 0.3, r * 0.62,
                    (84, 78, 86, int(alpha * 0.7)))

    # Shockwave ring racing out to the exact blast edge, then gone.
    if t < 0.45:
        ring_t = t / 0.45
        ring_r = 82 + ring_t * 36
        alpha = int(215 * (1.0 - ring_t))
        box = [(128 - ring_r) * SS, (128 - ring_r) * SS,
               (128 + ring_r) * SS, (128 + ring_r) * SS]
        d.arc(box, 0, 360, fill=(218, 121, 57, alpha), width=6 * SS)
        box2 = [(128 - ring_r * 0.88) * SS, (128 - ring_r * 0.88) * SS,
                (128 + ring_r * 0.88) * SS, (128 + ring_r * 0.88) * SS]
        d.arc(box2, 0, 360, fill=(244, 237, 195, int(alpha * 0.65)),
              width=3 * SS)

    # Fireball: dark lobes, orange lobes, amber heart, cream core.
    grow = 1.0 - (1.0 - min(1.0, t / 0.34)) ** 3
    shrink = 1.0 - 0.42 * max(0.0, (t - 0.52) / 0.48)
    fire_r = 116 * (0.4 + 0.6 * grow) * shrink
    fire_alpha = 255 if t < 0.78 else int(255 * (1.0 - (t - 0.78) / 0.22))
    cool = max(0.0, (t - 0.5) / 0.5)  # fire cools into dark smoke-brown
    def cooled(color):
        dark = (74, 52, 44)
        return tuple(int(color[i] + (dark[i] - color[i]) * cool * 0.85)
                     for i in range(3)) + (fire_alpha,)
    if fire_alpha > 0:
        for angle, dist, size in _LOBES:
            a = angle + t * 0.4
            cx = 128 + math.cos(a) * fire_r * dist
            cy = 128 + math.sin(a) * fire_r * dist * 0.9
            _circle(d, cx, cy, fire_r * size + 3, OUTLINE[:3] + (fire_alpha,))
        _circle(d, 128, 128, fire_r * 0.78 + 3, OUTLINE[:3] + (fire_alpha,))
        for angle, dist, size in _LOBES:
            a = angle + t * 0.4
            cx = 128 + math.cos(a) * fire_r * dist
            cy = 128 + math.sin(a) * fire_r * dist * 0.9
            _circle(d, cx, cy, fire_r * size, cooled(FIRE_DARK))
        _circle(d, 128, 128, fire_r * 0.78, cooled(FIRE_DARK))
        for angle, dist, size in _LOBES:
            a = angle + t * 0.4 + 0.22
            cx = 128 + math.cos(a) * fire_r * dist * 0.78
            cy = 128 + math.sin(a) * fire_r * dist * 0.7
            _circle(d, cx, cy, fire_r * size * 0.72, cooled(FIRE))
        _circle(d, 128, 128, fire_r * 0.56, cooled(FIRE))
        _circle(d, 128, 124, fire_r * 0.4, cooled(FIRE_LIGHT))
        if t < 0.55:
            _circle(d, 128, 122, fire_r * 0.24 * (1.0 - t),
                    CORE[:3] + (fire_alpha,))


    # Baked sparks flying out, cooling as they go.
    if 0.12 < t < 0.8:
        spark_t = (t - 0.12) / 0.68
        for angle, speed in _SPARKS:
            dist = (58 + spark_t * 62) * speed
            x = 128 + math.cos(angle) * dist
            y = 128 + math.sin(angle) * dist * 0.92 + spark_t * spark_t * 26
            tail = 11 * (1.0 - spark_t) + 4
            alpha = int(255 * (1.0 - spark_t))
            color = (255, 236, 170, alpha) if spark_t < 0.5 else (232, 126, 54, alpha)
            d.line([(x - math.cos(angle) * tail) * SS,
                    (y - math.sin(angle) * tail) * SS, x * SS, y * SS],
                   fill=color, width=4 * SS)

    # Flying tar droplets: this bomb splatters sticky resin, not shrapnel.
    if 0.22 < t < 0.92:
        drop_t = (t - 0.22) / 0.7
        for drop_index, (angle, speed) in enumerate(_DROPS):
            dist = (76 + drop_t * 46) * speed
            x = 128 + math.cos(angle) * dist
            y = 128 + math.sin(angle) * dist * 0.9 + drop_t * drop_t * 38
            r = (5.5 + (drop_index % 3) * 1.8) * (1.0 - drop_t * 0.35)
            alpha = int(255 * (1.0 - max(0.0, drop_t - 0.7) / 0.3))
            _circle(d, x, y, r, TAR[:3] + (alpha,))
            _circle(d, x - r * 0.3, y - r * 0.3, r * 0.36,
                    RIM[:3] + (alpha,))

    return _finish(img)


# ------------------------------------------------------------------- puddle

def resin_frame(index: int, total: int = 4) -> Image.Image:
    img, d = _canvas()
    rng = random.Random(7101)
    base = _blob_points(rng, 104, 0.88, wobble=0.15)
    phase = math.tau * index / total
    blob = [(128 + (x - 128) * (1.0 + 0.012 * math.sin(phase + i)),
             128 + (y - 128) * (1.0 + 0.012 * math.cos(phase + i)))
            for i, (x, y) in enumerate(base)]
    _polygon(d, [(x, y + 7) for x, y in blob], (10, 5, 3, 84))
    _polygon(d, blob, TAR[:3] + (228,))
    inner = [(128 + (x - 128) * 0.74, 128 + (y - 128) * 0.74) for x, y in blob]
    _polygon(d, inner, (112, 54, 26, 190))
    rim = [(x * SS, y * SS) for x, y in blob] + [(blob[0][0] * SS, blob[0][1] * SS)]
    d.line(rim, fill=RIM[:3] + (205,), width=3 * SS, joint="curve")
    # Glossy streak so the puddle reads as wet resin.
    d.arc([(58) * SS, (66) * SS, (198) * SS, (176) * SS], 195, 300,
          fill=(255, 214, 150, 90), width=7 * SS)
    bubbles = [(-46, -18, 6), (30, -34, 4.5), (52, 16, 7), (-18, 30, 5),
               (8, 2, 3.6), (-62, 22, 4), (70, -12, 3.4), (-30, -44, 3.2),
               (18, 44, 4.2)]
    for i, (bx, by, br) in enumerate(bubbles):
        grow = 0.78 + 0.3 * (0.5 + 0.5 * math.sin(phase + i * 1.7))
        r = br * grow
        _circle(d, 128 + bx, 128 + by * 0.88, r, BUBBLE[:3] + (190,))
        _circle(d, 128 + bx - r * 0.3, 128 + by * 0.88 - r * 0.3, r * 0.36,
                BUBBLE_LIGHT[:3] + (215,))
    return _finish(img)


# ------------------------------------------------------------------- scorch

def scorch() -> Image.Image:
    img, d = _canvas()
    rng = random.Random(4242)
    for radius, color in [(108, (38, 28, 16, 105)), (86, (28, 18, 12, 175)),
                          (58, (14, 10, 8, 215))]:
        _polygon(d, _blob_points(rng, radius, 0.82), color)
    for _ in range(11):
        angle = rng.uniform(0, math.tau)
        length = rng.uniform(58, 96)
        points = []
        for step in range(5):
            ratio = 0.34 + 0.66 * step / 4
            a = angle + rng.uniform(-0.14, 0.14) * ratio
            points.append((128 + math.cos(a) * length * ratio,
                           128 + math.sin(a) * length * ratio * 0.82))
        d.line([(x * SS, y * SS) for x, y in points],
               fill=(13, 6, 3, 95), width=2 * SS, joint="curve")
    for _ in range(26):
        angle = rng.uniform(0, math.tau)
        dist = 108 * math.sqrt(rng.random())
        x = 128 + math.cos(angle) * dist
        y = 128 + math.sin(angle) * dist * 0.82
        r = rng.uniform(2.2, 5.6)
        _circle(d, x + 1.5, y + 2, r, (5, 4, 3, 110))
        _circle(d, x, y, r * 0.78, (55, 40, 32, 205))
    for _ in range(9):
        angle = rng.uniform(0, math.tau)
        dist = 62 * math.sqrt(rng.random())
        _circle(d, 128 + math.cos(angle) * dist,
                128 + math.sin(angle) * dist * 0.82, 2.2,
                (217, 103, 48, 120))
    return _finish(img)


# -------------------------------------------------------------- warning ring

def warning_ring() -> Image.Image:
    img, d = _canvas()
    ring_r = 114
    _circle(d, 128, 128, ring_r, (217, 89, 48, 62))
    # Dashed boundary at the exact damage radius (r=114 in the texture).
    for i in range(22):
        if i % 2 == 1:
            continue
        start = 360.0 * i / 22
        end = 360.0 * (i + 1) / 22
        box = [(128 - ring_r) * SS, (128 - ring_r) * SS,
               (128 + ring_r) * SS, (128 + ring_r) * SS]
        d.arc(box, start, end, fill=(42, 16, 9, 205), width=11 * SS)
        d.arc(box, start, end, fill=(218, 129, 57, 245), width=7 * SS)
    resin_r = ring_r * 0.78
    box = [(128 - resin_r) * SS, (128 - resin_r) * SS,
           (128 + resin_r) * SS, (128 + resin_r) * SS]
    d.arc(box, 0, 360, fill=(225, 191, 91, 150), width=3 * SS)
    # Centre crosshair.
    for width, color in [(7, (42, 16, 9, 200)), (4, (232, 215, 130, 245))]:
        d.line([(128 - 15) * SS, 128 * SS, (128 + 15) * SS, 128 * SS],
               fill=color, width=width * SS)
        d.line([128 * SS, (128 - 15) * SS, 128 * SS, (128 + 15) * SS],
               fill=color, width=width * SS)
    return _finish(img)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    os.makedirs(OUT_DIR, exist_ok=True)

    explosion = Image.new("RGBA", (FRAME * 4, FRAME * 3), (0, 0, 0, 0))
    for i in range(12):
        explosion.paste(explosion_frame(i), ((i % 4) * FRAME, (i // 4) * FRAME))
    explosion.save(os.path.join(OUT_DIR, "tar_bomb_explosion_sheet.png"))

    puddle = Image.new("RGBA", (FRAME * 4, FRAME), (0, 0, 0, 0))
    for i in range(4):
        puddle.paste(resin_frame(i), (i * FRAME, 0))
    puddle.save(os.path.join(OUT_DIR, "resin_puddle_sheet.png"))

    scorch().save(os.path.join(OUT_DIR, "tar_bomb_scorch.png"))
    warning_ring().save(os.path.join(OUT_DIR, "blast_warning_ring.png"))
    print("tar bomb textures written to", os.path.normpath(OUT_DIR))

    if args.preview:
        preview = Image.new("RGBA", (FRAME * 4, FRAME * 5), (96, 140, 74, 255))
        preview.alpha_composite(explosion, (0, 0))
        preview.alpha_composite(puddle, (0, FRAME * 3))
        preview.alpha_composite(scorch(), (0, FRAME * 4))
        preview.alpha_composite(resin_frame(0), (FRAME, FRAME * 4))
        preview.alpha_composite(warning_ring(), (FRAME * 2, FRAME * 4))
        preview.convert("RGB").save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
