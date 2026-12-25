#!/usr/bin/env python3
"""Generate the New Year / winter event art from the summer art.
Do NOT bake obstacle outlines back in: the owner removed the black
outline everywhere on 2026-12-25; obstacles read by volume/shadow.
Use --atlases-only to regenerate just the four map atlases without
touching the ROOTRING promo cards/decor that replaced the generated
previews and mode cards.  Use --decor-only to repaint just the
textured christmas_tree.png / snowman.png decor sprites.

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


def _floe_strength(x, y):
    """Ice-floe coverage 0..1 for winter water, irregular by design.

    A single block hash (_hash(x//9, y//6) > 0.84) laid floes on a
    regular 9x6 rectangle grid, and on the big water fields at map
    edges that read as a checkerboard of squares.  Two incommensurate
    hash scales (9x6 and 13x11, offset) are blended so floe shapes
    break the grid lines, a finer 3x2 hash dithers the rim, and the
    threshold is a soft ramp instead of a hard cut, so edges melt
    into the water instead of ending on straight lines.
    """
    coarse = _hash(x // 9, y // 6)
    mask = _hash(x // 13 + 7, y // 11 + 3)
    v = coarse * 0.62 + mask * 0.38
    strength = min(1.0, max(0.0, (v - 0.76) / 0.09))
    if strength > 0.0:
        rim = _hash(x // 3 + 31, y // 2 + 17)
        strength *= 0.72 + 0.28 * rim
    return strength


def _snow_ground(r, g, b, x, y):
    """Ground background -> the snowfield floor palette.

    Obstacle/dirt tiles are painted on their own ground tones (olive
    shadow, pale dirt, forest floor).  Blending those only part-way
    to white left a flat grey/cream square around every such tile on
    the blue-white snow floor (owner-visible 2026-12-25 QA frames).
    Ground must land inside the floor's own palette (about
    233-250, 243-252, 252-255); the summer tone survives only as a
    whisper of texture, plus the same drift shading/sparkle the
    meadow rule uses, so tile edges disappear into the floor.
    """
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    t = min(1.0, max(0.0, (lum - 30.0) / 190.0))
    col = _mix((236, 245, 252), (248, 252, 255), t)
    col = _mix(col, (r, g, b), 0.02)
    if _hash(x, y) > 0.98:
        col = (255, 255, 255)  # sparkle
    elif _hash(x // 3, y // 2) < 0.08:
        col = _mix(col, (205, 226, 245), 0.16)  # fine drift shading
    return col


def _winter_pixel(r, g, b, x, y):
    n = _hash(x, y)
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    # --- pond water (dark teal-green, blue close to green) -------------
    # Spruce canopy has blue far below green, so this cannot eat trees.
    if b >= g - 24 and b > r + 8 and g < 130 and r < 100:
        return _pond_winter(r, g, b, x, y)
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
            # Forest floor under the pines/mountains -> snowfield.
            return _snow_ground(r, g, b, x, y)
        if g < 118 and r >= 44 and g - r <= 28 and b < 48:
            # Dark forest-floor shadow painted around stumps/rocks:
            # muted olive, not canopy (canopy green leads red by more).
            return _snow_ground(r, g, b, x, y)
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
    # --- olive forest floor / canopy shadow -------------------------------
    # Obstacle tiles are painted on a dark olive ground (about
    # 80-112, 80-112, 32-48: red nearly equals green), so they slip
    # past the foliage branch above (which needs g > r + 12) and
    # winter maps showed square green obstacle tiles on the snow.
    # Ground keeps some blue (b >= 28) -> snow in shadow, texture
    # and path shading preserved.  Canopy shadow is near-black-blue
    # (b < 28) -> frosted spruce, so trees keep volume instead of
    # turning into white blobs.  Bark/wood has r clearly above g
    # and is untouched.
    if g >= r - 22 and g > b + 28 and r > b + 28 and g < 150 \
            and r < 155:
        if b >= 28:
            return _snow_ground(r, g, b, x, y)
        if g >= 85:
            col = _mix((r, g, b), (60, 124, 98), 0.65)
            if _hash(x // 2, y // 2) > 0.90:
                col = _mix(col, (240, 248, 255), 0.50)
            return col
    # --- water ------------------------------------------------------------
    if b > r + 28 and b > g + 8:
        col = _mix((r, g, b), (158, 212, 242), 0.34)
        floe = _floe_strength(x, y)
        if floe > 0.0:
            col = _mix(col, (232, 246, 255), 0.55 * floe)  # ice floe
        if n > 0.965:
            col = (245, 252, 255)  # frost crack sparkle
        return col
    # --- sand / pale dirt ---------------------------------------------------
    # Snow-covered sand/dirt is snowfield, not warm cream: the cream
    # read as a beige square wherever a dirt patch tile sat on the
    # blue-white floor.  The brown mud streaks painted on those
    # tiles stay (wood/brown rule below), like trampled mud.
    if r > 175 and g > 145 and r > b + 38:
        return _snow_ground(r, g, b, x, y)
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


def _is_pond_water(r, g, b):
    return b >= g - 24 and b > r + 8 and g < 130 and r < 100


def _pond_winter(r, g, b, x, y, mix_t=0.55, floe_t=0.55):
    """Pond water under ice: pale blue mix plus irregular floes.

    Water-variant tiles pass a stronger mix and no floes: at the
    plain pond values their pink flower stayed pink, the pads
    stayed saturated green, and the floe hash at row 8 aligned
    into hard-edged white bars across the tile at any strength
    (checked by eye 2026-12-25).  Stronger ice mix alone leaves
    pads/flower as pale silhouettes under calm ice, which is the
    intent; floes still pattern the deep/sparkle tiles around
    them.
    """
    col = _mix((r, g, b), (150, 205, 240), mix_t)
    floe = _floe_strength(x, y)
    if floe > 0.0:
        col = _mix(col, (232, 246, 255), floe_t * floe)  # ice floe
    return col


def _is_ground_or_water(r, g, b):
    warm_meadow = (g >= 118 and g - r >= 18 and g - b >= 45
                   and r >= 70 and (g - b) / max(g, 1) <= 0.58)
    return ((g > r + 12 and g > 140 and r < 70) or warm_meadow
            or (b > r + 28 and b > g + 8) or _is_pond_water(r, g, b))


def winterize(src_path, dst_path, snow_caps=False, gentle=0.0,
              max_size=None, water_variant_tiles=()):
    # Water-variant tiles (island atlas row 8 + the classic lily):
    # their pads/flower are green/pink, so per-colour rules would
    # turn leaves into snow squares and leave the flower pink in
    # winter.  Whole tiles go through the pond-water rule instead:
    # pads/flower become pale silhouettes under the ice.  Only the
    # island atlas passes this set -- the same coordinates mean
    # stone/grass in the city/tileset atlases.
    variant_tiles = set(water_variant_tiles)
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
            if (x // 50, y // 50) in variant_tiles:
                col = _pond_winter(r, g, b, x, y, mix_t=0.72, floe_t=0.0)
            else:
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
                    # Atlas top (y == 0) is a tile seam, not an object
                    # edge: treating it as one whitened the top rows
                    # of every top-row tile, and repeated water tiles
                    # showed a white grid line at map edges.
                    since_edge = 99 if y == 0 else 0
                else:
                    diff = abs(r - prev[0]) + abs(g - prev[1]) + abs(b - prev[2])
                    if diff > 150 and y % 50 != 0:
                        since_edge = 0
                    else:
                        since_edge += 1
                prev = (r, g, b)
                if since_edge < depth and not _is_ground_or_water(r, g, b) \
                        and (x // 50, y // 50) not in variant_tiles:
                    t = 0.88 - 0.22 * since_edge
                    cr, cg, cb, ca = opx[x, y]
                    col = _mix((cr, cg, cb), (250, 252, 255), max(0.0, t))
                    opx[x, y] = (col[0], col[1], col[2], ca)
    if snow_caps:
        # Water/pond tiles carry a painted light edge on their top
        # and left borders; winterizing amplifies it, and a field of
        # repeated water tiles at a map edge reads as a square grid.
        # Pull border pixels of water tiles toward the tile interior
        # so neighbouring tiles meet without a seam line.  The
        # painted highlight is 2 px wide, so both border lines are
        # softened against a reference 4 px in.  Only atlas images
        # (snow_caps) have the 50 px tile grid.
        for y in range(h):
            for x in range(w):
                if x % 50 > 1 and y % 50 > 1:
                    continue
                r, g, b, a = px[x, y]
                if a == 0:
                    continue
                ix = x + 4 if x % 50 <= 1 and x + 4 < w else x
                iy = y + 4 if y % 50 <= 1 and y + 4 < h else y
                # Classify by the interior pixel: the painted edge
                # highlight itself is grey-green and fails the water
                # tests, which is exactly the seam being removed.
                sr, sg, sb, sa = px[ix, iy]
                if sa == 0 or not ((x // 50, y // 50) in variant_tiles
                                   or _is_pond_water(sr, sg, sb)
                                   or (sb > sr + 28 and sb > sg + 8)):
                    continue
                cr, cg, cb, ca = opx[x, y]
                ir, ig, ib, _ia = opx[ix, iy]
                col = _mix((cr, cg, cb), (ir, ig, ib), 0.9)
                opx[x, y] = (col[0], col[1], col[2], ca)
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)
    if dst_path.endswith(".jpg"):
        out.convert("RGB").save(dst_path, quality=84)
    else:
        out.save(dst_path)
    print("wrote", os.path.relpath(dst_path, ROOT), out.size)


# --------------------------------------------------------------------------
# Winter decor sprites (ROOTRING textured style, 2026-12-25)
#
# The first versions were flat vector triangles/ellipses with a dark
# outline and stood out badly next to the generated koryagi/gift art.
# These are painted at 4x and downscaled: layered spruce branch
# clusters with needle strokes and snow caps, shaded ornaments and
# garland, a volume-shaded snowman (light top-left, blue shadow
# bottom-right, scarf folds/fringe, twig arms).  No black outline --
# the owner removed it everywhere; form reads by volume and shadow.
# Sizes are unchanged (tree 110x140, snowman 72x92) so decor
# placement/scale in winter_map_decor.gd and br_drop.gd is untouched.
# gift.png is generated art and is NOT regenerated here.
# --------------------------------------------------------------------------

import random

_SS = 4


def _canvas(w, h):
    img = Image.new("RGBA", (w * _SS, h * _SS), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img, "RGBA")


def _finish(img, w, h, name):
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(OUT, name))
    print("wrote sprites/winter/" + name, img.size)


def _ell(d, cx, cy, rx, ry, fill):
    d.ellipse([(cx - rx) * _SS, (cy - ry) * _SS,
               (cx + rx) * _SS, (cy + ry) * _SS], fill=fill)


def _line(d, pts, fill, width=1.0):
    d.line([(x * _SS, y * _SS) for x, y in pts], fill=fill,
           width=max(1, round(width * _SS)), joint="curve")


def _poly(d, pts, fill):
    d.polygon([(x * _SS, y * _SS) for x, y in pts], fill=fill)


def _ball(d, cx, cy, r, dark, base, light):
    """Shaded sphere: concentric discs drifting toward the light."""
    steps = 14
    for i in range(steps, -1, -1):
        t = i / steps  # 1 = rim/shadow side, 0 = lit core
        col = _mix(light, dark, t * t) if t > 0.45 else \
            _mix(base, light, 1.0 - t / 0.45)
        _ell(d, cx - r * 0.34 * (1 - t), cy - r * 0.38 * (1 - t),
             r * (0.35 + 0.65 * t), r * (0.35 + 0.65 * t), col + (255,))
    _ell(d, cx - r * 0.38, cy - r * 0.42, r * 0.20, r * 0.14,
         (255, 255, 255, 210))


def christmas_tree():
    rng = random.Random(20261225)
    w, h = 110, 140
    img, d = _canvas(w, h)
    cx = 55.0
    # Soft snow mound grounding the trunk (decor shadow sits under it).
    _ell(d, cx, 133, 34, 7, (196, 220, 242, 150))
    _ell(d, cx - 3, 131.5, 27, 5.5, (240, 248, 255, 190))
    # Trunk with bark strokes and root flare.
    _poly(d, [(47, 112), (63, 112), (65, 134), (45, 134)],
          (92, 58, 34, 255))
    for i in range(9):
        x = 48.5 + i * 1.7
        _line(d, [(x, 114), (x + rng.uniform(-1, 1), 133)],
              (64, 38, 22, 200) if i % 2 else (128, 86, 50, 200), 0.9)
    _ell(d, cx, 116, 10, 3.2, (240, 248, 255, 220))  # snow on roots

    # Spruce tiers, back to front.  Each tier is a dark scalloped
    # silhouette filled with overlapping branch clusters; cluster
    # tops catch snow, needle strokes give the texture.
    tiers = [(16, 19), (40, 30), (66, 41), (90, 49)]  # top y, half width
    dark = (18, 62, 46)
    mid = (30, 96, 64)
    lite = (58, 138, 86)
    warm = (96, 158, 92)
    for top, half in tiers:
        bottom = top + 34
        # Silhouette: triangle softened by scallops along the skirt.
        _poly(d, [(cx - half, bottom), (cx, top - 4), (cx + half, bottom)],
              dark + (255,))
        scallops = max(5, int(half / 6))
        for i in range(scallops + 1):
            t = i / scallops
            x = cx - half + 2 * half * t
            y = bottom - 3.5 * math.sin(t * math.pi)
            _ell(d, x, y, 8.5, 4.2, dark + (255,))
        # Branch clusters in rows, wider/lower rows first.
        rows = 5
        for row in range(rows):
            rt = row / (rows - 1)
            y = top + 5 + rt * 25
            row_half = half * (0.30 + 0.68 * rt)
            count = max(3, int(row_half / 6))
            for i in range(count + 1):
                t = i / count if count else 0.5
                x = cx - row_half + 2 * row_half * t \
                    + rng.uniform(-2.2, 2.2)
                yy = y + rng.uniform(-1.6, 1.6) \
                    + 3.0 * abs(t - 0.5)  # skirt droops at the edges
                shade = rng.random()
                base = _mix(mid, lite, shade)
                if x < cx:  # light from top-left
                    base = _mix(base, warm, 0.35)
                _ell(d, x, yy + 1.8, 10.5, 4.6, dark + (255,))
                _ell(d, x - 0.8, yy, 9.8, 4.2, base + (255,))
                _ell(d, x - 2.4, yy - 1.6, 7.0, 2.7,
                     _mix(base, warm, 0.55) + (255,))
                # Needle strokes fanning down-out of the cluster.
                for _ in range(11):
                    ang = rng.uniform(0.25, 2.9)
                    ln = rng.uniform(2.4, 5.2)
                    sx = x + rng.uniform(-5.5, 5.5)
                    sy = yy + rng.uniform(-2.4, 2.4)
                    _line(d, [(sx, sy),
                              (sx + ln * math.cos(ang),
                               sy + abs(ln * math.sin(ang)) * 0.75)],
                          _mix(base, dark, rng.uniform(0.25, 0.7))
                          + (190,), 0.55)
                # Snow resting on upper clusters.
                if rng.random() < 0.42:
                    _ell(d, x - 1.8, yy - 2.9, rng.uniform(2.6, 4.6),
                         rng.uniform(0.9, 1.5), (242, 249, 255, 205))
                    _ell(d, x - 2.8, yy - 3.5, 2.0, 0.8,
                         (255, 255, 255, 235))

    # Garland: two swooping bead strings.
    for gy, sag, gw in ((52, 8, 23), (82, 10, 35)):
        pts = []
        for i in range(25):
            t = i / 24
            pts.append((cx - gw + 2 * gw * t,
                        gy + sag * math.sin(t * math.pi) - 4 * t))
        _line(d, pts, (146, 96, 32, 200), 1.1)
        for i in range(0, 25, 2):
            x, y = pts[i]
            _ball(d, x, y, 1.7, (146, 96, 32), (226, 170, 74),
                  (255, 226, 150))

    # Ornaments: shaded baubles with caps, warm ROOTRING palette.
    baubles = [
        (46, 34, (150, 44, 40), (214, 82, 70), (255, 168, 140)),
        (63, 40, (24, 92, 110), (62, 156, 178), (178, 232, 244)),
        (38, 58, (150, 96, 20), (228, 170, 64), (255, 232, 160)),
        (56, 62, (150, 44, 40), (214, 82, 70), (255, 168, 140)),
        (73, 56, (120, 58, 96), (196, 116, 158), (255, 205, 228)),
        (30, 86, (24, 92, 110), (62, 156, 178), (178, 232, 244)),
        (48, 90, (120, 58, 96), (196, 116, 158), (255, 205, 228)),
        (66, 88, (150, 96, 20), (228, 170, 64), (255, 232, 160)),
        (82, 82, (150, 44, 40), (214, 82, 70), (255, 168, 140)),
        (24, 110, (150, 96, 20), (228, 170, 64), (255, 232, 160)),
        (42, 114, (24, 92, 110), (62, 156, 178), (178, 232, 244)),
        (62, 112, (150, 44, 40), (214, 82, 70), (255, 168, 140)),
        (80, 108, (62, 120, 58), (128, 190, 104), (214, 244, 188)),
        (93, 102, (150, 96, 20), (228, 170, 64), (255, 232, 160)),
    ]
    for x, y, dk, bs, lt in baubles:
        _line(d, [(x, y - 6.5), (x, y - 3.6)], (120, 84, 40, 220), 0.8)
        _ball(d, x, y, 4.4, dk, bs, lt)
        _ell(d, x, y - 4.3, 1.7, 1.1, (196, 150, 74, 255))  # cap

    # Gold star with glow and a warm core.
    for gr, ga in ((16, 14), (13, 20), (10, 30)):
        _ell(d, cx, 11, gr, gr, (255, 218, 110, ga))
    for rad, col in ((12.5, (196, 132, 32)), (10.5, (244, 186, 62)),
                     (7.0, (255, 220, 116))):
        star = []
        for i in range(10):
            ang = -math.pi / 2 + i * math.pi / 5
            rr = rad if i % 2 == 0 else rad * 0.46
            star.append((cx + rr * math.cos(ang), 11 + rr * math.sin(ang)))
        _poly(d, star, col + (255,))
    _ball(d, cx, 11, 2.6, (170, 92, 24), (244, 176, 66), (255, 238, 180))
    # Sparkles in the snow/needles.
    for _ in range(26):
        x = rng.uniform(14, 96)
        y = rng.uniform(20, 122)
        _ell(d, x, y, rng.uniform(0.5, 1.0), rng.uniform(0.5, 1.0),
             (255, 255, 255, rng.randint(90, 190)))
    _finish(img, w, h, "christmas_tree.png")


def snowman():
    rng = random.Random(20261226)
    w, h = 72, 92
    img, d = _canvas(w, h)
    cx = 36.0
    # Grounding snow mound + soft contact shade.
    _ell(d, cx, 88, 27, 5, (190, 214, 240, 160))
    _ell(d, cx - 2, 86.5, 21, 4, (242, 249, 255, 200))

    # Twig arms behind the body, branching fingers.
    bark = (104, 68, 40, 255)
    bark_dark = (70, 42, 26, 255)
    for sgn, tip_y in ((-1, 30), (1, 27)):
        base = (cx + sgn * 15, 47)
        elbow = (cx + sgn * 24, 40)
        tip = (cx + sgn * 33, tip_y)
        _line(d, [base, elbow, tip], bark_dark, 2.6)
        _line(d, [base, elbow, tip], bark, 1.5)
        for fx, fy in ((30, -6), (33, -1), (28, 3)):
            _line(d, [(cx + sgn * 27, tip_y + 7),
                      (cx + sgn * fx, tip_y + 7 + fy)], bark, 1.1)

    # Snowballs with radial volume shading.
    def snowball(cy, rx, ry):
        steps = 22
        for i in range(steps, -1, -1):
            t = i / steps
            col = _mix((252, 254, 255), (164, 194, 226), t * t * 0.95)
            if t < 0.35:
                col = _mix((255, 255, 255), col, t / 0.35)
            _ell(d, cx - rx * 0.30 * (1 - t), cy - ry * 0.34 * (1 - t),
                 rx * (0.38 + 0.62 * t), ry * (0.38 + 0.62 * t),
                 col + (255,))
        # Sparkle + packed-snow speckle inside the silhouette.
        for _ in range(46):
            ang = rng.uniform(0, math.tau)
            rr = math.sqrt(rng.random()) * 0.92
            x = cx + rx * rr * math.cos(ang)
            y = cy + ry * rr * math.sin(ang)
            _ell(d, x, y, rng.uniform(0.4, 0.9), rng.uniform(0.4, 0.9),
                 (255, 255, 255, rng.randint(70, 170))
                 if rng.random() < 0.6 else
                 (176, 204, 234, rng.randint(60, 140)))

    snowball(69, 24, 19.5)
    snowball(47, 18.5, 16.5)
    snowball(24, 14, 13)

    # Scarf: shaded wrap with folds, hanging tail with stripes/fringe.
    red_dark = (140, 40, 44)
    red = (204, 62, 58)
    red_lite = (238, 112, 96)
    _poly(d, [(45, 38), (54, 40), (53, 62), (45, 60)], red_dark + (255,))
    _poly(d, [(45.5, 38), (52.5, 40), (51.5, 61), (45.5, 59.5)],
          red + (255,))
    for sy in (47, 54):
        _line(d, [(45.6, sy), (52.2, sy + 1.6)], red_lite + (255,), 2.0)
    for i in range(5):
        x = 46.2 + i * 1.5
        _line(d, [(x, 60.5), (x - 0.4, 64.5)], red_dark + (255,), 0.9)
    _ell(d, cx, 38.6, 15.5, 6.0, red_dark + (255,))
    _ell(d, cx - 1, 37.4, 15.0, 5.3, red + (255,))
    _ell(d, cx - 4, 35.7, 10.5, 2.8, red_lite + (220,))
    for i in range(7):  # knit folds
        x = 24.5 + i * 3.8
        _line(d, [(x, 33.6), (x - 1.2, 40.6)], red_dark + (170,), 1.0)
    _ell(d, 49, 38.5, 4.6, 3.6, _mix(red, red_lite, 0.4) + (255,))

    # Face: coal eyes/smile with highlights, ridged carrot, cheeks.
    _ell(d, 27.5, 28.5, 3.4, 2.2, (250, 160, 150, 110))
    _ell(d, 45.5, 28.5, 3.4, 2.2, (250, 160, 150, 110))
    for ex in (31.5, 41.5):
        _ball(d, ex, 21.5, 2.2, (22, 26, 38), (48, 54, 72),
              (150, 168, 196))
    _poly(d, [(36, 24.5), (55, 28.5), (36.5, 30)], (232, 112, 34, 255))
    _poly(d, [(36, 24.5), (55, 28.5), (37, 27.6)], (250, 150, 58, 255))
    for t in (0.25, 0.5, 0.75):
        x = 36 + 19 * t
        _line(d, [(x, 25.6 + 2.6 * t), (x - 0.8, 29.4 - 0.6 * t)],
              (196, 84, 28, 220), 0.8)
    for i in range(5):
        ang = math.radians(28 + i * 31)
        _ell(d, 36.5 + 7.2 * math.cos(ang), 25.8 + 5.0 * math.sin(ang),
             1.05, 1.05, (36, 42, 58, 255))
    # Coal buttons.
    for by in (46, 55, 68):
        _ball(d, cx - 0.5, by, 2.3, (22, 26, 38), (52, 58, 76),
              (160, 178, 204))
    # A spruce sprig tucked by the scarf -- ROOTRING forest touch.
    for i in range(6):
        ang = math.radians(-115 + i * 17)
        _line(d, [(24, 40),
                  (24 + 7.5 * math.cos(ang), 40 + 7.5 * math.sin(ang))],
              (36, 104, 68, 255), 1.0)
    _ball(d, 23.5, 39.5, 1.8, (140, 40, 44), (214, 82, 70),
          (255, 168, 140))
    _finish(img, w, h, "snowman.png")

def main():
    import sys
    os.makedirs(OUT, exist_ok=True)
    if "--decor-only" in sys.argv:
        christmas_tree()
        snowman()
        return
    winterize(os.path.join(ROOT, "sprites/island_tiles.png"),
              os.path.join(OUT, "island_tiles.png"), snow_caps=True,
              water_variant_tiles={(6, 0), (4, 8), (5, 8), (6, 8),
                                   (7, 8)})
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
    # gift.png is generated ROOTRING art (64x64) -- not regenerated.


if __name__ == "__main__":
    main()
