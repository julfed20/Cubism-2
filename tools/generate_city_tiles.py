#!/usr/bin/env python3
"""Generate sprites/city_tiles.png — original city atlas for Cubism 2.
After regenerating, re-run tools/bake_obstacle_outlines.py so the
black silhouette outlines are painted back into the atlas.

Layout: 9 columns x 13 rows of 50x50 tiles, no separation.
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
Row 12 (map boundary, roadworks): striped barrier H/V, cones on dug
  asphalt, road-closed sign, concrete blocks, mesh fence H/V,
  excavator, pipe stack. All solid: avenue exits end in roadworks,
  not in the void.
Deterministic (seeded): python3 tools/generate_city_tiles.py
"""
import random
from PIL import Image, ImageDraw

TILE = 50
COLS = 9
ROWS = 13
SS = 4

ASPHALT = (76, 82, 96)
ASPHALT_LIGHT = (86, 92, 106)
SPECKLE = [(48, 52, 64), (74, 78, 92), (88, 92, 106)]
LINE = (233, 180, 76)
ZEBRA = (243, 234, 210)
SIDEWALK = (181, 175, 164)
SIDEWALK_DARK = (160, 154, 144)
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



# --- Rows 7-11: shopfronts, parking, roof details, park extras, cars ---
def shopfront(variant):
    img = canvas((238, 226, 208)); draw = ImageDraw.Draw(img, "RGBA")
    awnings = [(216,84,84),(64,170,170),(240,190,70),(90,140,220),(230,120,180),
               (120,200,110),(240,140,60),(150,120,220),(70,190,220)]
    c = awnings[variant]
    draw.rectangle([0,0,TILE*SS,14*SS], fill=c+(255,))  # sign band
    for x in range(4,48,8):
        draw.rectangle([x*SS,3*SS,(x+4)*SS,11*SS], fill=(255,255,255,220))
    if variant == 7:  # shutter
        draw.rectangle([4*SS,16*SS,46*SS,48*SS], fill=(150,156,166,255))
        for y in range(20,48,5):
            draw.line([(4*SS,y*SS),(46*SS,y*SS)], fill=(118,124,136,255), width=SS)
    elif variant == 8:  # mall glass entrance
        draw.rectangle([2*SS,14*SS,48*SS,50*SS], fill=(110,200,230,255))
        for x in range(2,50,8):
            draw.line([(x*SS,14*SS),(x*SS,50*SS)], fill=(240,250,255,255), width=2*SS)
        draw.rectangle([18*SS,30*SS,32*SS,50*SS], fill=(70,150,190,255))
    else:
        draw.rectangle([4*SS,18*SS,30*SS,46*SS], fill=(120,205,235,255),
                       outline=(80,90,105,255), width=2*SS)  # window
        draw.line([(8*SS,44*SS),(24*SS,20*SS)], fill=(235,250,255,200), width=3*SS)
        draw.rectangle([34*SS,18*SS,46*SS,48*SS], fill=(110,76,50,255),
                       outline=(78,52,34,255), width=2*SS)  # door
        draw.ellipse([41*SS,31*SS,44*SS,34*SS], fill=(245,200,80,255))
        # striped awning over window
        for i,x in enumerate(range(2,32,6)):
            draw.polygon([(x*SS,14*SS),((x+6)*SS,14*SS),((x+4)*SS,20*SS),((x+2)*SS,20*SS)],
                         fill=(c if i%2==0 else (246,240,228))+(255,))
    return img

def parking(variant):
    img = asphalt(0); draw = ImageDraw.Draw(img, "RGBA")
    W=(240,244,248,255); Y=(245,200,80,255)
    if variant == 0:  # bay, horizontal row
        draw.line([(2*SS,2*SS),(2*SS,48*SS)], fill=W, width=2*SS)
        draw.line([(48*SS,2*SS),(48*SS,48*SS)], fill=W, width=2*SS)
        draw.line([(2*SS,48*SS),(48*SS,48*SS)], fill=W, width=2*SS)
    elif variant == 1:
        draw.line([(2*SS,2*SS),(48*SS,2*SS)], fill=W, width=2*SS)
        draw.line([(2*SS,48*SS),(48*SS,48*SS)], fill=W, width=2*SS)
        draw.line([(48*SS,2*SS),(48*SS,48*SS)], fill=W, width=2*SS)
    elif variant == 2:  # arrow
        draw.polygon([(25*SS,6*SS),(38*SS,26*SS),(29*SS,26*SS),(29*SS,44*SS),
                      (21*SS,44*SS),(21*SS,26*SS),(12*SS,26*SS)], fill=W)
    elif variant == 3:  # disabled bay
        draw.rectangle([3*SS,3*SS,47*SS,47*SS], outline=(90,160,240,255), width=2*SS)
        draw.ellipse([18*SS,8*SS,32*SS,22*SS], fill=(90,160,240,255))
        draw.rectangle([21*SS,22*SS,29*SS,38*SS], fill=(90,160,240,255))
    elif variant == 4:  # island with shrub
        rng=random.Random(5100)
        draw.rounded_rectangle([3*SS,3*SS,47*SS,47*SS], radius=6*SS,
            fill=(190,194,200,255), outline=(140,146,156,255), width=2*SS)
        draw.rounded_rectangle([8*SS,8*SS,42*SS,42*SS], radius=5*SS, fill=(96,70,48,255))
        _canopy(draw, rng, r=15)
    elif variant == 5:  # diagonal hatch
        for i in range(-2,6):
            draw.line([((i*12)*SS,50*SS),((i*12+50)*SS,0)], fill=Y, width=3*SS)
    elif variant == 6:  # speed bump
        draw.rectangle([0,20*SS,50*SS,30*SS], fill=(240,200,70,255))
        for x in range(0,50,10):
            draw.rectangle([x*SS,20*SS,(x+5)*SS,30*SS], fill=(50,52,60,255))
    elif variant == 7:  # P sign
        draw.rectangle([22*SS,24*SS,28*SS,48*SS], fill=(120,126,136,255))
        draw.rounded_rectangle([8*SS,3*SS,42*SS,27*SS], radius=3*SS,
            fill=(50,110,210,255), outline=(255,255,255,255), width=2*SS)
        draw.rectangle([17*SS,8*SS,23*SS,22*SS], fill=(255,255,255,255))
        draw.rectangle([17*SS,8*SS,32*SS,14*SS], fill=(255,255,255,255))
        draw.rectangle([26*SS,11*SS,32*SS,17*SS], fill=(255,255,255,255))
    else:  # oil stain
        rng=random.Random(5200)
        for _ in range(8):
            x,y=rng.uniform(10,40),rng.uniform(12,38); r=rng.uniform(4,10)
            draw.ellipse([(x-r)*SS,(y-r/2)*SS,(x+r)*SS,(y+r/2)*SS], fill=(38,40,48,170))
    return img

def roof_detail(variant):
    roofs=[(196,96,72),(64,150,150),(96,116,158),(214,168,84)]
    img=canvas(roofs[variant%4]); draw=ImageDraw.Draw(img,"RGBA")
    draw.line([(0,25*SS),(50*SS,25*SS)], fill=(0,0,0,50), width=SS)
    if variant==0:  # AC units
        for x,y in [(6,8),(28,26)]:
            draw.rounded_rectangle([x*SS,y*SS,(x+18)*SS,(y+16)*SS],radius=2*SS,
                fill=(205,212,220,255),outline=(140,148,160,255),width=2*SS)
            draw.ellipse([(x+4)*SS,(y+3)*SS,(x+14)*SS,(y+13)*SS],outline=(120,128,140,255),width=2*SS)
    elif variant==1:  # vent fan
        draw.ellipse([8*SS,8*SS,42*SS,42*SS],fill=(190,198,208,255),outline=(130,138,150,255),width=2*SS)
        for a in range(0,360,60):
            import math
            draw.line([(25*SS,25*SS),((25+14*math.cos(math.radians(a)))*SS,(25+14*math.sin(math.radians(a)))*SS)],fill=(110,118,130,255),width=3*SS)
    elif variant==2:  # solar panels
        for x in [4,27]:
            draw.rectangle([x*SS,8*SS,(x+20)*SS,42*SS],fill=(40,80,160,255),outline=(200,220,245,255),width=2*SS)
            for yy in range(16,42,8):
                draw.line([(x*SS,yy*SS),((x+20)*SS,yy*SS)],fill=(120,180,235,255),width=SS)
    elif variant==3:  # skylight
        draw.rounded_rectangle([8*SS,10*SS,42*SS,40*SS],radius=3*SS,fill=(150,220,245,255),outline=(240,250,255,255),width=2*SS)
        draw.line([(14*SS,38*SS),(34*SS,12*SS)],fill=(255,255,255,210),width=4*SS)
    elif variant==4:  # antenna
        draw.ellipse([18*SS,18*SS,32*SS,32*SS],fill=(90,96,108,255))
        draw.line([(25*SS,25*SS),(25*SS,4*SS)],fill=(60,64,74,255),width=2*SS)
        for y,w in [(10,12),(16,9),(22,6)]:
            draw.line([((25-w)*SS,y*SS),((25+w)*SS,y*SS)],fill=(60,64,74,255),width=2*SS)
        draw.ellipse([22*SS,2*SS,28*SS,8*SS],fill=(235,70,70,255))
    elif variant==5:  # hatch
        draw.rectangle([10*SS,10*SS,40*SS,40*SS],fill=(120,126,138,255),outline=(80,86,98,255),width=2*SS)
        draw.rectangle([15*SS,15*SS,35*SS,35*SS],outline=(170,178,190,255),width=2*SS)
        draw.ellipse([22*SS,22*SS,28*SS,28*SS],fill=(245,200,80,255))
    elif variant==6:  # pipes
        for y in [14,25,36]:
            draw.rounded_rectangle([3*SS,(y-4)*SS,47*SS,(y+4)*SS],radius=4*SS,fill=(170,178,190,255),outline=(120,128,140,255),width=SS)
        for x in [12,25,38]:
            draw.rectangle([x*SS,8*SS,(x+4)*SS,42*SS],fill=(140,148,160,255))
    elif variant==7:  # water tank
        draw.ellipse([7*SS,7*SS,43*SS,43*SS],fill=(176,120,80,255),outline=(128,84,54,255),width=2*SS)
        draw.ellipse([14*SS,14*SS,36*SS,36*SS],outline=(210,160,115,255),width=2*SS)
        draw.polygon([(25*SS,14*SS),(36*SS,32*SS),(14*SS,32*SS)],fill=(196,140,96,255))
    else:  # helipad
        draw.ellipse([4*SS,4*SS,46*SS,46*SS],outline=(250,240,180,255),width=3*SS)
        draw.rectangle([16*SS,13*SS,21*SS,37*SS],fill=(250,240,180,255))
        draw.rectangle([29*SS,13*SS,34*SS,37*SS],fill=(250,240,180,255))
        draw.rectangle([16*SS,22*SS,34*SS,27*SS],fill=(250,240,180,255))
    return img

def park_extra(variant):
    rng=random.Random(5300+variant)
    if variant==0:  # pond
        img=park_grass(1); draw=ImageDraw.Draw(img,"RGBA")
        draw.ellipse([2*SS,6*SS,48*SS,44*SS],fill=(86,178,214,255),outline=(196,178,138,255),width=3*SS)
        draw.ellipse([10*SS,13*SS,40*SS,37*SS],fill=(120,204,232,255))
        speckles(draw,rng,[(220,248,255)],count=16,rmax=1.2)
        return img
    if variant==1:  # flowerbed
        img=park_grass(2); draw=ImageDraw.Draw(img,"RGBA")
        draw.rounded_rectangle([5*SS,8*SS,45*SS,42*SS],radius=8*SS,fill=(96,70,48,255))
        for _ in range(26):
            x,y=rng.uniform(9,41),rng.uniform(12,38)
            draw.ellipse([(x-2.4)*SS,(y-2.4)*SS,(x+2.4)*SS,(y+2.4)*SS],
                fill=rng.choice([(244,110,150),(250,220,90),(250,250,250),(180,130,240),(240,120,80)])+(255,))
        return img
    if variant==2:  # bench on path
        img=sidewalk(0); draw=ImageDraw.Draw(img,"RGBA")
        for y in [12,20,28]:
            draw.rounded_rectangle([6*SS,y*SS,44*SS,(y+6)*SS],radius=2*SS,fill=(150,104,66,255),outline=(104,70,44,255),width=SS)
        return img
    if variant==3:  # lamp
        img=sidewalk(1); draw=ImageDraw.Draw(img,"RGBA")
        draw.ellipse([12*SS,12*SS,38*SS,38*SS],fill=(250,240,180,90))
        draw.ellipse([19*SS,19*SS,31*SS,31*SS],fill=(70,76,88,255))
        draw.ellipse([21*SS,21*SS,29*SS,29*SS],fill=(255,246,200,255))
        return img
    if variant==4:  # playground
        img=canvas((240,190,110)); draw=ImageDraw.Draw(img,"RGBA")
        speckles(draw,rng,[(220,168,92),(252,212,140)],count=30,rmax=1.2)
        draw.polygon([(8*SS,40*SS),(24*SS,12*SS),(30*SS,12*SS),(18*SS,40*SS)],fill=(230,90,80,255))  # slide
        draw.rectangle([30*SS,10*SS,44*SS,16*SS],fill=(80,150,220,255))
        draw.line([(33*SS,16*SS),(33*SS,34*SS)],fill=(90,96,108,255),width=2*SS)
        draw.line([(41*SS,16*SS),(41*SS,34*SS)],fill=(90,96,108,255),width=2*SS)
        draw.rectangle([29*SS,32*SS,45*SS,36*SS],fill=(240,190,70,255))
        return img
    if variant==5:  # sports court
        img=canvas((84,150,110)); draw=ImageDraw.Draw(img,"RGBA")
        draw.rectangle([3*SS,3*SS,47*SS,47*SS],outline=(245,248,250,255),width=2*SS)
        draw.line([(25*SS,3*SS),(25*SS,47*SS)],fill=(245,248,250,255),width=2*SS)
        draw.ellipse([16*SS,16*SS,34*SS,34*SS],outline=(245,248,250,255),width=2*SS)
        return img
    if variant==6:  # gazebo
        img=park_grass(0); draw=ImageDraw.Draw(img,"RGBA")
        _shadow(draw,[6,10,48,46])
        draw.polygon([(25*SS,4*SS),(46*SS,20*SS),(40*SS,44*SS),(10*SS,44*SS),(4*SS,20*SS)],fill=(196,96,72,255),outline=(140,64,46,255))
        draw.polygon([(25*SS,12*SS),(38*SS,22*SS),(34*SS,38*SS),(16*SS,38*SS),(12*SS,22*SS)],fill=(222,130,100,255))
        draw.ellipse([21*SS,21*SS,29*SS,29*SS],fill=(250,230,190,255))
        return img
    if variant==7:  # billboard
        img=sidewalk(0); draw=ImageDraw.Draw(img,"RGBA")
        draw.rectangle([22*SS,30*SS,28*SS,48*SS],fill=(110,116,128,255))
        draw.rounded_rectangle([3*SS,5*SS,47*SS,32*SS],radius=2*SS,fill=(250,250,252,255),outline=(90,96,108,255),width=2*SS)
        draw.rectangle([7*SS,9*SS,30*SS,17*SS],fill=(240,140,60,255))
        draw.rectangle([7*SS,20*SS,43*SS,24*SS],fill=(90,160,220,255))
        draw.ellipse([34*SS,8*SS,44*SS,18*SS],fill=(250,220,90,255))
        return img
    # bus stop
    img=sidewalk(1); draw=ImageDraw.Draw(img,"RGBA")
    draw.rounded_rectangle([5*SS,8*SS,45*SS,20*SS],radius=3*SS,fill=(70,170,180,255),outline=(44,120,128,255),width=2*SS)
    draw.rectangle([8*SS,20*SS,42*SS,38*SS],fill=(170,220,240,180),outline=(120,150,170,255),width=SS)
    draw.rectangle([10*SS,38*SS,40*SS,43*SS],fill=(150,104,66,255))
    return img

def car_extra(variant):
    # variants: colour cars H/V, van, truck, police, taxi
    seeds=[4400,4401,4402,4403]
    if variant<4:
        return car(variant%2==0, seed=seeds[variant])
    img=canvas(ASPHALT); draw=ImageDraw.Draw(img,"RGBA")
    speckles(draw,random.Random(5400+variant),SPECKLE,count=22)
    _shadow(draw,[3,12,49,41])
    if variant==4:  # van
        draw.rounded_rectangle([3*SS,9*SS,47*SS,41*SS],radius=6*SS,fill=(238,240,244,255),outline=(160,166,178,255),width=2*SS)
        draw.rectangle([36*SS,13*SS,45*SS,37*SS],fill=(52,72,96,255))
        draw.rectangle([8*SS,13*SS,32*SS,37*SS],outline=(190,196,206,255),width=2*SS)
    elif variant==5:  # truck with cargo
        draw.rectangle([3*SS,7*SS,32*SS,43*SS],fill=(210,214,220,255),outline=(150,156,168,255),width=2*SS)
        for x in range(8,32,6):
            draw.line([(x*SS,9*SS),(x*SS,41*SS)],fill=(178,184,194,255),width=SS)
        draw.rounded_rectangle([33*SS,11*SS,48*SS,39*SS],radius=5*SS,fill=(214,84,72,255),outline=(150,56,48,255),width=2*SS)
        draw.rectangle([40*SS,15*SS,46*SS,35*SS],fill=(52,72,96,255))
    elif variant==6:  # police
        draw.rounded_rectangle([3*SS,11*SS,47*SS,39*SS],radius=9*SS,fill=(245,247,250,255),outline=(60,66,80,255),width=2*SS)
        draw.rectangle([3*SS,11*SS,15*SS,39*SS],fill=(50,70,140,255))
        draw.rectangle([35*SS,11*SS,47*SS,39*SS],fill=(50,70,140,255))
        draw.rounded_rectangle([17*SS,15*SS,33*SS,35*SS],radius=5*SS,fill=(52,72,96,255))
        draw.rectangle([20*SS,21*SS,25*SS,29*SS],fill=(235,70,70,255))
        draw.rectangle([25*SS,21*SS,30*SS,29*SS],fill=(70,130,240,255))
    elif variant==7:  # taxi
        draw.rounded_rectangle([3*SS,11*SS,47*SS,39*SS],radius=9*SS,fill=(250,200,50,255),outline=(190,150,36,255),width=2*SS)
        draw.rounded_rectangle([15*SS,14*SS,34*SS,36*SS],radius=6*SS,fill=(52,72,96,255))
        draw.rectangle([20*SS,20*SS,29*SS,30*SS],fill=(250,250,250,255))
        for x in range(5,46,6):
            draw.rectangle([x*SS,35*SS,(x+3)*SS,38*SS],fill=(40,42,50,255))
    else:  # bus
        draw.rounded_rectangle([2*SS,7*SS,48*SS,43*SS],radius=7*SS,fill=(90,190,170,255),outline=(58,140,124,255),width=2*SS)
        for x in range(6,40,8):
            draw.rectangle([x*SS,11*SS,(x+6)*SS,20*SS],fill=(150,220,240,255))
            draw.rectangle([x*SS,30*SS,(x+6)*SS,39*SS],fill=(150,220,240,255))
        draw.rectangle([41*SS,12*SS,47*SS,38*SS],fill=(52,72,96,255))
    return img


def roadworks(variant):
    """Row 12: boundary roadworks tiles, all solid cover."""
    img = canvas(ASPHALT)
    draw = ImageDraw.Draw(img, "RGBA")
    speckles(draw, random.Random(5600 + variant), SPECKLE, count=26)
    _shadow(draw, [3, 34, 47, 46])
    orange = (245, 130, 40, 255)
    white = (245, 247, 250, 255)
    dark = (52, 58, 70, 255)
    if variant in (0, 1):  # striped barrier, horizontal / vertical
        if variant == 0:
            draw.rounded_rectangle([2*SS, 18*SS, 48*SS, 32*SS], radius=3*SS,
                                   fill=white, outline=dark, width=2*SS)
            for x in range(-6, 48, 14):
                draw.polygon([(x*SS, 32*SS), ((x+7)*SS, 32*SS),
                              ((x+13)*SS, 18*SS), ((x+6)*SS, 18*SS)],
                             fill=orange)
            draw.rectangle([2*SS, 18*SS, 48*SS, 32*SS], outline=dark, width=2*SS)
            for x in (7, 40):
                draw.rectangle([x*SS, 32*SS, (x+4)*SS, 45*SS], fill=dark)
                draw.rectangle([(x-3)*SS, 43*SS, (x+7)*SS, 46*SS], fill=dark)
        else:
            draw.rounded_rectangle([18*SS, 2*SS, 32*SS, 48*SS], radius=3*SS,
                                   fill=white, outline=dark, width=2*SS)
            for y in range(-6, 48, 14):
                draw.polygon([(18*SS, y*SS), (18*SS, (y+7)*SS),
                              (32*SS, (y+13)*SS), (32*SS, (y+6)*SS)],
                             fill=orange)
            draw.rectangle([18*SS, 2*SS, 32*SS, 48*SS], outline=dark, width=2*SS)
            for y in (7, 40):
                draw.rectangle([32*SS, y*SS, 45*SS, (y+4)*SS], fill=dark)
    elif variant == 2:  # cones on dug-up asphalt
        draw.ellipse([4*SS, 22*SS, 46*SS, 46*SS], fill=(120, 92, 64, 255))
        speckles(draw, random.Random(5602), [(96, 72, 48), (150, 118, 82)],
                 count=30)
        for cx, cy in [(13, 30), (27, 24), (39, 34)]:
            draw.polygon([((cx-6)*SS, cy*SS), ((cx+6)*SS, cy*SS),
                          (cx*SS, (cy-17)*SS)], fill=orange)
            draw.polygon([((cx-3.4)*SS, (cy-7)*SS), ((cx+3.4)*SS, (cy-7)*SS),
                          ((cx+2.2)*SS, (cy-12)*SS), ((cx-2.2)*SS, (cy-12)*SS)],
                         fill=white)
            draw.rectangle([(cx-7)*SS, cy*SS, (cx+7)*SS, (cy+3)*SS],
                           fill=(214, 102, 28, 255))
    elif variant == 3:  # road-closed sign
        draw.rectangle([23*SS, 26*SS, 27*SS, 46*SS], fill=(120, 126, 138, 255))
        draw.rounded_rectangle([6*SS, 5*SS, 44*SS, 28*SS], radius=3*SS,
                               fill=white, outline=(214, 64, 52, 255), width=3*SS)
        draw.ellipse([12*SS, 9*SS, 24*SS, 21*SS], outline=(214, 64, 52, 255),
                     width=3*SS)
        draw.line([14*SS, 19*SS, 22*SS, 11*SS], fill=(214, 64, 52, 255),
                  width=3*SS)
        for i, w in enumerate((12, 9, 13)):  # text lines, no fake letters
            y = 11 + i * 6
            draw.rounded_rectangle([28*SS, y*SS, (28+w)*SS, (y+3)*SS],
                                   radius=SS, fill=dark)
        draw.polygon([(10*SS, 46*SS), (20*SS, 46*SS), (15*SS, 34*SS)],
                     fill=orange)
        draw.polygon([(32*SS, 46*SS), (42*SS, 46*SS), (37*SS, 34*SS)],
                     fill=orange)
    elif variant == 4:  # concrete jersey blocks
        for y in (8, 28):
            draw.rounded_rectangle([3*SS, y*SS, 47*SS, (y+15)*SS],
                                   radius=3*SS, fill=(176, 182, 192, 255),
                                   outline=(120, 126, 138, 255), width=2*SS)
            draw.rectangle([3*SS, (y+5)*SS, 47*SS, (y+10)*SS],
                            fill=(196, 202, 212, 255))
            for x in range(8, 46, 12):
                draw.polygon([(x*SS, (y+15)*SS), ((x+6)*SS, (y+15)*SS),
                              ((x+9)*SS, (y+10)*SS), ((x+3)*SS, (y+10)*SS)],
                             fill=(245, 190, 60, 255))
    elif variant in (5, 6):  # mesh construction fence H / V
        mesh = (150, 158, 170, 255)
        if variant == 5:
            draw.rectangle([0, 14*SS, 50*SS, 38*SS], fill=(96, 104, 118, 255))
            for x in range(0, 51, 6):
                draw.line([x*SS, 14*SS, x*SS, 38*SS], fill=mesh, width=SS)
            for y in range(14, 39, 6):
                draw.line([0, y*SS, 50*SS, y*SS], fill=mesh, width=SS)
            draw.rectangle([0, 12*SS, 50*SS, 15*SS], fill=orange)
            for x in (6, 41):
                draw.rectangle([x*SS, 38*SS, (x+4)*SS, 46*SS], fill=dark)
        else:
            draw.rectangle([14*SS, 0, 38*SS, 50*SS], fill=(96, 104, 118, 255))
            for y in range(0, 51, 6):
                draw.line([14*SS, y*SS, 38*SS, y*SS], fill=mesh, width=SS)
            for x in range(14, 39, 6):
                draw.line([x*SS, 0, x*SS, 50*SS], fill=mesh, width=SS)
            draw.rectangle([12*SS, 0, 15*SS, 50*SS], fill=orange)
    elif variant == 7:  # excavator
        draw.rounded_rectangle([6*SS, 34*SS, 34*SS, 44*SS], radius=4*SS,
                               fill=dark)
        for x in range(9, 32, 6):
            draw.ellipse([x*SS, 36*SS, (x+4)*SS, 42*SS],
                         fill=(110, 116, 128, 255))
        draw.rounded_rectangle([9*SS, 20*SS, 30*SS, 35*SS], radius=3*SS,
                               fill=(250, 190, 50, 255),
                               outline=(196, 144, 32, 255), width=2*SS)
        draw.rectangle([12*SS, 23*SS, 21*SS, 31*SS], fill=(52, 72, 96, 255))
        draw.line([28*SS, 24*SS, 42*SS, 10*SS], fill=(250, 190, 50, 255),
                  width=6*SS)
        draw.line([42*SS, 10*SS, 46*SS, 26*SS], fill=(250, 190, 50, 255),
                  width=5*SS)
        draw.polygon([(40*SS, 26*SS), (49*SS, 26*SS), (46*SS, 36*SS),
                      (41*SS, 33*SS)], fill=(90, 96, 108, 255))
        draw.ellipse([34*SS, 38*SS, 49*SS, 46*SS], fill=(120, 92, 64, 255))
    else:  # stacked pipes
        for cx, cy in [(15, 32), (35, 32), (25, 17)]:
            draw.ellipse([(cx-11)*SS, (cy-11)*SS, (cx+11)*SS, (cy+11)*SS],
                         fill=(150, 158, 170, 255),
                         outline=(104, 112, 126, 255), width=2*SS)
            draw.ellipse([(cx-7)*SS, (cy-7)*SS, (cx+7)*SS, (cy+7)*SS],
                         fill=(52, 58, 70, 255))
            draw.arc([(cx-11)*SS, (cy-11)*SS, (cx+11)*SS, (cy+11)*SS],
                     start=180, end=320, fill=(205, 212, 222, 255), width=2*SS)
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
    for row, fn in [(7, shopfront), (8, parking), (9, roof_detail),
                    (10, park_extra), (11, car_extra), (12, roadworks)]:
        for col in range(9):
            atlas.paste(fn(col).resize((TILE, TILE), Image.LANCZOS),
                        (col * TILE, row * TILE))
    atlas.save("sprites/city_tiles.png")
    print("wrote sprites/city_tiles.png", atlas.size)


if __name__ == "__main__":
    main()
