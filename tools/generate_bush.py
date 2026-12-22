#!/usr/bin/env python3
"""Generate sprites/bush.png — stealth bush canopy (one sprite instead
of 9 _draw circles per bush, so dozens of bushes batch into ~1 draw
call). Same palette/silhouette as the old procedural bush.
Deterministic: python3 tools/generate_bush.py
"""
import random
from PIL import Image, ImageDraw

SS = 4
W, H = 220, 160
img = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
draw = ImageDraw.Draw(img, "RGBA")
# Soft ground shadow (squashed ellipse under the canopy).
draw.ellipse([22 * SS, 96 * SS, 198 * SS, 152 * SS], fill=(10, 40, 20, 82))
# Canopy blobs, back to front (centres/radii from the old _draw, +110/+80).
blobs = [(-58, 10, 39, "245c35"), (-20, -8, 51, "347c42"), (27, -15, 50, "2d713c"),
         (67, 10, 35, "205a34"), (-42, -28, 31, "4e964b"), (3, -42, 38, "56a34e"),
         (43, -34, 30, "438c45"), (-63, 23, 20, "173f2b"), (55, 28, 21, "173f2b")]
for x, y, r, colour in blobs:
    rgb = tuple(int(colour[i:i + 2], 16) for i in (0, 2, 4))
    cx, cy = x + 110, y + 80
    draw.ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS],
                 fill=rgb + (255,))
rng = random.Random(777)
for _ in range(90):  # leaf speckle highlights
    x, y = rng.uniform(30, 190), rng.uniform(25, 120)
    r = rng.uniform(2, 4.5)
    draw.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS],
                 fill=rng.choice([(110, 190, 100, 160), (70, 160, 80, 160),
                                  (24, 80, 44, 160)]))
img.resize((W, H), Image.LANCZOS).save("sprites/bush.png")
print("wrote sprites/bush.png", (W, H))
