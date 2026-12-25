"""Retexture tile atlases into ROOTRING forest style, layout preserved.

Each opaque pixel is classified by colour family and blended with the
matching generated seamless texture (grass/earth/snow/rock/planks/
sand/water).  Dark outline pixels (collision read) stay untouched, and
the original luminance is kept so tile shapes/edges survive.
Usage: python3 tools/rootring_retexture_atlas.py <gen_tiles_dir>
"""
import colorsys
import sys
from PIL import Image

GEN = sys.argv[1]
TEX = {
    "grass": "01_grass_moss_mushrooms.png",
    "earth": "02_forest_earth_root_path.png",
    "snow": "03_snow_pine_footprints.png",
    "rock": "04_rock_moss_amber.png",
    "planks": "05_wood_planks_bark.png",
    "sand": "06_sand_shells_driftwood.png",
    "water": "07_pond_water_lilies.png",
    "roof": "08_bark_moss_roof_bonus.png",
}
textures = {k: Image.open(f"{GEN}/{v}").convert("RGB") for k, v in TEX.items()}


def family(r, g, b, winter):
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    if winter and v > 0.72 and s < 0.35:
        return "snow"
    if v > 0.9 and s < 0.12:
        return "snow" if winter else "sand"
    if 0.18 < h < 0.48 and s > 0.18:
        return "grass"
    if 0.45 < h < 0.72 and s > 0.12:
        return "water"
    if s < 0.16:
        return "rock"
    if h < 0.09 or h > 0.95:
        return "roof"
    if v > 0.72:
        return "sand"
    if s > 0.42:
        return "planks"
    return "earth"


def retexture(path, winter=False, strength=0.72):
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    src = im.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    tiled = {}
    for name, tex in textures.items():
        scale = 256
        t = tex.resize((scale, scale), Image.LANCZOS)
        canvas = Image.new("RGB", (w + scale, h + scale))
        for y in range(0, h + scale, scale):
            for x in range(0, w + scale, scale):
                canvas.paste(t, (x, y))
        tiled[name] = canvas.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a == 0:
                dst[x, y] = (r, g, b, 0)
                continue
            lum = (0.299 * r + 0.587 * g + 0.114 * b) / 255
            if lum < 0.13:  # collision outline / ink: keep
                dst[x, y] = (r, g, b, a)
                continue
            fam = family(r, g, b, winter)
            tr, tg, tb = tiled[fam][x, y]
            # Keep original shading: scale texture by original luminance.
            shade = 0.45 + 0.75 * lum
            nr = min(255, int(tr * shade))
            ng = min(255, int(tg * shade))
            nb = min(255, int(tb * shade))
            dst[x, y] = (
                int(r * (1 - strength) + nr * strength),
                int(g * (1 - strength) + ng * strength),
                int(b * (1 - strength) + nb * strength),
                a,
            )
    out.save(path)
    print("retextured", path)


if __name__ == "__main__":
    for p in ["sprites/tileset.png", "sprites/grass_tiles.png",
              "sprites/city_tiles.png", "sprites/island_tiles.png",
              "sprites/desert_tiles.png"]:
        retexture(p)
    for p in ["sprites/winter/tileset.png", "sprites/winter/grass_tiles.png",
              "sprites/winter/city_tiles.png", "sprites/winter/island_tiles.png"]:
        retexture(p, winter=True, strength=0.6)
