#!/usr/bin/env python3
"""Generate sprites/island_tiles.png — Island atlas for Cubism 2 (source 3).
After regenerating, re-run tools/bake_obstacle_outlines.py so the
black silhouette outlines are painted back into the atlas.

Layout: 9 columns x 15 rows of 50x50 tiles, no separation. One atlas
for the whole Island TileMapLayer: mixing atlas sources breaks canvas
batching (measured 98 -> 369 draw calls at spawn), the same lesson the
City atlas already encodes.
Row 0: sand, dirt path, dirt+stones, deep water, sparkle water,
  shallow/ford, lily water, bridge (walk E-W), bridge (walk N-S).
Row 1: shores (sand side N/S/W/E, corners NW/NE/SW/SE), reeds.
Row 2 (solid props on grass): pine, dark pine, oak, birch, autumn tree,
  stump, rock, big mushroom, berry bush.
Row 3 (decor): red mushrooms, brown mushrooms, flowers, fern, tall
  grass, fallen log, small stones, campfire, signpost.
Row 4 (forester hut): log wall, window wall, door, roof, roof ridge,
  roof eave, chimney roof, porch planks, woodpile.
Row 5 (boundary): mountain, mountain slope L/R, cliff, dense pines,
  fence H, fence V, fence corner, boulders.
Row 6: forest floor, needle floor, wet sand, foam water, dock planks,
  barrels, haystack, stone slabs, well.
Rows 7-14: the 8 animated grass variants (4 sway frames in columns
  0-3, same art as tools/generate_grass_tiles.py); the ruin wall tile
  sits at (4, 7), copied from the legacy tileset atlas.
Deterministic (seeded): python3 tools/generate_nature_tiles.py
"""
import math
import random
from PIL import Image, ImageDraw

TILE = 50
COLS = 9
ROWS = 15
SS = 4

GRASS = (121, 182, 87)
GRASS_DARK = (86, 148, 80)
GRASS_LIGHT = (158, 212, 126)
SAND = (238, 214, 150)
SAND_DARK = (214, 186, 116)
WET_SAND = (205, 176, 118)
DIRT = (166, 124, 82)
DIRT_DARK = (138, 100, 62)
WATER = (38, 132, 205)
WATER_DEEP = (32, 116, 190)
WATER_LIGHT = (92, 186, 235)
# Turquoise, not pale cyan: the shore band must grade into the
# deep ocean (owner feedback: beach water looked a different
# colour from the sea). Sequence: sand -> shallow -> WATER -> deep.
SHALLOW = (72, 172, 218)
FOAM = (235, 250, 255)
TRUNK = (110, 76, 48)
TRUNK_DARK = (84, 56, 34)
PINE = (22, 110, 70)
PINE_DARK = (15, 84, 54)
PINE_LIGHT = (44, 150, 92)
OAK = (46, 160, 84)
OAK_LIGHT = (96, 205, 120)
AUTUMN = (232, 140, 52)
AUTUMN_DARK = (198, 102, 36)
ROCK = (128, 136, 148)
ROCK_DARK = (96, 104, 118)
ROCK_LIGHT = (168, 176, 188)
LOG = (150, 104, 64)
LOG_DARK = (116, 78, 46)
ROOF = (146, 84, 58)
ROOF_DARK = (116, 62, 42)
RED = (222, 64, 56)


def canvas(color):
    return Image.new("RGBA", (TILE * SS, TILE * SS), color + (255,))


def speckles(draw, rng, colors, count=40, rmax=1.5, box=(2, 2, 48, 48)):
    for _ in range(count):
        x = rng.uniform(box[0], box[2])
        y = rng.uniform(box[1], box[3])
        r = rng.uniform(0.5, rmax)
        draw.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS],
                     fill=rng.choice(colors) + (255,))


def grass_bg(seed=0):
    rng = random.Random(5000 + seed)
    img = canvas(GRASS)
    draw = ImageDraw.Draw(img, "RGBA")
    for _ in range(3):
        px, py = rng.uniform(10, 40), rng.uniform(10, 40)
        rx, ry = rng.uniform(9, 16), rng.uniform(6, 10)
        draw.ellipse([(px - rx) * SS, (py - ry) * SS,
                      (px + rx) * SS, (py + ry) * SS],
                     fill=(35, 163, 89, 255))
    for _ in range(16):
        x, y = rng.uniform(4, 46), rng.uniform(8, 48)
        h = rng.uniform(5, 9)
        draw.polygon([(x - 1.2) * SS, y * SS, (x + 1.2) * SS, y * SS,
                      (x + rng.uniform(-2, 2)) * SS, (y - h) * SS],
                     fill=rng.choice([GRASS_DARK, GRASS_LIGHT]) + (255,))
    return img


def shadow(draw, box):
    draw.ellipse([box[0] * SS, box[1] * SS, box[2] * SS, box[3] * SS],
                 fill=(31, 143, 79, 255))


# --- ground / water -------------------------------------------------------

def sand(wet=False):
    rng = random.Random(5101 if wet else 5100)
    img = canvas(WET_SAND if wet else SAND)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [SAND_DARK, (250, 232, 180)], 52, 1.3)
    for _ in range(4):  # wind ripples
        y = rng.uniform(6, 44)
        pts = [(x, y + 2.2 * math.sin(x / 7.0 + y)) for x in range(2, 49, 4)]
        draw.line([(x * SS, yy * SS) for x, yy in pts],
                  fill=SAND_DARK + (255,), width=SS)
    return img


def dirt(stones=False):
    rng = random.Random(5111 if stones else 5110)
    img = canvas(DIRT)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [DIRT_DARK, (188, 146, 100)], 60, 1.6)
    for _ in range(5):
        x, y = rng.uniform(6, 44), rng.uniform(6, 44)
        draw.ellipse([(x - 4) * SS, (y - 2.4) * SS, (x + 4) * SS,
                      (y + 2.4) * SS], fill=(156, 115, 75, 255))
    if stones:
        for _ in range(7):
            x, y = rng.uniform(6, 44), rng.uniform(6, 44)
            r = rng.uniform(2.4, 4.2)
            draw.ellipse([(x - r) * SS, (y - r * 0.75) * SS,
                          (x + r) * SS, (y + r * 0.75) * SS],
                         fill=ROCK_LIGHT + (255,), outline=ROCK_DARK + (255,),
                         width=SS)
    return img


def water(kind):
    seed = {"deep": 5120, "sparkle": 5121, "shallow": 5122,
            "lily": 5123, "foam": 5124}[kind]
    rng = random.Random(seed)
    base = {"deep": WATER_DEEP, "sparkle": (30, 113, 187), "shallow": SHALLOW,
            "lily": WATER, "foam": WATER}[kind]
    img = canvas(base)
    draw = ImageDraw.Draw(img, "RGBA")
    # No per-tile highlight blob: it printed a visible grid on the sea.
    waves = 7 if kind in ("sparkle", "foam") else 4
    for _ in range(waves):
        x, y = rng.uniform(4, 34), rng.uniform(5, 45)
        ln = rng.uniform(7, 13)
        pts = [(x + t, y + 1.6 * math.sin(t / 2.4)) for t in range(0, int(ln), 2)]
        draw.line([(px * SS, py * SS) for px, py in pts],
                  fill=(WATER_LIGHT if kind != "shallow" else FOAM) + (255,),
                  width=SS)
    if kind == "shallow":
        speckles(draw, rng, [SAND], 26, 1.8)  # sandy bottom showing through
    if kind == "foam":
        for _ in range(16):
            x, y = rng.uniform(3, 47), rng.uniform(3, 47)
            r = rng.uniform(1.2, 2.6)
            draw.ellipse([(x - r) * SS, (y - r * 0.6) * SS,
                          (x + r) * SS, (y + r * 0.6) * SS],
                         fill=FOAM + (255,))
    if kind == "lily":
        for cx, cy, r in [(15, 16, 8), (34, 30, 10), (18, 38, 6)]:
            draw.pieslice([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS,
                           (cy + r) * SS], start=18, end=342,
                          fill=(52, 168, 92, 255), outline=(30, 120, 64, 255),
                          width=SS)
            draw.ellipse([(cx - 2) * SS, (cy - 2) * SS, (cx + 2) * SS,
                          (cy + 2) * SS], fill=(90, 205, 130, 255))
        # one pink lotus
        for dx, dy in [(-3, 1), (0, -2), (3, 1)]:
            draw.ellipse([(34 + dx - 2.4) * SS, (30 + dy - 3) * SS,
                          (34 + dx + 2.4) * SS, (30 + dy + 3) * SS],
                         fill=(248, 168, 200, 255))
        draw.ellipse([32.6 * SS, 28.6 * SS, 35.4 * SS, 31.4 * SS],
                     fill=(255, 214, 90, 255))
    return img


def shore(sides):
    """Sand on the given sides ('N','S','W','E' combos), water elsewhere."""
    img = water("shallow")
    draw = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(5130 + len(sides) * 7 + sum(map(ord, sides)))
    depth = 17
    # wavy sand band per side
    def band(side):
        pts = []
        if side == "N":
            pts = [(0, 0), (50, 0)] + [(x, depth + 3 * math.sin(x / 6.0))
                                       for x in range(50, -1, -5)]
        elif side == "S":
            pts = [(0, 50), (50, 50)] + [(x, 50 - depth + 3 * math.sin(x / 6.0))
                                         for x in range(50, -1, -5)]
        elif side == "W":
            pts = [(0, 0), (0, 50)] + [(depth + 3 * math.sin(y / 6.0), y)
                                       for y in range(50, -1, -5)]
        else:
            pts = [(50, 0), (50, 50)] + [(50 - depth + 3 * math.sin(y / 6.0), y)
                                         for y in range(50, -1, -5)]
        draw.polygon([(x * SS, y * SS) for x, y in pts], fill=SAND + (255,))
        edge = pts[2:]
        draw.line([(x * SS, y * SS) for x, y in edge], fill=FOAM + (255,),
                  width=2 * SS)
    for side in sides:
        band(side)
    speckles(draw, rng, [SAND_DARK], 22, 1.2)
    return img


def reeds():
    img = shore("N")
    draw = ImageDraw.Draw(img, "RGBA")
    rng = random.Random(5140)
    for _ in range(9):
        x = rng.uniform(5, 45)
        y = rng.uniform(14, 30)
        h = rng.uniform(13, 20)
        lean = rng.uniform(-3, 3)
        draw.line([x * SS, y * SS, (x + lean) * SS, (y - h) * SS],
                  fill=(34, 140, 80, 255), width=SS)
        if rng.random() < 0.6:  # cattail head
            draw.rounded_rectangle([(x + lean - 1.6) * SS, (y - h) * SS,
                                    (x + lean + 1.6) * SS, (y - h + 7) * SS],
                                   radius=2 * SS, fill=(120, 78, 44, 255))
    return img


def bridge(horizontal):
    img = water("deep")
    draw = ImageDraw.Draw(img, "RGBA")
    # deck
    if horizontal:
        draw.rectangle([0, 9 * SS, 50 * SS, 41 * SS], fill=LOG + (255,))
        for x in range(2, 50, 8):
            draw.line([x * SS, 9 * SS, x * SS, 41 * SS],
                      fill=LOG_DARK + (255,), width=SS)
        for y in (9, 38):
            draw.rectangle([0, y * SS, 50 * SS, (y + 3) * SS],
                           fill=TRUNK_DARK + (255,))
        for x in range(4, 50, 12):
            for y in (7, 40):
                draw.ellipse([(x - 2.4) * SS, (y - 2.4) * SS,
                              (x + 2.4) * SS, (y + 2.4) * SS],
                             fill=TRUNK + (255,), outline=TRUNK_DARK + (255,),
                             width=SS)
    else:
        draw.rectangle([9 * SS, 0, 41 * SS, 50 * SS], fill=LOG + (255,))
        for y in range(2, 50, 8):
            draw.line([9 * SS, y * SS, 41 * SS, y * SS],
                      fill=LOG_DARK + (255,), width=SS)
        for x in (9, 38):
            draw.rectangle([x * SS, 0, (x + 3) * SS, 50 * SS],
                           fill=TRUNK_DARK + (255,))
        for y in range(4, 50, 12):
            for x in (7, 40):
                draw.ellipse([(x - 2.4) * SS, (y - 2.4) * SS,
                              (x + 2.4) * SS, (y + 2.4) * SS],
                             fill=TRUNK + (255,), outline=TRUNK_DARK + (255,),
                             width=SS)
    return img


# --- forest props -----------------------------------------------------------

def pine(dark=False):
    img = grass_bg(21 if dark else 20)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (8, 38, 42, 48))
    draw.rectangle([22 * SS, 34 * SS, 28 * SS, 46 * SS], fill=TRUNK + (255,))
    base = PINE_DARK if dark else PINE
    light = PINE if dark else PINE_LIGHT
    tiers = [(25, 3, 9), (25, 12, 14), (25, 22, 19), (25, 31, 23)]
    for cx, top, half in tiers:
        draw.polygon([(cx - half) * SS, (top + 13) * SS,
                      (cx + half) * SS, (top + 13) * SS, cx * SS, top * SS],
                     fill=base + (255,))
        draw.polygon([cx * SS, top * SS, (cx + half) * SS, (top + 13) * SS,
                      cx * SS, (top + 13) * SS],
                     fill=tuple((a + b) // 2 for a, b in zip(base, light)) + (255,))
    draw.ellipse([22.5 * SS, 1 * SS, 27.5 * SS, 6 * SS],
                 fill=light + (255,))
    return img


def round_tree(kind):
    seed = {"oak": 22, "birch": 23, "autumn": 24}[kind]
    rng = random.Random(5200 + seed)
    img = grass_bg(seed)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (6, 36, 44, 48))
    if kind == "birch":
        draw.rectangle([23 * SS, 26 * SS, 27 * SS, 46 * SS],
                       fill=(238, 238, 230, 255))
        for y in range(29, 45, 5):
            draw.line([23 * SS, y * SS, 27 * SS, y * SS],
                      fill=(60, 60, 66, 255), width=SS)
        palette = [(120, 205, 110), (150, 222, 130), (96, 188, 96)]
    elif kind == "autumn":
        draw.rectangle([22 * SS, 28 * SS, 28 * SS, 46 * SS],
                       fill=TRUNK + (255,))
        palette = [AUTUMN, (245, 175, 70), AUTUMN_DARK, (214, 84, 52)]
    else:
        draw.rectangle([22 * SS, 28 * SS, 28 * SS, 46 * SS],
                       fill=TRUNK + (255,))
        palette = [OAK, OAK_LIGHT, (34, 138, 74)]
    blobs = [(25, 20, 17), (14, 26, 11), (36, 26, 11), (19, 12, 10),
             (32, 12, 10), (25, 30, 12)]
    for cx, cy, r in blobs:
        draw.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS,
                      (cy + r) * SS], fill=rng.choice(palette) + (255,))
    for _ in range(26):
        x, y = rng.uniform(9, 41), rng.uniform(4, 36)
        if (x - 25) ** 2 + (y - 21) ** 2 > 19 ** 2:
            continue
        r = rng.uniform(1.4, 2.8)
        draw.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS,
                      (y + r) * SS], fill=rng.choice(palette) + (255,))
    if kind == "oak":
        for _ in range(6):  # acorns
            x, y = rng.uniform(12, 38), rng.uniform(12, 34)
            draw.ellipse([(x - 1.6) * SS, (y - 2) * SS, (x + 1.6) * SS,
                          (y + 2) * SS], fill=(214, 170, 92, 255))
    return img


def stump():
    img = grass_bg(25)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (10, 34, 42, 46))
    draw.rounded_rectangle([15 * SS, 20 * SS, 35 * SS, 42 * SS],
                           radius=5 * SS, fill=TRUNK + (255,))
    draw.ellipse([14 * SS, 13 * SS, 36 * SS, 27 * SS],
                 fill=(222, 188, 140, 255), outline=TRUNK_DARK + (255,),
                 width=SS)
    for r in (7, 4.5, 2.2):
        draw.ellipse([(25 - r) * SS, (20 - r * 0.62) * SS, (25 + r) * SS,
                      (20 + r * 0.62) * SS], outline=LOG_DARK + (200,),
                     width=SS)
    draw.line([36 * SS, 40 * SS, 46 * SS, 34 * SS], fill=TRUNK + (255,),
              width=4 * SS)  # root
    draw.line([14 * SS, 41 * SS, 5 * SS, 36 * SS], fill=TRUNK + (255,),
              width=4 * SS)
    return img


def rock(big=False):
    rng = random.Random(5226)
    img = grass_bg(26)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (5, 34, 45, 47))
    pts = [(8, 40), (11, 22), (20, 12), (33, 10), (42, 20), (43, 40)]
    draw.polygon([(x * SS, y * SS) for x, y in pts], fill=ROCK + (255,))
    draw.polygon([(20 * SS, 12 * SS), (33 * SS, 10 * SS), (36 * SS, 26 * SS),
                  (24 * SS, 28 * SS)], fill=ROCK_LIGHT + (255,))
    draw.polygon([(11 * SS, 22 * SS), (20 * SS, 12 * SS), (24 * SS, 28 * SS),
                  (16 * SS, 40 * SS), (8 * SS, 40 * SS)],
                 fill=ROCK_DARK + (255,))
    speckles(draw, rng, [ROCK_DARK, ROCK_LIGHT], 18, 1.2, (10, 12, 42, 40))
    draw.ellipse([14 * SS, 30 * SS, 24 * SS, 37 * SS],
                 fill=(70, 160, 90, 255))  # moss
    return img


def mushroom_cap(draw, cx, cy, r, color):
    draw.pieslice([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS,
                   (cy + r) * SS], start=180, end=360, fill=color + (255,))
    draw.rectangle([(cx - r) * SS, cy * SS, (cx + r) * SS, (cy + 1.6) * SS],
                   fill=color + (255,))
    for dx, dy, dr in [(-0.45, -0.45, 0.16), (0.1, -0.68, 0.2),
                       (0.5, -0.32, 0.13)]:
        x, y = cx + dx * r, cy + dy * r
        draw.ellipse([(x - dr * r) * SS, (y - dr * r) * SS,
                      (x + dr * r) * SS, (y + dr * r) * SS],
                     fill=(255, 246, 230, 255))


def big_mushroom():
    img = grass_bg(27)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (7, 36, 43, 47))
    draw.rounded_rectangle([20 * SS, 22 * SS, 30 * SS, 43 * SS],
                           radius=4 * SS, fill=(246, 234, 210, 255))
    mushroom_cap(draw, 25, 23, 19, RED)
    draw.rounded_rectangle([37 * SS, 32 * SS, 42 * SS, 44 * SS],
                           radius=2 * SS, fill=(246, 234, 210, 255))
    mushroom_cap(draw, 39.5, 33, 7.5, RED)
    return img


def berry_bush():
    rng = random.Random(5228)
    img = grass_bg(28)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (6, 34, 44, 47))
    for cx, cy, r in [(25, 26, 16), (14, 32, 10), (36, 32, 10), (25, 16, 10)]:
        draw.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS,
                      (cy + r) * SS],
                     fill=rng.choice([OAK, (34, 138, 74), OAK_LIGHT]) + (255,))
    for _ in range(14):
        x, y = rng.uniform(11, 39), rng.uniform(12, 38)
        draw.ellipse([(x - 2) * SS, (y - 2) * SS, (x + 2) * SS,
                      (y + 2) * SS], fill=(90, 60, 200, 255))
        draw.ellipse([(x - 0.8) * SS, (y - 1.2) * SS, (x + 0.4) * SS,
                      (y) * SS], fill=(190, 170, 255, 255))
    return img


# --- decor ------------------------------------------------------------------

def mushrooms(brown=False):
    img = grass_bg(31 if brown else 30)
    draw = ImageDraw.Draw(img, "RGBA")
    cap = (176, 120, 74) if brown else RED
    for cx, cy, r in [(16, 30, 9), (32, 24, 11), (38, 38, 7), (12, 42, 6)]:
        draw.rounded_rectangle([(cx - 2.4) * SS, cy * SS, (cx + 2.4) * SS,
                                (cy + r * 0.8) * SS], radius=2 * SS,
                               fill=(246, 234, 210, 255))
        mushroom_cap(draw, cx, cy, r, cap)
    return img


def flowers():
    rng = random.Random(5232)
    img = grass_bg(32)
    draw = ImageDraw.Draw(img, "RGBA")
    for _ in range(9):
        cx, cy = rng.uniform(7, 43), rng.uniform(7, 43)
        petal = rng.choice([(255, 255, 255), (255, 230, 120),
                            (248, 168, 200), (190, 160, 255)])
        for ang in range(0, 360, 72):
            px = cx + 2.6 * math.cos(math.radians(ang))
            py = cy + 2.6 * math.sin(math.radians(ang))
            draw.ellipse([(px - 1.9) * SS, (py - 1.9) * SS,
                          (px + 1.9) * SS, (py + 1.9) * SS],
                         fill=petal + (255,))
        draw.ellipse([(cx - 1.6) * SS, (cy - 1.6) * SS, (cx + 1.6) * SS,
                      (cy + 1.6) * SS], fill=(255, 170, 40, 255))
    return img


def fern():
    rng = random.Random(5233)
    img = grass_bg(33)
    draw = ImageDraw.Draw(img, "RGBA")
    for cx, cy in [(16, 34), (34, 30), (25, 42)]:
        for ang in range(-75, 76, 25):
            rad = math.radians(ang - 90)
            ln = rng.uniform(13, 18)
            tip = (cx + ln * math.cos(rad), cy + ln * math.sin(rad))
            draw.line([cx * SS, cy * SS, tip[0] * SS, tip[1] * SS],
                      fill=(30, 150, 86, 255), width=SS)
            for t in (0.35, 0.55, 0.75, 0.92):
                px = cx + (tip[0] - cx) * t
                py = cy + (tip[1] - cy) * t
                s = 3.4 * (1 - t) + 1
                draw.line([(px - s) * SS, py * SS, (px + s) * SS, py * SS],
                          fill=(52, 180, 104, 255), width=SS)
    return img


def tall_grass():
    rng = random.Random(5234)
    img = grass_bg(34)
    draw = ImageDraw.Draw(img, "RGBA")
    for _ in range(22):
        x, y = rng.uniform(4, 46), rng.uniform(20, 48)
        h = rng.uniform(14, 24)
        lean = rng.uniform(-5, 5)
        draw.polygon([(x - 1.6) * SS, y * SS, (x + 1.6) * SS, y * SS,
                      (x + lean) * SS, (y - h) * SS],
                     fill=rng.choice([GRASS_DARK, (52, 190, 110),
                                      GRASS_LIGHT]) + (255,))
    return img


def fallen_log():
    img = grass_bg(35)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (4, 32, 46, 44))
    draw.rounded_rectangle([6 * SS, 20 * SS, 42 * SS, 36 * SS],
                           radius=8 * SS, fill=TRUNK + (255,))
    for y in (25, 30):
        draw.line([10 * SS, y * SS, 40 * SS, y * SS],
                  fill=TRUNK_DARK + (255,), width=SS)
    draw.ellipse([36 * SS, 19 * SS, 47 * SS, 37 * SS],
                 fill=(222, 188, 140, 255), outline=TRUNK_DARK + (255,),
                 width=SS)
    draw.ellipse([40 * SS, 24 * SS, 44 * SS, 32 * SS],
                 outline=LOG_DARK + (255,), width=SS)
    for cx, cy, r in [(16, 19, 5), (26, 17, 4)]:  # mushrooms on the log
        mushroom_cap(draw, cx, cy, r, RED)
    draw.ellipse([10 * SS, 18 * SS, 22 * SS, 24 * SS],
                 fill=(70, 160, 90, 255))  # moss
    return img


def small_stones():
    rng = random.Random(5236)
    img = grass_bg(36)
    draw = ImageDraw.Draw(img, "RGBA")
    for cx, cy, r in [(15, 32, 8), (32, 26, 10), (38, 40, 6), (12, 43, 5)]:
        draw.ellipse([(cx - r) * SS, (cy - r * 0.72) * SS, (cx + r) * SS,
                      (cy + r * 0.72) * SS], fill=ROCK + (255,),
                     outline=ROCK_DARK + (255,), width=SS)
        draw.ellipse([(cx - r * 0.55) * SS, (cy - r * 0.55) * SS,
                      (cx + r * 0.1) * SS, (cy - r * 0.05) * SS],
                     fill=ROCK_LIGHT + (255,))
    speckles(draw, rng, [ROCK_DARK], 10, 1.0)
    return img


def campfire():
    img = grass_bg(37)
    draw = ImageDraw.Draw(img, "RGBA")
    draw.ellipse([10 * SS, 24 * SS, 40 * SS, 45 * SS],
                 fill=(90, 70, 52, 255))  # ash pit
    for ang in range(0, 360, 40):
        x = 25 + 14 * math.cos(math.radians(ang))
        y = 34.5 + 9.5 * math.sin(math.radians(ang))
        draw.ellipse([(x - 3.4) * SS, (y - 2.8) * SS, (x + 3.4) * SS,
                      (y + 2.8) * SS], fill=ROCK + (255,),
                     outline=ROCK_DARK + (255,), width=SS)
    for ang in (25, 90, 155):
        rad = math.radians(ang)
        draw.line([(25 - 10 * math.cos(rad)) * SS,
                   (35 - 5 * math.sin(rad)) * SS,
                   (25 + 10 * math.cos(rad)) * SS,
                   (35 + 5 * math.sin(rad)) * SS],
                  fill=TRUNK_DARK + (255,), width=4 * SS)
    for cx, top, half, color in [(25, 6, 9, (245, 120, 40)),
                                 (25, 13, 6.5, (250, 175, 60)),
                                 (25, 20, 4, (255, 225, 130))]:
        draw.polygon([(cx - half) * SS, 36 * SS, (cx + half) * SS, 36 * SS,
                      (cx + 2) * SS, top * SS], fill=color + (255,))
    return img


def signpost():
    img = grass_bg(38)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (14, 40, 38, 48))
    draw.rectangle([23 * SS, 14 * SS, 27 * SS, 46 * SS], fill=TRUNK + (255,))
    draw.polygon([(8 * SS, 10 * SS), (34 * SS, 10 * SS), (41 * SS, 15 * SS),
                  (34 * SS, 20 * SS), (8 * SS, 20 * SS)],
                 fill=LOG + (255,), outline=TRUNK_DARK + (255,))
    draw.polygon([(42 * SS, 24 * SS), (16 * SS, 24 * SS), (9 * SS, 29 * SS),
                  (16 * SS, 34 * SS), (42 * SS, 34 * SS)],
                 fill=(196, 150, 96, 255), outline=TRUNK_DARK + (255,))
    for x, y in [(14, 15), (20, 15), (26, 15), (22, 29), (28, 29), (34, 29)]:
        draw.ellipse([(x - 1.4) * SS, (y - 1.4) * SS, (x + 1.4) * SS,
                      (y + 1.4) * SS], fill=TRUNK_DARK + (255,))
    return img


# --- hut --------------------------------------------------------------------

def log_wall(kind):
    img = canvas(LOG)
    draw = ImageDraw.Draw(img, "RGBA")
    for y in range(0, 50, 9):
        draw.rectangle([0, y * SS, 50 * SS, (y + 8) * SS],
                       fill=(LOG if (y // 9) % 2 == 0 else (160, 112, 70))
                       + (255,))
        draw.line([0, (y + 8) * SS, 50 * SS, (y + 8) * SS],
                  fill=LOG_DARK + (255,), width=SS)
        draw.ellipse([2 * SS, (y + 1) * SS, 8 * SS, (y + 7) * SS],
                     fill=(222, 188, 140, 255), outline=LOG_DARK + (255,),
                     width=SS)
        draw.ellipse([42 * SS, (y + 1) * SS, 48 * SS, (y + 7) * SS],
                     fill=(222, 188, 140, 255), outline=LOG_DARK + (255,),
                     width=SS)
    if kind == "window":
        draw.rounded_rectangle([13 * SS, 10 * SS, 37 * SS, 36 * SS],
                               radius=3 * SS, fill=TRUNK_DARK + (255,))
        draw.rectangle([16 * SS, 13 * SS, 34 * SS, 33 * SS],
                       fill=(255, 214, 110, 255))  # warm light
        draw.line([25 * SS, 13 * SS, 25 * SS, 33 * SS],
                  fill=TRUNK_DARK + (255,), width=2 * SS)
        draw.line([16 * SS, 23 * SS, 34 * SS, 23 * SS],
                  fill=TRUNK_DARK + (255,), width=2 * SS)
        draw.polygon([(17 * SS, 32 * SS), (24 * SS, 14 * SS),
                      (29 * SS, 14 * SS), (22 * SS, 32 * SS)],
                     fill=(255, 230, 156, 255))
        draw.rectangle([11 * SS, 36 * SS, 39 * SS, 40 * SS],
                       fill=TRUNK + (255,))  # sill with flower box
        for x in range(15, 37, 6):
            draw.ellipse([(x - 2.4) * SS, 33 * SS, (x + 2.4) * SS, 38 * SS],
                         fill=RED + (255,))
    elif kind == "door":
        draw.rounded_rectangle([14 * SS, 4 * SS, 36 * SS, 50 * SS],
                               radius=4 * SS, fill=TRUNK_DARK + (255,))
        draw.rounded_rectangle([17 * SS, 7 * SS, 33 * SS, 50 * SS],
                               radius=3 * SS, fill=(128, 88, 54, 255))
        for x in (21, 25, 29):
            draw.line([x * SS, 8 * SS, x * SS, 50 * SS],
                      fill=LOG_DARK + (255,), width=SS)
        draw.ellipse([29 * SS, 26 * SS, 33 * SS, 30 * SS],
                     fill=(240, 200, 90, 255), outline=(160, 120, 40, 255),
                     width=SS)
        draw.rounded_rectangle([19 * SS, 11 * SS, 31 * SS, 19 * SS],
                               radius=2 * SS, fill=(255, 214, 110, 255),
                               outline=TRUNK_DARK + (255,), width=SS)
    return img


def roof(kind):
    img = canvas(ROOF)
    draw = ImageDraw.Draw(img, "RGBA")
    for y in range(0, 50, 10):
        offset = 6 if (y // 10) % 2 else 0
        for x in range(-6, 50, 12):
            draw.arc([(x + offset) * SS, (y - 2) * SS,
                      (x + offset + 12) * SS, (y + 10) * SS],
                     start=0, end=180, fill=ROOF_DARK + (255,), width=2 * SS)
        draw.line([0, (y + 9) * SS, 50 * SS, (y + 9) * SS],
                  fill=ROOF_DARK + (160,), width=SS)
    if kind == "ridge":
        draw.rectangle([0, 0, 50 * SS, 9 * SS], fill=TRUNK_DARK + (255,))
        for x in range(3, 50, 9):
            draw.ellipse([(x - 2.6) * SS, 1.5 * SS, (x + 2.6) * SS, 7.5 * SS],
                         fill=LOG + (255,), outline=LOG_DARK + (255,), width=SS)
    elif kind == "eave":
        draw.rectangle([0, 40 * SS, 50 * SS, 50 * SS], fill=TRUNK_DARK + (255,))
        for x in range(2, 50, 8):
            draw.rectangle([x * SS, 40 * SS, (x + 3) * SS, 50 * SS],
                           fill=LOG_DARK + (255,))
    elif kind == "chimney":
        draw.rounded_rectangle([17 * SS, 12 * SS, 35 * SS, 38 * SS],
                               radius=3 * SS, fill=(150, 92, 80, 255),
                               outline=(110, 64, 54, 255), width=2 * SS)
        for y in (20, 28):
            draw.line([18 * SS, y * SS, 34 * SS, y * SS],
                      fill=(110, 64, 54, 255), width=SS)
        draw.rounded_rectangle([15 * SS, 8 * SS, 37 * SS, 16 * SS],
                               radius=2 * SS, fill=ROCK_DARK + (255,))
        draw.ellipse([21 * SS, 10 * SS, 31 * SS, 15 * SS],
                     fill=(50, 44, 44, 255))
    return img


def porch():
    img = canvas(LOG)
    draw = ImageDraw.Draw(img, "RGBA")
    for y in range(0, 50, 10):
        draw.rectangle([0, y * SS, 50 * SS, (y + 9) * SS],
                       fill=((170, 122, 78) if (y // 10) % 2 == 0
                             else (158, 110, 68)) + (255,))
        draw.line([0, (y + 9) * SS, 50 * SS, (y + 9) * SS],
                  fill=LOG_DARK + (255,), width=SS)
    for x, y in [(6, 5), (44, 5), (6, 45), (44, 45)]:
        draw.ellipse([(x - 1.6) * SS, (y - 1.6) * SS, (x + 1.6) * SS,
                      (y + 1.6) * SS], fill=TRUNK_DARK + (255,))
    return img


def woodpile():
    img = grass_bg(48)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (4, 36, 46, 47))
    rows = [(12, 6), (22, 5), (32, 6)]
    for cy, count in rows:
        for i in range(count):
            cx = 25 + (i - (count - 1) / 2) * 8.4
            draw.ellipse([(cx - 4.4) * SS, (cy - 4.4) * SS,
                          (cx + 4.4) * SS, (cy + 4.4) * SS],
                         fill=(222, 188, 140, 255),
                         outline=TRUNK_DARK + (255,), width=SS)
            draw.ellipse([(cx - 2) * SS, (cy - 2) * SS, (cx + 2) * SS,
                          (cy + 2) * SS], outline=LOG_DARK + (255,), width=SS)
    draw.rectangle([4 * SS, 38 * SS, 46 * SS, 42 * SS], fill=TRUNK + (255,))
    return img


# --- boundary ---------------------------------------------------------------

def mountain(kind):
    rng = random.Random(5250 + len(kind))
    img = canvas((52, 120, 78))  # dark forest floor behind peaks
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [PINE_DARK, PINE], 40, 2.2)
    if kind == "peak":
        peaks = [(25, 4, 24), (8, 20, 15), (42, 20, 15)]
    elif kind == "left":
        peaks = [(14, 8, 22), (38, 24, 16)]
    elif kind == "right":
        peaks = [(36, 8, 22), (12, 24, 16)]
    else:  # cliff
        peaks = [(25, 14, 26)]
    for cx, top, half in peaks:
        draw.polygon([(cx - half) * SS, 50 * SS, (cx + half) * SS, 50 * SS,
                      cx * SS, top * SS], fill=ROCK + (255,))
        draw.polygon([cx * SS, top * SS, (cx + half) * SS, 50 * SS,
                      cx * SS, 50 * SS], fill=ROCK_DARK + (255,))
        # snow cap with jagged edge
        cap_y = top + (50 - top) * 0.34
        cap_half = half * 0.34
        pts = [(cx - cap_half, cap_y), (cx - cap_half * 0.4, cap_y - 3),
               (cx, cap_y + 1.5), (cx + cap_half * 0.45, cap_y - 3),
               (cx + cap_half, cap_y), (cx, top)]
        draw.polygon([(x * SS, y * SS) for x, y in pts],
                     fill=(245, 250, 255, 255))
        draw.line([cx * SS, (top + 8) * SS, (cx - half * 0.4) * SS, 46 * SS],
                  fill=ROCK_DARK + (255,), width=SS)
    return img


def dense_pines():
    rng = random.Random(5254)
    img = canvas((40, 128, 80))
    draw = ImageDraw.Draw(img, "RGBA")
    for cx, cy, s in [(12, 30, 1.0), (30, 24, 1.15), (44, 34, 0.9),
                      (20, 42, 0.95), (38, 46, 1.0), (6, 46, 0.85)]:
        for tier, (top, half) in enumerate([(0, 7), (8, 11), (17, 15)]):
            y = cy - 26 * s + top * s
            draw.polygon([(cx - half * s) * SS, (y + 13 * s) * SS,
                          (cx + half * s) * SS, (y + 13 * s) * SS,
                          cx * SS, y * SS],
                         fill=(PINE_DARK if tier % 2 else PINE) + (255,))
    speckles(draw, rng, [PINE_LIGHT], 14, 1.4)
    return img


def fence(kind):
    img = grass_bg(55)
    draw = ImageDraw.Draw(img, "RGBA")
    def rail_h(y):
        draw.rectangle([0, y * SS, 50 * SS, (y + 4) * SS], fill=LOG + (255,))
        draw.line([0, (y + 4) * SS, 50 * SS, (y + 4) * SS],
                  fill=LOG_DARK + (255,), width=SS)
    def rail_v(x):
        draw.rectangle([x * SS, 0, (x + 4) * SS, 50 * SS], fill=LOG + (255,))
        draw.line([(x + 4) * SS, 0, (x + 4) * SS, 50 * SS],
                  fill=LOG_DARK + (255,), width=SS)
    def post(x, y):
        draw.rounded_rectangle([(x - 3) * SS, (y - 9) * SS, (x + 3) * SS,
                                (y + 9) * SS], radius=2 * SS,
                               fill=TRUNK + (255,), outline=TRUNK_DARK + (255,),
                               width=SS)
        draw.ellipse([(x - 3.4) * SS, (y - 11) * SS, (x + 3.4) * SS,
                      (y - 6) * SS], fill=(222, 188, 140, 255),
                     outline=TRUNK_DARK + (255,), width=SS)
    if kind in ("h", "corner"):
        rail_h(18)
        rail_h(30)
    if kind in ("v", "corner"):
        rail_v(18)
        rail_v(30)
    if kind == "h":
        post(8, 25)
        post(42, 25)
    elif kind == "v":
        post(25, 8)
        post(25, 42)
    else:
        post(25, 25)
    return img


def boulders():
    img = grass_bg(58)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (3, 32, 47, 47))
    for cx, cy, r in [(17, 30, 14), (36, 26, 12), (28, 40, 10)]:
        pts = [(cx - r, cy + r * 0.7), (cx - r * 0.7, cy - r * 0.4),
               (cx - r * 0.1, cy - r * 0.85), (cx + r * 0.75, cy - r * 0.5),
               (cx + r, cy + r * 0.7)]
        draw.polygon([(x * SS, y * SS) for x, y in pts], fill=ROCK + (255,))
        draw.polygon([(cx - r * 0.1) * SS, (cy - r * 0.85) * SS,
                      (cx + r * 0.75) * SS, (cy - r * 0.5) * SS,
                      (cx + r * 0.3) * SS, (cy + r * 0.2) * SS],
                     fill=ROCK_LIGHT + (255,))
    return img


# --- row 6 ------------------------------------------------------------------

def forest_floor(needles=False):
    rng = random.Random(5261 if needles else 5260)
    img = canvas((104, 128, 70) if needles else (36, 158, 88))
    draw = ImageDraw.Draw(img, "RGBA")
    if needles:
        for _ in range(70):
            x, y = rng.uniform(2, 48), rng.uniform(2, 48)
            ang = rng.uniform(0, math.pi)
            draw.line([(x - 3 * math.cos(ang)) * SS,
                       (y - 3 * math.sin(ang)) * SS,
                       (x + 3 * math.cos(ang)) * SS,
                       (y + 3 * math.sin(ang)) * SS],
                      fill=rng.choice([(84, 104, 56), (128, 146, 84),
                                       (70, 110, 62)]) + (255,), width=SS)
    else:
        speckles(draw, rng, [GRASS_DARK, (52, 190, 110)], 50, 1.8)
        for _ in range(8):
            x, y = rng.uniform(4, 46), rng.uniform(8, 48)
            draw.polygon([(x - 1.4) * SS, y * SS, (x + 1.4) * SS, y * SS,
                          x * SS, (y - 8) * SS], fill=GRASS_DARK + (255,))
    return img


def dock():
    img = water("deep")
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rectangle([8 * SS, 0, 42 * SS, 50 * SS], fill=LOG + (255,))
    for y in range(2, 50, 9):
        draw.line([8 * SS, y * SS, 42 * SS, y * SS],
                  fill=LOG_DARK + (255,), width=SS)
    for x, y in [(11, 6), (39, 6), (11, 44), (39, 44)]:
        draw.ellipse([(x - 3) * SS, (y - 3) * SS, (x + 3) * SS,
                      (y + 3) * SS], fill=TRUNK + (255,),
                     outline=TRUNK_DARK + (255,), width=SS)
    return img


def barrels():
    img = grass_bg(65)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (6, 36, 44, 47))
    for cx, cy in [(17, 28), (34, 24), (27, 38)]:
        draw.rounded_rectangle([(cx - 9) * SS, (cy - 13) * SS,
                                (cx + 9) * SS, (cy + 13) * SS],
                               radius=5 * SS, fill=(150, 104, 64, 255),
                               outline=TRUNK_DARK + (255,), width=SS)
        for dy in (-7, 6):
            draw.line([(cx - 9) * SS, (cy + dy) * SS, (cx + 9) * SS,
                       (cy + dy) * SS], fill=(90, 96, 108, 255),
                      width=2 * SS)
        draw.ellipse([(cx - 9) * SS, (cy - 16) * SS, (cx + 9) * SS,
                      (cy - 8) * SS], fill=(196, 150, 96, 255),
                     outline=TRUNK_DARK + (255,), width=SS)
    return img


def haystack():
    rng = random.Random(5266)
    img = grass_bg(66)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (5, 36, 45, 47))
    draw.polygon([(8 * SS, 44 * SS), (42 * SS, 44 * SS), (25 * SS, 8 * SS)],
                 fill=(240, 204, 110, 255))
    draw.polygon([(25 * SS, 8 * SS), (42 * SS, 44 * SS), (25 * SS, 44 * SS)],
                 fill=(222, 182, 88, 255))
    for _ in range(36):
        x = rng.uniform(12, 38)
        y = rng.uniform(16, 43)
        if abs(x - 25) > (y - 8) * 0.47:
            continue
        draw.line([x * SS, y * SS, (x + rng.uniform(-3, 3)) * SS,
                   (y + 5) * SS], fill=(196, 154, 66, 255), width=SS)
    draw.line([25 * SS, 8 * SS, 25 * SS, 2 * SS], fill=TRUNK + (255,),
              width=2 * SS)
    return img


def stone_slabs():
    rng = random.Random(5267)
    img = canvas((150, 156, 166))
    draw = ImageDraw.Draw(img, "RGBA")
    for row, y in enumerate(range(0, 50, 13)):
        offset = 9 if row % 2 else 0
        for x in range(-9, 50, 18):
            draw.rounded_rectangle([(x + offset + 1) * SS, (y + 1) * SS,
                                    (x + offset + 17) * SS, (y + 12) * SS],
                                   radius=3 * SS,
                                   fill=rng.choice([(168, 174, 184),
                                                    (158, 164, 176),
                                                    (178, 184, 194)]) + (255,),
                                   outline=ROCK_DARK + (255,), width=SS)
    speckles(draw, rng, [ROCK_DARK], 16, 1.0)
    return img


def well():
    img = grass_bg(68)
    draw = ImageDraw.Draw(img, "RGBA")
    shadow(draw, (6, 34, 44, 47))
    draw.rectangle([12 * SS, 16 * SS, 16 * SS, 40 * SS], fill=TRUNK + (255,))
    draw.rectangle([34 * SS, 16 * SS, 38 * SS, 40 * SS], fill=TRUNK + (255,))
    draw.polygon([(6 * SS, 18 * SS), (44 * SS, 18 * SS), (25 * SS, 4 * SS)],
                 fill=ROOF + (255,), outline=ROOF_DARK + (255,))
    draw.line([25 * SS, 14 * SS, 25 * SS, 30 * SS], fill=(70, 60, 50, 255),
              width=SS)
    draw.rounded_rectangle([20 * SS, 29 * SS, 30 * SS, 37 * SS],
                           radius=2 * SS, fill=TRUNK + (255,),
                           outline=TRUNK_DARK + (255,), width=SS)
    draw.ellipse([10 * SS, 34 * SS, 40 * SS, 47 * SS], fill=ROCK + (255,),
                 outline=ROCK_DARK + (255,), width=2 * SS)
    draw.ellipse([15 * SS, 37 * SS, 35 * SS, 45 * SS], fill=WATER_DEEP + (255,))
    return img


def main():
    rows = [
        [sand(), dirt(), dirt(True), water("deep"), water("sparkle"),
         water("shallow"), water("lily"), bridge(True), bridge(False)],
        [shore("N"), shore("S"), shore("W"), shore("E"), shore("NW"),
         shore("NE"), shore("SW"), shore("SE"), reeds()],
        [pine(), pine(True), round_tree("oak"), round_tree("birch"),
         round_tree("autumn"), stump(), rock(), big_mushroom(),
         berry_bush()],
        [mushrooms(), mushrooms(True), flowers(), fern(), tall_grass(),
         fallen_log(), small_stones(), campfire(), signpost()],
        [log_wall("plain"), log_wall("window"), log_wall("door"),
         roof("plain"), roof("ridge"), roof("eave"), roof("chimney"),
         porch(), woodpile()],
        [mountain("peak"), mountain("left"), mountain("right"),
         mountain("cliff"), dense_pines(), fence("h"), fence("v"),
         fence("corner"), boulders()],
        [forest_floor(), forest_floor(True), sand(True), water("foam"),
         dock(), barrels(), haystack(), stone_slabs(), well()],
    ]
    atlas = Image.new("RGBA", (TILE * COLS, TILE * ROWS), GRASS + (255,))
    for row, tiles in enumerate(rows):
        for col, img in enumerate(tiles):
            atlas.paste(img.resize((TILE, TILE), Image.LANCZOS),
                        (col * TILE, row * TILE))
    # Animated grass variants, rows 7-14, frames in columns 0-3.
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "grass_tiles", "tools/generate_grass_tiles.py")
    grass = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(grass)
    for variant in range(8):
        for frame in range(4):
            atlas.paste(grass.make_variant(variant, frame),
                        (frame * TILE, (7 + variant) * TILE))
    # Ruin wall tile (4, 7) from the legacy atlas (source 0, tile 5,6,
    # 1px separation): same look, now in the island atlas.
    legacy = Image.open("sprites/tileset.png").convert("RGBA")
    ruin = legacy.crop((5 * 51, 6 * 51, 5 * 51 + TILE, 6 * 51 + TILE))
    atlas.paste(ruin, (4 * TILE, 7 * TILE))
    atlas.save("sprites/island_tiles.png")
    print("wrote sprites/island_tiles.png", atlas.size)


if __name__ == "__main__":
    main()
