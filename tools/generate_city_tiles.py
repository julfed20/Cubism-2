#!/usr/bin/env python3
"""Generate sprites/city_tiles.png — original city atlas for Cubism 2.

Layout: 9 columns x 5 rows of 50x50 tiles, no separation.
Row 0 (ground): asphalt, asphalt variant, road dash (horizontal road),
  road dash (vertical road), zebra (vertical stripes), zebra (horizontal
  stripes), sidewalk, sidewalk variant, plaza.
Rows 1-4 (buildings, one roof colour per row): centre, north parapet,
  south parapet, west parapet, east parapet, NW corner, NE corner,
  SW corner, SE corner. Building tiles carry collision in the TileSet,
  so roofs act as solid cover blocks.
Deterministic (seeded): python3 tools/generate_city_tiles.py
"""
import random
from PIL import Image, ImageDraw

TILE = 50
COLS = 9
ROWS = 5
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
    atlas.save("sprites/city_tiles.png")
    print("wrote sprites/city_tiles.png", atlas.size)


if __name__ == "__main__":
    main()
