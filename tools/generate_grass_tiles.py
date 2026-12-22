#!/usr/bin/env python3
"""Generate sprites/grass_tiles.png — animated grass atlas for Cubism 2.

Layout: 4 animation frames (columns) x 8 variants (rows), 50x50 px tiles,
no separation. Map cells use atlas coords (0, variant); the TileSet animates
each tile across its row so the blades sway. Deterministic (seeded) so the
asset is reproducible:  python3 tools/generate_grass_tiles.py
"""
import math
import random
from PIL import Image, ImageDraw

TILE = 50
FRAMES = 4
VARIANTS = 8
SS = 4  # supersampling for smooth blades

BASES = [
    (39, 174, 96), (41, 178, 100), (37, 170, 93), (40, 176, 98),
    (36, 167, 91), (42, 180, 102), (38, 172, 95), (40, 175, 97),
]
DARK = [(24, 120, 66), (27, 132, 72), (21, 112, 60)]
MID = [(34, 153, 84), (39, 165, 92), (31, 145, 80)]
LIGHT = [(72, 201, 128), (82, 208, 136), (64, 192, 120)]
PATCH_DARK = (24, 130, 70, 46)
PATCH_LIGHT = (110, 226, 158, 38)
FLOWER_VARIANT = 7
SWAY = [-2.0, 0.0, 2.0, 0.0]  # blade-tip x offset per frame (ping-pong)


def blade(draw, x, y, height, lean, width, color):
    """One tapered grass blade rooted at (x, y)."""
    tip_x = x + lean
    draw.polygon(
        [(x - width / 2, y), (x + width / 2, y), (tip_x, y - height)],
        fill=color,
    )


def tuft(draw, rng, cx, cy, sway):
    blades = rng.randint(3, 5)
    for i in range(blades):
        bx = cx + (i - (blades - 1) / 2) * 3.2 + rng.uniform(-1, 1)
        h = rng.uniform(7, 12)
        lean = rng.uniform(-3.5, 3.5) + sway * (h / 12.0)
        color = rng.choice(DARK + DARK + MID + MID + MID + LIGHT)
        blade(draw, bx * SS, cy * SS, h * SS, lean * SS, rng.uniform(2.2, 3.4) * SS, color)


def make_variant(variant, frame):
    rng = random.Random(1000 + variant)  # same tufts in every frame
    img = Image.new("RGBA", (TILE * SS, TILE * SS), BASES[variant] + (255,))
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay, "RGBA")
    # Soft ground patches, kept off the edges so tiles blend seamlessly.
    for _ in range(3):
        px, py = rng.uniform(10, 40), rng.uniform(10, 40)
        rx, ry = rng.uniform(9, 17), rng.uniform(6, 11)
        color = PATCH_DARK if rng.random() < 0.55 else PATCH_LIGHT
        draw.ellipse([(px - rx) * SS, (py - ry) * SS, (px + rx) * SS, (py + ry) * SS], fill=color)
    img.alpha_composite(overlay)
    draw = ImageDraw.Draw(img, "RGBA")
    # Tufts on a jittered grid, inset from edges.
    sway = SWAY[frame]
    for _ in range(11):
        tuft(draw, rng, rng.uniform(6, 44), rng.uniform(11, 48), sway)
    for _ in range(3):  # a few stray single blades
        blade(draw, rng.uniform(5, 45) * SS, rng.uniform(10, 48) * SS,
              rng.uniform(6, 10) * SS, rng.uniform(-3, 3) * SS + sway * SS,
              2.4 * SS, rng.choice(DARK + MID))
    # Clover dots.
    for _ in range(5):
        cx, cy = rng.uniform(4, 46), rng.uniform(4, 46)
        r = rng.uniform(1.1, 1.9)
        draw.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS],
                     fill=rng.choice(MID) + (255,))
    if variant == FLOWER_VARIANT:
        for _ in range(3):
            cx, cy = rng.uniform(8, 42), rng.uniform(8, 42)
            petal = rng.choice([(255, 255, 255), (255, 230, 120)])
            for ang in range(0, 360, 72):
                px = cx + 2.2 * math.cos(math.radians(ang))
                py = cy + 2.2 * math.sin(math.radians(ang))
                draw.ellipse([(px - 1.6) * SS, (py - 1.6) * SS, (px + 1.6) * SS, (py + 1.6) * SS],
                             fill=petal + (255,))
            draw.ellipse([(cx - 1.4) * SS, (cy - 1.4) * SS, (cx + 1.4) * SS, (cy + 1.4) * SS],
                         fill=(255, 170, 40, 255))
    return img.resize((TILE, TILE), Image.LANCZOS)


def main():
    atlas = Image.new("RGBA", (TILE * FRAMES, TILE * VARIANTS))
    for variant in range(VARIANTS):
        for frame in range(FRAMES):
            atlas.paste(make_variant(variant, frame), (frame * TILE, variant * TILE))
    atlas.save("sprites/grass_tiles.png")
    print("wrote sprites/grass_tiles.png", atlas.size)


if __name__ == "__main__":
    main()
