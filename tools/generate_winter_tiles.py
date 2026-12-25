#!/usr/bin/env python3
"""Generate the New Year / winter event art from the summer art.
Do NOT bake obstacle outlines back in: the owner removed the black
outline everywhere on 2026-12-25; obstacles read by volume/shadow.
Use --atlases-only to regenerate just the four map atlases without
touching the ROOTRING promo cards/decor that replaced the generated
previews, mode cards and hand-drawn winter sprites.

Outputs (sprites/winter/):
  island_tiles.png, city_tiles.png, grass_tiles.png  -- winter map atlases
  island_preview.png, city_preview.png               -- winter map cards
  classic.png, battle_royale.png                     -- winter mode cards
  lobby_bg.jpg                                       -- winter lobby backdrop
  christmas_tree.png, snowman.png, gift.png
  (character hats: tools/generate_winter_character_sprites.py)

The transform is deterministic and palette-based, so the winter atlases
keep the exact layout/collision of the summer ones: grass becomes snow
(with the blade texture kept as pale blue shading), dark foliage stays
deep spruce with snow dusting, water turns icy but still reads as water,
sand becomes snow-cream, roofs/cars/trees get snow caps along their top
edges, and everything gets a cool blue grade. Run from the repo root:

    python3 tools/generate_winter_tiles.py
"""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "sprites", "winter")


def _hash(x: int, y: int) -> float:
    return (((x * 73856093) ^ (y * 19349663)) & 0xFFFF) / 65535.0


def _mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def _winter_pixel(r, g, b, x, y):
    n = _hash(x, y)
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # --- pond water (dark teal-green, blue close to green) -------------
    # Spruce canopy has blue far below green, so this cannot eat trees.
    if b >= g - 24 and b > r + 8 and g < 130 and r < 100:
        col = _mix((r, g, b), (150, 205, 240), 0.55)
        if _hash(x // 9, y // 6) > 0.84:
            col = _mix(col, (232, 246, 255), 0.55)  # ice floe
        return col
    # --- foliage / grass -------------------------------------------------
    if g > r + 12 and g >= b + 4:
        # Meadow grass (the atlases' base green) -> snowfield, blade
        # texture kept as pale blue shading. Two palettes exist: the
        # old acid green (g>140, r<70) and the ROOTRING warm floor
        # (about 125,160,87: mid saturation, g-r>=18, g-b>=45).
        # Canopy leaves are darker and more saturated, so the warm
        # rule's saturation cap keeps trees spruce instead of snow.
        warm_meadow = (g >= 118 and g - r >= 18 and g - b >= 45
                       and r >= 70 and (g - b) / max(g, 1) <= 0.58)
        if (g > 140 and r < 70) or warm_meadow:
            t = min(1.0, max(0.0, (g - 118) / 82.0))
            col = _mix((228, 241, 251), (249, 252, 255), t)
            if n > 0.98:
                col = (255, 255, 255)  # sparkle
            elif _hash(x // 3, y // 2) < 0.08:
                # Fine drift shading only: coarse blocks read as a
                # regular dash wallpaper on the snowfield.
                col = _mix(col, (196, 220, 242), 0.20)
            return col
        if g > 140:
            # Light deciduous canopy -> frosted, snow-laden tree.
            col = _mix((r, g, b), (222, 244, 240), 0.48)
            if _hash(x // 3, y // 3) > 0.82:
                col = _mix(col, (255, 255, 255), 0.65)
            return col
        if g >= 112 and r >= 44:
            # Forest floor under the pines/mountains -> snow in shadow.
            return _mix((r, g, b), (224, 240, 249), 0.85)
        if g < 118 and r >= 44 and g - r <= 28 and b < 48:
            # Dark forest-floor shadow painted around stumps/rocks:
            # muted olive, not canopy (canopy green leads red by more).
            return _mix((r, g, b), (222, 238, 248), 0.82)
        if r < 85 and b < 110:
            # Dark/mid tree green -> deep spruce with snow dusting.
            # Blend instead of replacing: a flat spruce fill turned
            # hedge/canopy obstacle tiles into textureless teal slabs.
            scale = 0.55 + lum / 220.0
            spruce = (int(26 * scale), int(92 * scale), int(74 * scale))
            col = _mix((r, g, b), spruce, 0.45)
            if _hash(x // 2, y // 2) > 0.90:
                col = _mix(col, (240, 248, 255), 0.55)
            return col
        # Mid grass / bushes -> frosted mint snow.
        col = _mix((r, g, b), (214, 238, 238), 0.62)
        if n > 0.93:
            col = _mix(col, (255, 255, 255), 0.7)
        return col
    # --- water ------------------------------------------------------------
    if b > r + 28 and b > g + 8:
        col = _mix((r, g, b), (158, 212, 242), 0.34)
        floe = _hash(x // 9, y // 6)
        if floe > 0.84:
            col = _mix(col, (232, 246, 255), 0.55)  # ice floe
        if n > 0.965:
            col = (245, 252, 255)  # frost crack sparkle
        return col
    # --- sand / pale dirt ---------------------------------------------------
    if r > 175 and g > 145 and r > b + 38:
        shade = min(1.0, lum / 235.0)
        return _mix((214, 222, 232), (250, 248, 240), shade)
    # --- wood / brown -------------------------------------------------------
    if r > g > b and r < 205:
        col = _mix((r, g, b), (96, 104, 124), 0.16)
        return (int(col[0] * 0.94), int(col[1] * 0.96), int(col[2] * 1.02))
    # --- everything else: cool grade, roofs/cars get a frosty lift --------
    col = (int(r * 0.90), int(g * 0.97), min(255, int(b * 1.10) + 6))
    if r > 140 and r > b + 45:  # red/orange roofs, awnings, cars
        col = _mix(col, (240, 246, 255), 0.20)
    elif abs(r - g) < 18 and abs(g - b) < 22:  # concrete / asphalt
        col = _mix(col, (196, 214, 236), 0.30 if lum > 110 else 0.16)
        if _hash(x // 3, y // 3) > 0.94 and lum < 120:
            col = _mix(col, (240, 248, 255), 0.6)  # snow speckle on asphalt
    return col


def _is_ground_or_water(r, g, b):
    warm_meadow = (g >= 118 and g - r >= 18 and g - b >= 45
                   and r >= 70 and (g - b) / max(g, 1) <= 0.58)
    return ((g > r + 12 and g > 140 and r < 70) or warm_meadow
            or (b > r + 28 and b > g + 8))


def winterize(src_path, dst_path, snow_caps=False, gentle=0.0, max_size=None):
    img = Image.open(src_path).convert("RGBA")
    if max_size is not None and (img.width > max_size[0] or img.height > max_size[1]):
        img = img.resize(max_size, Image.LANCZOS)
    w, h = img.size
    px = img.load()
    out = Image.new("RGBA", (w, h))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                opx[x, y] = (0, 0, 0, 0)
                continue
            col = _winter_pixel(r, g, b, x, y)
            if gentle > 0.0:
                col = _mix(col, (r, g, b), gentle)
            opx[x, y] = (col[0], col[1], col[2], a)
    if snow_caps:
        # Snow along top edges of objects (roofs, trees, hut, cars):
        # a pixel just below a strong colour boundary (or transparency)
        # gets whitened, fading over 2-4 px. Tile seams (y % 50 == 0)
        # are skipped so ground tiles do not grow a grid of snow lines.
        for x in range(w):
            depth = 2 + int(_hash(x, 7) * 3)
            since_edge = 99
            prev = None
            for y in range(h):
                r, g, b, a = px[x, y]
                if a == 0:
                    prev = None
                    since_edge = 99
                    continue
                if prev is None:
                    since_edge = 0
                else:
                    diff = abs(r - prev[0]) + abs(g - prev[1]) + abs(b - prev[2])
                    if diff > 150 and y % 50 != 0:
                        since_edge = 0
                    else:
                        since_edge += 1
                prev = (r, g, b)
                if since_edge < depth and not _is_ground_or_water(r, g, b):
                    t = 0.88 - 0.22 * since_edge
                    cr, cg, cb, ca = opx[x, y]
                    col = _mix((cr, cg, cb), (250, 252, 255), max(0.0, t))
                    opx[x, y] = (col[0], col[1], col[2], ca)
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    if dst_path.endswith(".jpg"):
        out.convert("RGB").save(dst_path, quality=84)
    else:
        out.save(dst_path)
    print("wrote", os.path.relpath(dst_path, ROOT), out.size)


# --------------------------------------------------------------------------
# Hand-drawn winter sprites (chunky, matching the cube art style)
# --------------------------------------------------------------------------

INK = (24, 36, 61, 255)


def christmas_tree():
    img = Image.new("RGBA", (110, 140), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([48, 116, 62, 136], fill=(110, 72, 44, 255), outline=INK, width=3)
    tiers = [(55, 14, 26), (55, 44, 40), (55, 76, 52)]  # cx, top y, half width
    for cx, top, half in tiers:
        d.polygon([(cx - half, top + 44), (cx, top), (cx + half, top + 44)],
                  fill=(24, 96, 70, 255), outline=INK)
        d.polygon([(cx - half, top + 44), (cx, top), (cx, top + 44)],
                  fill=(34, 124, 88, 255))
        # Snow dusting on the tier edges.
        for i in range(7):
            t = i / 6.0
            for sgn in (-1, 1):
                px_ = cx + sgn * half * t
                py_ = top + 44 * t
                d.ellipse([px_ - 5, py_ - 4, px_ + 5, py_ + 3], fill=(244, 250, 255, 255))
    # Garland + ornaments.
    bulbs = [(255, 84, 84), (255, 205, 64), (84, 190, 255), (255, 130, 200), (140, 255, 150)]
    k = 0
    for cx, top, half in tiers:
        for i in range(5):
            t = 0.18 + 0.16 * i
            px_ = cx - half + 2 * half * t
            py_ = top + 16 + 22 * abs(t - 0.5) * 2
            c = bulbs[k % len(bulbs)] + (255,)
            d.ellipse([px_ - 5, py_ - 5, px_ + 5, py_ + 5], fill=c, outline=INK, width=2)
            k += 1
    # Gold star.
    cx, cy, r1, r2 = 55, 12, 13, 5.5
    star = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rad = r1 if i % 2 == 0 else r2
        star.append((cx + rad * math.cos(ang), cy + rad * math.sin(ang)))
    d.polygon(star, fill=(255, 212, 64, 255), outline=INK)
    img.save(os.path.join(OUT, "christmas_tree.png"))
    print("wrote sprites/winter/christmas_tree.png", img.size)


def snowman():
    img = Image.new("RGBA", (72, 92), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([8, 52, 64, 90], fill=(246, 250, 255, 255), outline=INK, width=3)
    d.ellipse([16, 22, 56, 60], fill=(250, 252, 255, 255), outline=INK, width=3)
    d.ellipse([22, 2, 50, 30], fill=(255, 255, 255, 255), outline=INK, width=3)
    # Scarf.
    d.rounded_rectangle([20, 26, 52, 36], radius=5, fill=(216, 38, 52, 255), outline=INK, width=2)
    d.rectangle([42, 34, 52, 52], fill=(216, 38, 52, 255), outline=INK, width=2)
    # Face: coal eyes/smile, carrot nose.
    d.ellipse([29, 11, 34, 16], fill=INK)
    d.ellipse([39, 11, 44, 16], fill=INK)
    d.polygon([(36, 16), (52, 19), (36, 21)], fill=(245, 130, 32, 255), outline=INK)
    for bx, by in [(36, 44), (36, 54), (36, 68)]:
        d.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=INK)
    # Stick arms.
    d.line([(18, 44), (2, 32)], fill=(110, 72, 44, 255), width=4)
    d.line([(54, 44), (70, 30)], fill=(110, 72, 44, 255), width=4)
    img.save(os.path.join(OUT, "snowman.png"))
    print("wrote sprites/winter/snowman.png", img.size)


def gift():
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 16, 42, 44], radius=4, fill=(216, 38, 52, 255), outline=INK, width=3)
    d.rectangle([20, 16, 28, 44], fill=(255, 212, 64, 255))
    d.rounded_rectangle([3, 10, 45, 20], radius=4, fill=(238, 72, 84, 255), outline=INK, width=3)
    d.rectangle([20, 10, 28, 20], fill=(255, 212, 64, 255))
    d.ellipse([12, 0, 24, 12], outline=(255, 212, 64, 255), width=4)
    d.ellipse([24, 0, 36, 12], outline=(255, 212, 64, 255), width=4)
    img.save(os.path.join(OUT, "gift.png"))
    print("wrote sprites/winter/gift.png", img.size)


def main():
    import sys
    os.makedirs(OUT, exist_ok=True)
    winterize(os.path.join(ROOT, "sprites/island_tiles.png"),
              os.path.join(OUT, "island_tiles.png"), snow_caps=True)
    winterize(os.path.join(ROOT, "sprites/city_tiles.png"),
              os.path.join(OUT, "city_tiles.png"), snow_caps=True)
    winterize(os.path.join(ROOT, "sprites/grass_tiles.png"),
              os.path.join(OUT, "grass_tiles.png"), snow_caps=False)
    winterize(os.path.join(ROOT, "sprites/tileset.png"),
              os.path.join(OUT, "tileset.png"), snow_caps=True)
    if "--atlases-only" in sys.argv:
        return
    winterize(os.path.join(ROOT, "sprites/maps/island_preview.png"),
              os.path.join(OUT, "island_preview.png"), gentle=0.15)
    winterize(os.path.join(ROOT, "sprites/maps/city_preview.png"),
              os.path.join(OUT, "city_preview.png"), gentle=0.15)
    winterize(os.path.join(ROOT, "sprites/modes/classic.png"),
              os.path.join(OUT, "classic.png"), gentle=0.15)
    winterize(os.path.join(ROOT, "sprites/modes/battle_royale.png"),
              os.path.join(OUT, "battle_royale.png"), gentle=0.15)
    winterize(os.path.join(ROOT, "sprites/lobby_bg.jpg"),
              os.path.join(OUT, "lobby_bg.jpg"), gentle=0.10,
              max_size=(1280, 720))
    winterize(os.path.join(ROOT, "sprites/bush.png"),
              os.path.join(OUT, "bush.png"), snow_caps=True)
    winterize(os.path.join(ROOT, "sprites/plane_side.png"),
              os.path.join(OUT, "plane_side.png"), snow_caps=True,
              gentle=0.25)
    winterize(os.path.join(ROOT, "sprites/plane_top.png"),
              os.path.join(OUT, "plane_top.png"), snow_caps=True,
              gentle=0.25)
    christmas_tree()
    snowman()
    gift()


if __name__ == "__main__":
    main()
