#!/usr/bin/env python3
"""Generate sprites/desert_tiles.png (9x4 atlas of 50px tiles).
After regenerating, re-run tools/bake_obstacle_outlines.py so the
black silhouette outlines are painted back into the atlas.

Chunky cartoon style matching the unified palette: flat warm sand,
sandstone ruins, dark-brown outlines on solid objects (same rule as
the city/island atlases: impassable reads at a glance).
Row 0 ground: sand, sand ripple, dune shade, cracked earth, stone
  path, ruin floor, gold mosaic, oasis water (solid), wet shore.
Row 1 solid: wall, cracked wall, wall cap, pillar, broken pillar,
  rubble, rock, cactus, palm.
Row 2: arch lintel, statue head, sarcophagus, pots, crates, tent,
  campfire, bones (walk), dry tuft (walk).
Row 3: temple steps, gold-trim floor, red carpet, dark pit (solid),
  plank bridge, dune crest, pebbles, tracks, signpost.
"""
import random
from PIL import Image, ImageDraw

T = 50
COLS, ROWS = 9, 4
img = Image.new("RGBA", (COLS * T, ROWS * T), (0, 0, 0, 255))
d = ImageDraw.Draw(img)
rng = random.Random(20261223)

SAND = (232, 192, 122)
SAND_L = (242, 212, 146)
SAND_D = (217, 169, 92)
SAND_XD = (196, 143, 74)
STONE = (184, 168, 136)
STONE_L = (205, 190, 158)
STONE_D = (150, 132, 102)
OUT = (74, 56, 38)
GOLD = (222, 178, 74)
TEAL = (70, 148, 140)
WATER = (86, 168, 186)
WATER_L = (126, 199, 208)
GREEN = (84, 148, 76)
GREEN_D = (62, 118, 58)
WOOD = (146, 102, 62)
WOOD_D = (112, 76, 44)
RED = (176, 76, 64)


def tile(cx, cy):
    return cx * T, cy * T


def fill(cx, cy, color):
    x, y = tile(cx, cy)
    d.rectangle([x, y, x + T - 1, y + T - 1], fill=color)


def speckle(cx, cy, color, n=26, seed=0):
    x, y = tile(cx, cy)
    r = random.Random(seed * 131 + cx * 17 + cy * 7)
    for _ in range(n):
        px, py = x + r.randrange(2, T - 2), y + r.randrange(2, T - 2)
        d.rectangle([px, py, px + 1, py + 1], fill=color)


def sand_base(cx, cy, base=SAND):
    fill(cx, cy, base)
    speckle(cx, cy, SAND_D, 22, 1)
    speckle(cx, cy, SAND_L, 16, 2)


# ---- row 0: ground -------------------------------------------------
sand_base(0, 0)
sand_base(1, 0, SAND_L)  # ripple
x, y = tile(1, 0)
for i, yy in enumerate((12, 26, 40)):
    d.arc([x + 2, y + yy - 8, x + 30, y + yy + 8], 15, 165, fill=SAND_D, width=3)
    d.arc([x + 22, y + yy - 14, x + 50, y + yy + 2], 15, 165, fill=SAND_D, width=3)
fill(2, 0, SAND_D)  # dune shade
x, y = tile(2, 0)
d.polygon([(x, y + 34), (x + 50, y + 18), (x + 50, y + 50), (x, y + 50)], fill=SAND_XD)
d.line([(x, y + 34), (x + 50, y + 18)], fill=SAND_L, width=3)
speckle(2, 0, SAND, 14, 3)
sand_base(3, 0, (226, 178, 108))  # cracked earth
x, y = tile(3, 0)
for pts in ([(6, 8), (18, 20), (16, 34), (26, 44)], [(18, 20), (34, 16), (44, 26)],
            [(16, 34), (4, 42)], [(34, 16), (38, 4)]):
    d.line([(x + a, y + b) for a, b in pts], fill=(160, 116, 62), width=2)
fill(4, 0, STONE_D)  # stone path slabs
x, y = tile(4, 0)
for (sx, sy, w, h) in ((2, 2, 22, 20), (26, 2, 22, 20), (2, 24, 22, 24), (26, 24, 22, 24)):
    d.rounded_rectangle([x + sx, y + sy, x + sx + w, y + sy + h], 4, fill=STONE, outline=OUT, width=2)
speckle(4, 0, STONE_L, 12, 4)
fill(5, 0, (202, 176, 132))  # ruin floor (warm sandstone)
x, y = tile(5, 0)
d.rectangle([x, y, x + 49, y + 49], outline=(172, 146, 104), width=3)
d.line([(x + 25, y), (x + 25, y + 50)], fill=(172, 146, 104), width=3)
d.line([(x, y + 25), (x + 50, y + 25)], fill=(172, 146, 104), width=3)
speckle(5, 0, STONE_L, 18, 5)
fill(6, 0, (196, 164, 96))  # gold mosaic
x, y = tile(6, 0)
d.rectangle([x + 3, y + 3, x + 46, y + 46], outline=GOLD, width=4)
d.polygon([(x + 25, y + 12), (x + 38, y + 25), (x + 25, y + 38), (x + 12, y + 25)],
          fill=TEAL, outline=OUT)
d.ellipse([x + 21, y + 21, x + 29, y + 29], fill=GOLD, outline=OUT, width=2)
fill(7, 0, WATER)  # oasis water
x, y = tile(7, 0)
for yy in (12, 28, 42):
    d.arc([x + 4, y + yy - 7, x + 30, y + yy + 7], 15, 165, fill=WATER_L, width=3)
    d.arc([x + 24, y + yy - 12, x + 48, y + yy + 2], 15, 165, fill=WATER_L, width=3)
sand_base(8, 0, (214, 172, 104))  # wet shore
x, y = tile(8, 0)
d.arc([x - 6, y + 6, x + 34, y + 30], 0, 180, fill=(240, 230, 200), width=3)
d.arc([x + 16, y + 26, x + 56, y + 50], 0, 180, fill=(240, 230, 200), width=3)

# ---- row 1: solid structures --------------------------------------
def wall(cx, cy, cracked=False, cap=False):
    fill(cx, cy, STONE)
    x, y = tile(cx, cy)
    for yy in (12, 25, 38):
        d.line([(x, y + yy), (x + 50, y + yy)], fill=STONE_D, width=3)
    for (vx, vy) in ((16, 0), (36, 12), (10, 25), (30, 38)):
        d.line([(x + vx, y + vy), (x + vx, y + vy + 12)], fill=STONE_D, width=3)
    speckle(cx, cy, STONE_L, 14, 6)
    if cracked:
        d.line([(x + 8, y + 2), (x + 20, y + 18), (x + 14, y + 32), (x + 26, y + 48)],
               fill=OUT, width=3)
        d.polygon([(x + 34, y + 50), (x + 50, y + 34), (x + 50, y + 50)], fill=SAND)
    if cap:
        d.rectangle([x, y, x + 49, y + 11], fill=STONE_L, outline=OUT, width=2)
        d.rectangle([x + 4, y + 3, x + 12, y + 8], fill=GOLD)
        d.rectangle([x + 38, y + 3, x + 46, y + 8], fill=GOLD)
    d.rectangle([x, y, x + 49, y + 49], outline=OUT, width=3)


wall(0, 1)
wall(1, 1, cracked=True)
wall(2, 1, cap=True)
sand_base(3, 1)  # pillar
x, y = tile(3, 1)
d.ellipse([x + 6, y + 38, x + 44, y + 48], fill=SAND_D)
d.rounded_rectangle([x + 14, y + 4, x + 36, y + 44], 5, fill=STONE_L, outline=OUT, width=3)
d.rectangle([x + 10, y + 2, x + 40, y + 10], fill=STONE, outline=OUT, width=3)
d.rectangle([x + 10, y + 38, x + 40, y + 46], fill=STONE, outline=OUT, width=3)
for vx in (20, 25, 30):
    d.line([(x + vx, y + 12), (x + vx, y + 36)], fill=STONE_D, width=2)
sand_base(4, 1)  # broken pillar
x, y = tile(4, 1)
d.ellipse([x + 6, y + 38, x + 44, y + 48], fill=SAND_D)
d.polygon([(x + 15, y + 44), (x + 15, y + 22), (x + 24, y + 14), (x + 32, y + 24),
            (x + 35, y + 44)], fill=STONE_L, outline=OUT)
d.rectangle([x + 11, y + 40, x + 39, y + 47], fill=STONE, outline=OUT, width=2)
d.ellipse([x + 36, y + 34, x + 47, y + 43], fill=STONE, outline=OUT, width=2)
sand_base(5, 1)  # rubble
x, y = tile(5, 1)
for (rx, ry, rw, rh, c) in ((4, 28, 20, 14, STONE), (22, 20, 22, 16, STONE_L),
                            (12, 10, 18, 13, STONE), (32, 34, 14, 10, STONE_D)):
    d.rounded_rectangle([x + rx, y + ry, x + rx + rw, y + ry + rh], 4, fill=c, outline=OUT, width=2)
sand_base(6, 1)  # rock
x, y = tile(6, 1)
d.polygon([(x + 6, y + 44), (x + 10, y + 18), (x + 24, y + 6), (x + 40, y + 14),
            (x + 45, y + 44)], fill=(158, 138, 112), outline=OUT)
d.polygon([(x + 24, y + 6), (x + 40, y + 14), (x + 34, y + 44), (x + 22, y + 44)],
          fill=(138, 118, 94))
d.line([(x + 24, y + 6), (x + 22, y + 44)], fill=OUT, width=2)
sand_base(7, 1)  # cactus
x, y = tile(7, 1)
d.ellipse([x + 12, y + 42, x + 38, y + 49], fill=SAND_D)
d.rounded_rectangle([x + 20, y + 6, x + 31, y + 46], 6, fill=GREEN, outline=OUT, width=3)
d.rounded_rectangle([x + 8, y + 18, x + 17, y + 34], 5, fill=GREEN, outline=OUT, width=3)
d.rectangle([x + 14, y + 26, x + 22, y + 32], fill=GREEN)
d.rounded_rectangle([x + 34, y + 12, x + 43, y + 28], 5, fill=GREEN_D, outline=OUT, width=3)
d.rectangle([x + 29, y + 20, x + 37, y + 26], fill=GREEN_D)
d.ellipse([x + 22, y + 2, x + 30, y + 9], fill=(226, 120, 130), outline=OUT, width=2)
sand_base(8, 1)  # palm
x, y = tile(8, 1)
d.ellipse([x + 12, y + 42, x + 38, y + 49], fill=SAND_D)
d.line([(x + 25, y + 46), (x + 22, y + 18)], fill=WOOD_D, width=7)
for ang in range(0, 360, 45):
    import math
    ex = x + 22 + int(20 * math.cos(math.radians(ang)))
    ey = y + 16 + int(13 * math.sin(math.radians(ang)))
    d.line([(x + 22, y + 16), (ex, ey)], fill=GREEN, width=6)
d.ellipse([x + 16, y + 12, x + 28, y + 22], fill=GREEN_D, outline=OUT, width=2)

# ---- row 2: props ---------------------------------------------------
sand_base(0, 2)  # arch lintel (solid top beam over sand)
x, y = tile(0, 2)
d.rectangle([x, y, x + 49, y + 16], fill=STONE, outline=OUT, width=3)
d.rectangle([x + 20, y + 4, x + 30, y + 12], fill=GOLD, outline=OUT, width=2)
sand_base(1, 2)  # statue head
x, y = tile(1, 2)
d.ellipse([x + 8, y + 40, x + 42, y + 48], fill=SAND_D)
d.rounded_rectangle([x + 12, y + 8, x + 38, y + 44], 8, fill=STONE_L, outline=OUT, width=3)
d.rectangle([x + 12, y + 8, x + 38, y + 17], fill=TEAL, outline=OUT, width=2)
d.ellipse([x + 18, y + 24, x + 23, y + 29], fill=OUT)
d.ellipse([x + 28, y + 24, x + 33, y + 29], fill=OUT)
d.line([(x + 20, y + 38), (x + 31, y + 38)], fill=OUT, width=3)
sand_base(2, 2)  # sarcophagus
x, y = tile(2, 2)
d.rounded_rectangle([x + 6, y + 10, x + 44, y + 42], 6, fill=(120, 96, 70), outline=OUT, width=3)
d.rounded_rectangle([x + 11, y + 15, x + 39, y + 37], 5, fill=GOLD, outline=OUT, width=2)
d.ellipse([x + 19, y + 18, x + 31, y + 30], fill=TEAL, outline=OUT, width=2)
sand_base(3, 2)  # pots
x, y = tile(3, 2)
for (px, py, s) in ((8, 20, 18), (28, 14, 15), (24, 32, 12)):
    d.ellipse([x + px, y + py, x + px + s, y + py + s + 4], fill=(178, 102, 66), outline=OUT, width=2)
    d.rectangle([x + px + s // 3, y + py - 4, x + px + 2 * s // 3, y + py + 2],
                fill=(150, 82, 52), outline=OUT, width=2)
sand_base(4, 2)  # crates
x, y = tile(4, 2)
for (px, py, s) in ((4, 18, 26), (26, 24, 20), (14, 2, 20)):
    d.rectangle([x + px, y + py, x + px + s, y + py + s], fill=WOOD, outline=OUT, width=3)
    d.line([(x + px, y + py), (x + px + s, y + py + s)], fill=WOOD_D, width=3)
    d.line([(x + px + s, y + py), (x + px, y + py + s)], fill=WOOD_D, width=3)
sand_base(5, 2)  # tent
x, y = tile(5, 2)
d.polygon([(x + 4, y + 44), (x + 25, y + 8), (x + 46, y + 44)], fill=(196, 150, 96), outline=OUT)
d.polygon([(x + 25, y + 8), (x + 46, y + 44), (x + 32, y + 44)], fill=(172, 126, 78))
d.polygon([(x + 19, y + 44), (x + 25, y + 28), (x + 31, y + 44)], fill=(70, 50, 34), outline=OUT)
sand_base(6, 2)  # campfire
x, y = tile(6, 2)
for i in range(8):
    import math
    ex, ey = x + 25 + int(16 * math.cos(i * 0.785)), y + 30 + int(10 * math.sin(i * 0.785))
    d.ellipse([ex - 4, ey - 3, ex + 4, ey + 3], fill=STONE_D, outline=OUT, width=1)
d.line([(x + 14, y + 36), (x + 36, y + 28)], fill=WOOD_D, width=5)
d.line([(x + 14, y + 28), (x + 36, y + 36)], fill=WOOD_D, width=5)
d.polygon([(x + 25, y + 6), (x + 33, y + 26), (x + 17, y + 26)], fill=(232, 126, 52), outline=OUT)
d.polygon([(x + 25, y + 14), (x + 30, y + 26), (x + 20, y + 26)], fill=(246, 196, 80))
sand_base(7, 2)  # bones (walkable)
x, y = tile(7, 2)
for (bx, by, ang) in ((14, 18, 1), (30, 32, -1)):
    d.line([(x + bx - 8, y + by - 6 * ang), (x + bx + 8, y + by + 6 * ang)],
           fill=(240, 234, 214), width=5)
    for (ox, oy) in ((-8, -6 * ang), (8, 6 * ang)):
        d.ellipse([x + bx + ox - 4, y + by + oy - 4, x + bx + ox + 4, y + by + oy + 4],
                  fill=(240, 234, 214), outline=(190, 178, 150), width=1)
d.ellipse([x + 34, y + 8, x + 46, y + 20], fill=(240, 234, 214), outline=(190, 178, 150), width=2)
sand_base(8, 2)  # dry tuft (walkable)
x, y = tile(8, 2)
for dx in (-10, -5, 0, 5, 10):
    d.line([(x + 25, y + 42), (x + 25 + dx * 2, y + 14 + abs(dx))], fill=(178, 152, 74), width=3)

# ---- row 3 ----------------------------------------------------------
fill(0, 3, STONE_L)  # temple steps
x, y = tile(0, 3)
for i, yy in enumerate((8, 20, 32)):
    d.rectangle([x, y + yy, x + 49, y + yy + 11], fill=STONE if i % 2 else STONE_L,
                outline=OUT, width=2)
fill(1, 3, STONE)  # gold-trim floor
x, y = tile(1, 3)
d.rectangle([x + 4, y + 4, x + 45, y + 45], outline=GOLD, width=4)
speckle(1, 3, STONE_L, 14, 7)
fill(2, 3, RED)  # carpet
x, y = tile(2, 3)
d.rectangle([x + 5, y, x + 44, y + 49], fill=RED, outline=(130, 52, 44), width=3)
d.rectangle([x + 11, y, x + 38, y + 49], outline=GOLD, width=2)
fill(3, 3, (52, 40, 30))  # dark pit
x, y = tile(3, 3)
d.ellipse([x + 4, y + 8, x + 46, y + 44], fill=(30, 22, 16), outline=OUT, width=3)
sand_base(4, 3)  # plank bridge over sand
x, y = tile(4, 3)
for px in (2, 14, 26, 38):
    d.rectangle([x + px, y + 4, x + px + 10, y + 45], fill=WOOD, outline=OUT, width=2)
sand_base(5, 3, SAND_L)  # dune crest
x, y = tile(5, 3)
d.arc([x - 4, y + 16, x + 54, y + 52], 180, 360, fill=SAND_D, width=4)
sand_base(6, 3)  # pebbles
x, y = tile(6, 3)
r = random.Random(9)
for _ in range(10):
    px, py = x + r.randrange(4, 42), y + r.randrange(4, 42)
    d.ellipse([px, py, px + 7, py + 5], fill=STONE_D, outline=OUT, width=1)
sand_base(7, 3)  # tracks
x, y = tile(7, 3)
for i in range(4):
    d.ellipse([x + 14 + (i % 2) * 14, y + 4 + i * 12, x + 22 + (i % 2) * 14, y + 12 + i * 12],
              fill=SAND_XD)
sand_base(8, 3)  # signpost
x, y = tile(8, 3)
d.rectangle([x + 22, y + 14, x + 28, y + 46], fill=WOOD_D, outline=OUT, width=2)
d.polygon([(x + 10, y + 6), (x + 36, y + 6), (x + 44, y + 13), (x + 36, y + 20), (x + 10, y + 20)],
          fill=WOOD, outline=OUT)
d.line([(x + 16, y + 13), (x + 34, y + 13)], fill=WOOD_D, width=3)

img.save("sprites/desert_tiles.png")
print("wrote sprites/desert_tiles.png", img.size)
