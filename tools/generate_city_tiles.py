#!/usr/bin/env python3
"""Generate sprites/city_tiles.png — original city atlas for Cubism 2.

Layout: 9 columns x 7 rows of 50x50 tiles, no separation.
Row 0 (ground): asphalt, asphalt variant, road dash (horizontal road),
  road dash (vertical road), zebra (vertical stripes), zebra (horizontal
  stripes), sidewalk, sidewalk variant, plaza.
Rows 1-4 (buildings, one roof colour per row): centre, north parapet,
  south parapet, west parapet, east parapet, NW corner, NE corner,
  SW corner, SE corner. Building tiles carry collision in the TileSet,
  so roofs act as solid cover blocks.
Row 5 (street props, solid cover): tree on grass, tree in a sidewalk
  planter, parked car (horizontal), parked car (vertical), shipping
  container, plaza fountain, market stall, hedge planter, crates.
Row 6: park grass variants (in this atlas, not the grass atlas, so the
  whole City TileMapLayer batches into a handful of draw calls).
Deterministic (seeded): python3 tools/generate_city_tiles.py
"""
import random
from PIL import Image, ImageDraw

TILE = 50
COLS = 9
ROWS = 7
SS = 4

ASPHALT = (58, 62, 74)
ASPHALT_LIGHT = (66, 70, 84)
SPECKLE = [(48, 52, 64), (74, 78, 92), (88, 92, 106)]
LINE = (245, 200, 80)
ZEBRA = (232, 236, 240)
SIDEWALK = (168, 172, 180)
SIDEWALK_DARK = (148, 152, 162)
PLAZA = (196, 164, 128)
PLAZA_DARK = (178, 146, 112)

# (roof, roof_dark, parapet, parapet_dark)
ROOFS = [
    ((196, 96, 72), (172, 78, 58), (232, 150, 116), (120, 58, 42)),    # terracotta
    ((64, 150, 150), (50, 128, 130), (120, 196, 190), (34, 92, 96)),  # teal
    ((96, 116, 158), (78, 96, 134), (150, 170, 206), (52, 66, 96)),   # slate blue
    ((214, 168, 84), (190, 146, 66), (242, 204, 130), (140, 104, 44)), # mustard
]


def canvas(color):
    return Image.new("RGBA", (TILE * SS, TILE * SS), color + (255,))


def speckles(draw, rng, colors, count=46, rmax=1.6):
    for _ in range(count):
        x, y = rng.uniform(2, 48), rng.uniform(2, 48)
        r = rng.uniform(0.6, rmax)
        draw.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS],
                     fill=rng.choice(colors) + (255,))


def asphalt(variant):
    rng = random.Random(2000 + variant)
    img = canvas(ASPHALT if variant == 0 else ASPHALT_LIGHT)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, SPECKLE)
    if variant == 1:  # patched repair rectangle + crack
        draw.rectangle([8 * SS, 30 * SS, 34 * SS, 44 * SS], fill=(50, 54, 66, 160))
        pts = [(6, 10), (16, 16), (24, 14), (36, 22), (44, 20)]
        draw.line([(x * SS, y * SS) for x, y in pts], fill=(40, 44, 54, 255), width=SS)
    return img


def road_dash(horizontal):
    img = asphalt(0)
    draw = ImageDraw.Draw(img, "RGBA")
    if horizontal:  # centre line of a horizontal avenue
        draw.rounded_rectangle([7 * SS, 22 * SS, 43 * SS, 28 * SS], radius=3 * SS,
                               fill=LINE + (255,))
    else:
        draw.rounded_rectangle([22 * SS, 7 * SS, 28 * SS, 43 * SS], radius=3 * SS,
                               fill=LINE + (255,))
    return img


def zebra(vertical_stripes):
    img = asphalt(0)
    draw = ImageDraw.Draw(img, "RGBA")
    for i in range(3):
        off = 5 + i * 16
        if vertical_stripes:
            draw.rounded_rectangle([off * SS, 4 * SS, (off + 9) * SS, 46 * SS],
                                   radius=2 * SS, fill=ZEBRA + (235,))
        else:
            draw.rounded_rectangle([4 * SS, off * SS, 46 * SS, (off + 9) * SS],
                                   radius=2 * SS, fill=ZEBRA + (235,))
    return img


def sidewalk(variant):
    rng = random.Random(2100 + variant)
    img = canvas(SIDEWALK if variant == 0 else SIDEWALK_DARK)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [(156, 160, 170), (182, 186, 194)], count=30, rmax=1.2)
    # Slab seams on the tile border so a sidewalk reads as paving.
    draw.line([(0, 1 * SS), (TILE * SS, 1 * SS)], fill=(128, 132, 142, 255), width=2 * SS)
    draw.line([(1 * SS, 0), (1 * SS, TILE * SS)], fill=(128, 132, 142, 255), width=2 * SS)
    return img


def plaza():
    rng = random.Random(2200)
    img = canvas(PLAZA)
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rectangle([25 * SS, 0, TILE * SS, 25 * SS], fill=PLAZA_DARK + (255,))
    draw.rectangle([0, 25 * SS, 25 * SS, TILE * SS], fill=PLAZA_DARK + (255,))
    speckles(draw, rng, [(206, 176, 140), (168, 136, 102)], count=26, rmax=1.2)
    draw.line([(0, 1 * SS), (TILE * SS, 1 * SS)], fill=(150, 120, 88, 255), width=2 * SS)
    draw.line([(1 * SS, 0), (1 * SS, TILE * SS)], fill=(150, 120, 88, 255), width=2 * SS)
    return img


def roof_tile(colors, edges, seed):
    """edges: subset of 'N','S','W','E' that get a parapet + drop shadow."""
    roof, roof_dark, parapet, parapet_dark = colors
    rng = random.Random(seed)
    img = canvas(roof)
    draw = ImageDraw.Draw(img, "RGBA")
    # Roof panel seams.
    draw.line([(0, 25 * SS), (TILE * SS, 25 * SS)], fill=roof_dark + (140,), width=SS)
    draw.line([(25 * SS, 0), (25 * SS, TILE * SS)], fill=roof_dark + (140,), width=SS)
    speckles(draw, rng, [roof_dark], count=18, rmax=1.3)
    band = 9  # parapet thickness in tile px
    if "N" in edges:
        draw.rectangle([0, 0, TILE * SS, band * SS], fill=parapet + (255,))
        draw.rectangle([0, band * SS, TILE * SS, (band + 3) * SS], fill=parapet_dark + (160,))
    if "S" in edges:
        draw.rectangle([0, (TILE - band) * SS, TILE * SS, TILE * SS], fill=parapet + (255,))
        draw.rectangle([0, (TILE - band - 3) * SS, TILE * SS, (TILE - band) * SS],
                       fill=parapet_dark + (160,))
    if "W" in edges:
        draw.rectangle([0, 0, band * SS, TILE * SS], fill=parapet + (255,))
        draw.rectangle([band * SS, 0, (band + 3) * SS, TILE * SS], fill=parapet_dark + (160,))
    if "E" in edges:
        draw.rectangle([(TILE - band) * SS, 0, TILE * SS, TILE * SS], fill=parapet + (255,))
        draw.rectangle([(TILE - band - 3) * SS, 0, (TILE - band) * SS, TILE * SS],
                       fill=parapet_dark + (160,))
    return img


GRASS = (92, 168, 84)
GRASS_DARK = (74, 146, 70)
LEAF = [(52, 138, 66), (70, 162, 78), (96, 186, 92), (40, 116, 56)]
TRUNK = (110, 76, 48)


def _shadow(draw, box):
    draw.ellipse([c * SS for c in box], fill=(0, 0, 0, 70))


def _canopy(draw, rng, cx=25, cy=24, r=19):
    _shadow(draw, [cx - r + 3, cy - r + 7, cx + r + 3, cy + r + 7])
    for _ in range(46):
        a = rng.uniform(0, 6.283)
        d = rng.uniform(0, r - 6)
        x, y = cx + d * __import__("math").cos(a), cy + d * __import__("math").sin(a)
        rr = rng.uniform(4.5, 8.5)
        draw.ellipse([(x - rr) * SS, (y - rr) * SS, (x + rr) * SS, (y + rr) * SS],
                     fill=rng.choice(LEAF) + (255,))
    draw.ellipse([(cx - 3) * SS, (cy - 3) * SS, (cx + 3) * SS, (cy + 3) * SS],
                 fill=TRUNK + (255,))


def tree_grass():
    rng = random.Random(4100)
    img = canvas(GRASS)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [GRASS_DARK, (116, 192, 100)], count=36, rmax=1.4)
    _canopy(draw, rng)
    return img


def tree_planter():
    rng = random.Random(4200)
    img = sidewalk(0)
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rounded_rectangle([7 * SS, 7 * SS, 43 * SS, 43 * SS], radius=4 * SS,
                           fill=(150, 104, 72, 255), outline=(104, 70, 46, 255), width=2 * SS)
    draw.rounded_rectangle([11 * SS, 11 * SS, 39 * SS, 39 * SS], radius=3 * SS,
                           fill=(96, 70, 48, 255))
    _canopy(draw, rng, r=17)
    return img


CAR_COLOURS = [(214, 84, 72), (72, 128, 200), (240, 190, 70), (90, 190, 170)]


def car(horizontal, seed=4300):
    rng = random.Random(seed)
    img = canvas(ASPHALT)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, SPECKLE, count=26)
    body = CAR_COLOURS[seed % len(CAR_COLOURS)]
    dark = tuple(int(c * 0.72) for c in body)
    # Drawn facing right, rotated for the vertical variant.
    _shadow(draw, [4, 13, 48, 40])
    draw.rounded_rectangle([3 * SS, 11 * SS, 47 * SS, 39 * SS], radius=9 * SS,
                           fill=body + (255,), outline=dark + (255,), width=2 * SS)
    draw.rounded_rectangle([15 * SS, 14 * SS, 34 * SS, 36 * SS], radius=6 * SS,
                           fill=(52, 72, 96, 255))  # glass cabin
    draw.rounded_rectangle([19 * SS, 16 * SS, 30 * SS, 34 * SS], radius=4 * SS,
                           fill=body + (255,))  # roof
    draw.rectangle([40 * SS, 14 * SS, 45 * SS, 19 * SS], fill=(250, 240, 180, 255))
    draw.rectangle([40 * SS, 31 * SS, 45 * SS, 36 * SS], fill=(250, 240, 180, 255))
    draw.rectangle([4 * SS, 14 * SS, 8 * SS, 19 * SS], fill=(200, 60, 60, 255))
    draw.rectangle([4 * SS, 31 * SS, 8 * SS, 36 * SS], fill=(200, 60, 60, 255))
    for wx, wy in [(10, 9), (36, 9), (10, 37), (36, 37)]:
        draw.rounded_rectangle([wx * SS, wy * SS, (wx + 8) * SS, (wy + 5) * SS],
                               radius=2 * SS, fill=(34, 34, 40, 255))
    if not horizontal:
        img = img.rotate(90, resample=Image.BICUBIC)
    return img


def container():
    rng = random.Random(4400)
    img = canvas(SIDEWALK_DARK)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [(156, 160, 170)], count=20)
    _shadow(draw, [3, 10, 49, 44])
    base = (196, 110, 58)
    draw.rounded_rectangle([2 * SS, 8 * SS, 48 * SS, 42 * SS], radius=2 * SS,
                           fill=base + (255,), outline=(130, 70, 36, 255), width=2 * SS)
    for x in range(8, 46, 6):  # corrugation ribs
        draw.line([(x * SS, 10 * SS), (x * SS, 40 * SS)], fill=(164, 88, 44, 255), width=2 * SS)
        draw.line([((x + 2) * SS, 10 * SS), ((x + 2) * SS, 40 * SS)],
                  fill=(224, 140, 84, 255), width=SS)
    return img


def fountain():
    rng = random.Random(4500)
    img = plaza()
    draw = ImageDraw.Draw(img, "RGBA")
    _shadow(draw, [5, 8, 47, 46])
    draw.ellipse([4 * SS, 4 * SS, 46 * SS, 46 * SS], fill=(168, 174, 184, 255),
                 outline=(120, 128, 140, 255), width=2 * SS)
    draw.ellipse([9 * SS, 9 * SS, 41 * SS, 41 * SS], fill=(86, 178, 214, 255))
    draw.ellipse([14 * SS, 14 * SS, 36 * SS, 36 * SS], fill=(120, 204, 232, 255))
    speckles(draw, rng, [(210, 244, 252)], count=22, rmax=1.3)
    draw.ellipse([20 * SS, 20 * SS, 30 * SS, 30 * SS], fill=(168, 174, 184, 255),
                 outline=(120, 128, 140, 255), width=SS)
    draw.ellipse([23 * SS, 23 * SS, 27 * SS, 27 * SS], fill=(240, 250, 255, 255))
    return img


def market_stall():
    rng = random.Random(4600)
    img = plaza()
    draw = ImageDraw.Draw(img, "RGBA")
    _shadow(draw, [4, 9, 48, 45])
    draw.rounded_rectangle([5 * SS, 8 * SS, 45 * SS, 42 * SS], radius=2 * SS,
                           fill=(140, 96, 60, 255), outline=(98, 64, 38, 255), width=2 * SS)
    stripe = [(216, 84, 84), (246, 240, 228)]
    for i, x in enumerate(range(5, 45, 8)):  # awning stripes
        draw.rectangle([x * SS, 8 * SS, min(x + 8, 45) * SS, 30 * SS],
                       fill=stripe[i % 2] + (255,))
    draw.rectangle([5 * SS, 30 * SS, 45 * SS, 42 * SS], fill=(168, 120, 76, 255))
    for _ in range(14):  # produce dots on the counter
        x, y = rng.uniform(8, 42), rng.uniform(32, 40)
        draw.ellipse([(x - 2) * SS, (y - 2) * SS, (x + 2) * SS, (y + 2) * SS],
                     fill=rng.choice([(232, 120, 60), (120, 196, 90), (220, 70, 70)]) + (255,))
    return img


def hedge():
    rng = random.Random(4700)
    img = sidewalk(1)
    draw = ImageDraw.Draw(img, "RGBA")
    _shadow(draw, [4, 12, 48, 42])
    draw.rounded_rectangle([4 * SS, 10 * SS, 46 * SS, 40 * SS], radius=3 * SS,
                           fill=(150, 104, 72, 255), outline=(104, 70, 46, 255), width=2 * SS)
    for _ in range(40):
        x, y = rng.uniform(9, 41), rng.uniform(14, 36)
        rr = rng.uniform(3.5, 6.5)
        draw.ellipse([(x - rr) * SS, (y - rr) * SS, (x + rr) * SS, (y + rr) * SS],
                     fill=rng.choice(LEAF) + (255,))
    return img


def crates():
    rng = random.Random(4800)
    img = canvas(SIDEWALK_DARK)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [(156, 160, 170)], count=18)
    _shadow(draw, [4, 10, 48, 46])
    for x, y, s in [(5, 18, 24), (27, 12, 20), (14, 30, 18)]:
        draw.rectangle([x * SS, y * SS, (x + s) * SS, (y + s - 4) * SS],
                       fill=(178, 138, 88, 255), outline=(120, 88, 52, 255), width=2 * SS)
        draw.line([(x * SS, y * SS), ((x + s) * SS, (y + s - 4) * SS)],
                  fill=(140, 104, 62, 255), width=2 * SS)
        draw.line([((x + s) * SS, y * SS), (x * SS, (y + s - 4) * SS)],
                  fill=(140, 104, 62, 255), width=2 * SS)
    return img


def park_grass(variant):
    # Matches the Island grass palette so parks read as the same world.
    rng = random.Random(4900 + variant)
    base = [(37, 169, 93), (34, 160, 86), (42, 178, 98), (31, 152, 80)][variant % 4]
    img = canvas(base)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, rng, [(26, 138, 70), (64, 196, 112), (48, 182, 100)],
             count=40, rmax=1.3)
    for _ in range(26):  # grass blades
        x, y = rng.uniform(3, 47), rng.uniform(6, 48)
        h = rng.uniform(4, 8)
        draw.line([(x * SS, y * SS), ((x + rng.uniform(-1.5, 1.5)) * SS, (y - h) * SS)],
                  fill=rng.choice([(24, 130, 64), (80, 208, 120)]) + (255,), width=SS)
    if variant == 7:  # flower patch
        for _ in range(7):
            x, y = rng.uniform(6, 44), rng.uniform(6, 44)
            draw.ellipse([(x - 2) * SS, (y - 2) * SS, (x + 2) * SS, (y + 2) * SS],
                         fill=rng.choice([(250, 220, 90), (250, 250, 250), (244, 150, 180)]) + (255,))
    return img


def main():
    atlas = Image.new("RGBA", (TILE * COLS, TILE * ROWS))
    ground = [asphalt(0), asphalt(1), road_dash(True), road_dash(False),
              zebra(True), zebra(False), sidewalk(0), sidewalk(1), plaza()]
    for col, img in enumerate(ground):
        atlas.paste(img.resize((TILE, TILE), Image.LANCZOS), (col * TILE, 0))
    edge_sets = ["", "N", "S", "W", "E", "NW", "NE", "SW", "SE"]
    for row, colors in enumerate(ROOFS, start=1):
        for col, edges in enumerate(edge_sets):
            img = roof_tile(colors, edges, seed=3000 + row * 100 + col)
            atlas.paste(img.resize((TILE, TILE), Image.LANCZOS),
                        (col * TILE, row * TILE))
    props = [tree_grass(), tree_planter(), car(True), car(False, seed=4301),
             container(), fountain(), market_stall(), hedge(), crates()]
    for col, img in enumerate(props):
        atlas.paste(img.resize((TILE, TILE), Image.LANCZOS), (col * TILE, 5 * TILE))
    for col in range(8):
        atlas.paste(park_grass(col).resize((TILE, TILE), Image.LANCZOS),
                    (col * TILE, 6 * TILE))
    atlas.save("sprites/city_tiles.png")
    print("wrote sprites/city_tiles.png", atlas.size)


if __name__ == "__main__":
    main()
