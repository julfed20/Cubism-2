#!/usr/bin/env python3
"""Paint the water tile variants into sprites/island_tiles.png in place.

ROOTRING retexture left a big white lily flower on the sparkle tile
(4,0): it repeated on every sparkle cell of the sea and lake, and the
deep tile (3,0) was one texture across the whole ocean (owner-visible
motif repetition, 2026-12-25).  This script repaints ONLY five water
tiles and touches nothing else in the atlas:

  (4,0) sparkle      -- clean water with bright glints, flower gone
                        (lilies live in the lake only, see below)
  (4,8) deep glint   -- clean deep water, 3 soft glints
  (5,8) deep ripple  -- wavy ripple strokes with soft shadow
  (6,8) lily pads    -- two volume-shaded pads, notch + veins
  (7,8) lily flower  -- one pad + pink flower, warm yellow heart

The existing (6,0) lily stays as the third lake variant.  Shallow
(5,0), the shore row 1 and foam (3,6) are NOT repainted.  Atlas size
does not change.  Do NOT run generate_nature_tiles.py or
rootring_retexture_atlas.py to "refresh" this: both repaint the whole
atlas and would erase the ROOTRING retexture (and these variants).

Each variant's base is a quilt of clean-water patches sampled from
the deep tile (3,0) itself (windows that are >= 92% water pixels,
feather-crossfaded, some mirrored), so palette and grain match the
existing water and tile edges stay water-to-water -- a plain rolled
crop would carry deep's own pad/petal motif into every variant.  Motifs are
drawn at 4x and downscaled, kept >= 6 px from tile edges, with NO
black outline (owner order 2026-12-25: volume reads by shadow/glint).
Deterministic: fixed offsets/positions, seeded rng for speckle.

Placement lives in tools/build_island_map.gd (sea/lake hash choice
with neighbour anti-repeat); winter twins come from
tools/generate_winter_tiles.py --atlases-only (water_variant_tiles).

Run from the repo root:  python3 tools/generate_water_variants.py
"""
from __future__ import annotations

import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ATLAS = os.path.join(ROOT, "sprites", "island_tiles.png")
TILE = 50
SS = 4  # supersampling for motif drawing


def _mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def _is_water(r, g, b):
    """Pond-water pixel (teal), excluding pad green and petal pink."""
    return (b > r + 6 and b >= g - 30 and g < 150
            and not (g > b + 18) and r < 130)


def _water_windows(deep: Image.Image, size=16):
    """Top-left corners of near-pure water windows inside deep."""
    px = deep.convert("RGB").load()
    windows = []
    for y in range(TILE - size + 1):
        for x in range(TILE - size + 1):
            water = sum(1 for dy in range(size) for dx in range(size)
                        if _is_water(*px[x + dx, y + dy]))
            if water >= 0.92 * size * size:
                windows.append((x, y))
    return windows


def _quilt_base(deep: Image.Image, windows, rng) -> Image.Image:
    """50x50 clean water quilted from deep's own water patches.

    Patches overlap with feathered edges; a whisper of top-light
    gradient keeps the variants in the same light as deep (whose
    top edge is paler) without recreating its gradient grid.
    """
    size = 16
    feather = Image.new("L", (size, size), 0)
    fp = feather.load()
    for y in range(size):
        for x in range(size):
            edge = min(x, y, size - 1 - x, size - 1 - y)
            fp[x, y] = int(255 * min(1.0, (edge + 1) / 6.0))
    canvas = Image.new("RGBA", (TILE, TILE), (52, 92, 86, 255))
    step = 11
    for gy in range(-3, TILE, step):
        for gx in range(-3, TILE, step):
            wx, wy = windows[rng.randrange(len(windows))]
            patch = deep.crop((wx, wy, wx + size, wy + size))
            if rng.random() < 0.5:
                patch = patch.transpose(Image.FLIP_LEFT_RIGHT)
            if rng.random() < 0.3:
                patch = patch.transpose(Image.FLIP_TOP_BOTTOM)
            canvas.paste(patch, (gx, gy), feather)
    canvas = canvas.filter(ImageFilter.GaussianBlur(0.7))
    # Top-light whisper + fine grain so the quilt never reads flat.
    overlay, d = _overlay()
    _blotch(overlay, 25, 4, 30, 12, (168, 216, 198), 22)
    _blotch(overlay, 25, 48, 30, 12, (24, 62, 66), 20)
    _speckle(d, rng, 90, (210, 240, 228), 40)
    _speckle(d, rng, 70, (26, 66, 64), 40)
    return _finish(canvas, overlay)


def _grade(img: Image.Image, add, mul=1.0) -> Image.Image:
    px = img.load()
    for y in range(TILE):
        for x in range(TILE):
            r, g, b, a = px[x, y]
            px[x, y] = tuple(
                max(0, min(255, int(round(c * mul + add[i]))))
                for i, c in enumerate((r, g, b))) + (a,)
    return img


def _overlay() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (TILE * SS, TILE * SS), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img, "RGBA")


def _ell(d, cx, cy, rx, ry, fill):
    d.ellipse([(cx - rx) * SS, (cy - ry) * SS,
               (cx + rx) * SS, (cy + ry) * SS], fill=fill)


def _line(d, pts, fill, width=1.0):
    d.line([(x * SS, y * SS) for x, y in pts], fill=fill,
           width=max(1, round(width * SS)), joint="curve")
    for x, y in (pts[0], pts[-1]):  # round caps
        _ell(d, x, y, width / 2, width / 2, fill)


def _finish(base: Image.Image, overlay: Image.Image) -> Image.Image:
    small = overlay.resize((TILE, TILE), Image.LANCZOS)
    return Image.alpha_composite(base, small)


def _blotch(overlay: Image.Image, cx, cy, rx, ry, colour, alpha):
    """Soft tonal patch so each variant's water body differs."""
    blotch = Image.new("RGBA", overlay.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(blotch, "RGBA")
    _ell(bd, cx, cy, rx, ry, colour + (alpha,))
    blotch = blotch.filter(ImageFilter.GaussianBlur(3.0 * SS))
    overlay.alpha_composite(blotch)


def _glint(d, cx, cy, r, strength=1.0):
    """Soft sun glint: glow, bright core, tiny 4-point sparkle."""
    _ell(d, cx, cy, r * 1.5, r * 0.62,
         (196, 238, 226, int(44 * strength)))
    _ell(d, cx, cy, r, r * 0.40,
         (222, 246, 236, int(78 * strength)))
    _ell(d, cx - r * 0.18, cy - r * 0.10, r * 0.52, r * 0.20,
         (255, 255, 250, int(122 * strength)))
    s = r * 0.68
    star = [(cx, cy - s), (cx + s * 0.16, cy - s * 0.16),
            (cx + s, cy), (cx + s * 0.16, cy + s * 0.16),
            (cx, cy + s), (cx - s * 0.16, cy + s * 0.16),
            (cx - s, cy), (cx - s * 0.16, cy - s * 0.16)]
    d.polygon([(x * SS, y * SS) for x, y in star],
              fill=(255, 255, 246, int(105 * strength)))


def _ripple(d, x0, x1, y, amp=1.1, phase=0.0):
    """One wavy ripple stroke: shadow below, light crest on top."""
    pts = []
    steps = 24
    for i in range(steps + 1):
        t = i / steps
        pts.append((x0 + (x1 - x0) * t,
                    y + amp * math.sin(phase + t * math.pi * 2.2)))
    _line(d, [(x, yy + 1.5) for x, yy in pts], (24, 62, 58, 70), 1.4)
    _line(d, pts, (146, 202, 188, 108), 1.0)
    _line(d, [(x, yy - 0.7) for x, yy in pts],
          (232, 248, 240, 88), 0.65)


def _pad(overlay: Image.Image, cx, cy, r, notch_deg, rng):
    """Volume lily pad: dark underside, lit top, veins, notch cut.

    Drawn on its own layer so the notch wedge can be erased to
    transparent, revealing the water (and the soft shadow) below.
    No outline: the rim reads by the dark underside band.
    """
    d = ImageDraw.Draw(overlay, "RGBA")
    # Soft shadow on the water, offset down-right.
    _ell(d, cx + 1.6, cy + 2.2, r * 1.02, r * 0.88, (18, 52, 50, 110))
    layer = Image.new("RGBA", overlay.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer, "RGBA")
    dark = (30, 72, 40)
    mid = (56, 106, 52)
    lite = (90, 138, 70)
    warm = (118, 162, 86)
    _ell(ld, cx, cy + r * 0.07, r, r * 0.86, dark + (255,))  # underside
    steps = 16
    for i in range(steps, -1, -1):
        t = i / steps  # 1 = rim, 0 = lit core toward top-left
        col = _mix(lite, mid, t * t) if t > 0.4 else \
            _mix(warm, lite, t / 0.4)
        _ell(ld, cx - r * 0.16 * (1 - t), cy - r * 0.20 * (1 - t),
             r * (0.30 + 0.68 * t), r * 0.86 * (0.30 + 0.68 * t),
             col + (255,))
    # Veins fanning from the pad centre, darker with a light twin.
    for k in range(7):
        ang = math.radians(k * 51 + rng.uniform(-9, 9))
        ex = cx + r * 0.88 * math.cos(ang)
        ey = cy + r * 0.76 * math.sin(ang)
        _line(ld, [(cx, cy), (ex, ey)], (40, 92, 46, 58), 0.6)
        _line(ld, [(cx - 0.5, cy - 0.5), (ex - 0.5, ey - 0.5)],
              (150, 196, 118, 75), 0.45)
    _ell(ld, cx - r * 0.10, cy - r * 0.12, r * 0.16, r * 0.13,
         (172, 206, 132, 180))  # centre knob highlight
    # Rim light along the top-left edge.
    ld.arc([(cx - r * 0.97) * SS, (cy - r * 0.84) * SS,
            (cx + r * 0.97) * SS, (cy + r * 0.84) * SS],
           start=150, end=320, fill=(184, 220, 150, 165),
           width=max(1, round(1.1 * SS)))
    # Notch: wedge from centre to rim, erased.
    a0 = math.radians(notch_deg - 17)
    a1 = math.radians(notch_deg + 17)
    wedge = [(cx * SS, cy * SS)]
    for i in range(9):
        ang = a0 + (a1 - a0) * i / 8
        wedge.append(((cx + r * 1.15 * math.cos(ang)) * SS,
                      (cy + r * 1.0 * math.sin(ang)) * SS))
    ld.polygon(wedge, fill=(0, 0, 0, 0))
    overlay.alpha_composite(layer)


def _petal(d, cx, cy, angle_deg, length, width, colour):
    """Teardrop petal from (cx, cy) pointing along angle_deg."""
    ang = math.radians(angle_deg)
    ux, uy = math.cos(ang), math.sin(ang)
    vx, vy = -uy, ux
    left, right = [], []
    for i in range(13):
        t = i / 12
        w = width * (math.sin(math.pi * t) ** 0.55) * (1.0 - 0.18 * t)
        bend = length * 0.10 * t * t  # slight upward curl
        px = cx + ux * length * t - vx * bend * 0.3
        py = cy + uy * length * t - vy * bend * 0.3 - bend * 0.35
        left.append(((px + vx * w) * SS, (py + vy * w) * SS))
        right.append(((px - vx * w) * SS, (py - vy * w) * SS))
    d.polygon(left + right[::-1], fill=colour)


def _flower(overlay: Image.Image, cx, cy, r, rng):
    """Pink lily flower: two petal rings, warm yellow heart."""
    d = ImageDraw.Draw(overlay, "RGBA")
    _ell(d, cx + 1.2, cy + 2.0, r * 0.95, r * 0.72, (18, 52, 50, 100))
    # Cup shadow ring, then outer pale pink-white petals.
    for k in range(8):
        ang = k * 45 + 12
        _petal(d, cx, cy + r * 0.10, ang, r * 1.02, r * 0.40,
               (206, 138, 156, 255))
    for k in range(8):
        ang = k * 45 + rng.uniform(-5, 5)
        _petal(d, cx, cy, ang, r, r * 0.42, (240, 198, 206, 255))
        _petal(d, cx, cy, ang, r * 0.82, r * 0.32, (248, 224, 226, 255))
    # Inner ring: warmer pink, shorter, offset half a step.
    for k in range(6):
        ang = k * 60 + 24 + rng.uniform(-5, 5)
        _petal(d, cx, cy, ang, r * 0.62, r * 0.36, (238, 164, 186, 255))
        _petal(d, cx, cy, ang, r * 0.46, r * 0.27, (246, 196, 208, 255))
    # Heart: golden disc with orange stamen dots.
    _ell(d, cx, cy, r * 0.30, r * 0.27, (246, 196, 84, 255))
    _ell(d, cx - r * 0.06, cy - r * 0.07, r * 0.20, r * 0.17,
         (252, 222, 128, 255))
    for _ in range(14):
        ang = rng.uniform(0, math.tau)
        rr = r * 0.22 * math.sqrt(rng.random())
        _ell(d, cx + rr * math.cos(ang), cy + rr * 0.9 * math.sin(ang),
             r * 0.045, r * 0.045, (232, 140, 44, 255))


def _speckle(d, rng, count, colour, alpha):
    for _ in range(count):
        x = rng.uniform(7, TILE - 7)
        y = rng.uniform(7, TILE - 7)
        r = rng.uniform(0.35, 0.8)
        _ell(d, x, y, r, r * 0.7, colour + (alpha,))


def build_tiles(deep: Image.Image) -> dict:
    tiles = {}
    windows = _water_windows(deep)

    # (4,0) sparkle repainted: clean water, bright glints, no flower.
    rng = random.Random(20261225)
    base = _grade(_quilt_base(deep, windows, rng), (3, 5, 4))
    overlay, d = _overlay()
    _blotch(overlay, 25, 22, 20, 15, (120, 200, 186), 34)
    for cx, cy, r in [(14, 15, 5.0), (34, 11, 4.0), (24, 28, 6.0),
                      (38, 37, 3.6), (12, 39, 3.2)]:
        _glint(d, cx, cy, r, strength=1.15)
    _speckle(d, rng, 26, (230, 250, 240), 110)
    tiles[(4, 0)] = _finish(base, overlay)

    # (4,8) deep glint: quieter water, three soft glints.
    rng = random.Random(20261226)
    base = _grade(_quilt_base(deep, windows, rng), (0, 4, 6))
    overlay, d = _overlay()
    _blotch(overlay, 18, 30, 19, 14, (96, 182, 178), 30)
    _blotch(overlay, 38, 12, 13, 10, (30, 84, 84), 26)
    for cx, cy, r in [(16, 18, 4.6), (35, 31, 5.2), (28, 12, 3.0)]:
        _glint(d, cx, cy, r, strength=0.85)
    _speckle(d, rng, 16, (220, 246, 238), 85)
    tiles[(4, 8)] = _finish(base, overlay)

    # (5,8) deep ripple: deeper grade, wavy strokes.
    rng = random.Random(20261227)
    base = _grade(_quilt_base(deep, windows, rng), (-4, -2, 3))
    overlay, d = _overlay()
    _blotch(overlay, 30, 26, 20, 16, (26, 78, 86), 34)
    _ripple(d, 9, 30, 13, phase=0.4)
    _ripple(d, 20, 42, 21, phase=2.1)
    _ripple(d, 8, 27, 30, phase=4.0)
    _ripple(d, 18, 41, 39, phase=1.2)
    _ripple(d, 30, 43, 10, amp=0.8, phase=5.3)
    _speckle(d, rng, 12, (210, 240, 232), 75)
    tiles[(5, 8)] = _finish(base, overlay)

    # (6,8) lily pads: two pads, different size/position/notch.
    rng = random.Random(20261228)
    base = _grade(_quilt_base(deep, windows, rng), (1, 3, 0))
    overlay, d = _overlay()
    _blotch(overlay, 26, 24, 21, 16, (70, 150, 110), 26)
    _pad(overlay, 17, 18, 11.0, -35, rng)
    _pad(overlay, 35, 35, 8.0, 145, rng)
    _ripple(d, 30, 43, 12, amp=0.8, phase=2.8)
    tiles[(6, 8)] = _finish(base, overlay)

    # (7,8) lily flower: one pad + pink flower with yellow heart.
    rng = random.Random(20261229)
    base = _grade(_quilt_base(deep, windows, rng), (2, 3, 1))
    overlay, d = _overlay()
    _blotch(overlay, 24, 26, 20, 15, (80, 156, 116), 26)
    _pad(overlay, 17, 33, 10.0, 115, rng)
    _flower(overlay, 31, 21, 9.5, rng)
    _ripple(d, 8, 22, 12, amp=0.8, phase=0.9)
    tiles[(7, 8)] = _finish(base, overlay)

    return tiles


def main():
    atlas = Image.open(ATLAS).convert("RGBA")
    deep = atlas.crop((3 * TILE, 0, 4 * TILE, TILE))
    tiles = build_tiles(deep)
    for (tx, ty), tile in sorted(tiles.items()):
        atlas.paste(tile, (tx * TILE, ty * TILE))
        print("painted water tile (%d,%d)" % (tx, ty))
    atlas.save(ATLAS)
    # Pairwise difference report: variants must read as different
    # tiles, not recolours of one another (tests pin the floor).
    keys = sorted(tiles)
    for i, a in enumerate(keys):
        for b in keys[i + 1:]:
            pa = list(tiles[a].convert("RGB").getdata())
            pb = list(tiles[b].convert("RGB").getdata())
            diff = sum(abs(pa[k][c] - pb[k][c])
                       for k in range(len(pa)) for c in range(3)) \
                / (len(pa) * 3)
            print("  diff %s vs %s: %.1f" % (a, b, diff))


if __name__ == "__main__":
    main()
