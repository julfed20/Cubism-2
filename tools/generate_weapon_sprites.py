#!/usr/bin/env python3
"""Redraw the shotgun and sniper-rifle sprites for Cubism 2.

Play-test feedback (2026-12-23): the shotgun and especially the
rifle read as thin pixel sticks in hand — the old art occupied only
~7 of its 16 canvas rows, with a 2-3 px barrel. The pistol and SMG
were fine and are untouched. These two are redrawn chunky on the
same 40x16 canvas (so held position, muzzle flash, ground-loot
scales and inventory icons keep working): thick barrel + magazine
tube and a big wooden pump on the shotgun; an unmistakable scope
with a cyan lens, muzzle brake, magazine on the rifle.
Both get the same 1 px black outline as the rest of the game's
sprites, which is what makes them readable at phone size.

Run: python3 tools/generate_weapon_sprites.py [--preview /tmp/guns.png]
"""

import argparse
import os

from PIL import Image, ImageDraw

OUTLINE = (16, 18, 22, 255)
METAL_DARK = (43, 48, 56, 255)
METAL = (74, 82, 96, 255)
METAL_LIGHT = (139, 150, 165, 255)
WOOD = (154, 90, 46, 255)
WOOD_LIGHT = (196, 123, 58, 255)
WOOD_DARK = (110, 61, 30, 255)
LENS = (87, 215, 232, 255)
ACCENT = (232, 84, 60, 255)


def _outlined(canvas: Image.Image) -> Image.Image:
    """Composite the silhouette over a 1 px black dilation of itself."""
    alpha = canvas.getchannel("A")
    outline = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    pixels = outline.load()
    source = alpha.load()
    width, height = canvas.size
    for y in range(height):
        for x in range(width):
            if source[x, y] == 0:
                continue
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < width and 0 <= ny < height:
                        pixels[nx, ny] = OUTLINE
    outline.alpha_composite(canvas)
    return outline


def shotgun() -> Image.Image:
    img = Image.new("RGBA", (40, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Stock with butt plate, sloping down to the left.
    d.polygon([(2, 6), (10, 5), (11, 9), (7, 13), (3, 13), (2, 10)], fill=WOOD)
    d.rectangle([2, 6, 3, 12], fill=WOOD_DARK)
    d.line([(4, 8), (9, 7)], fill=WOOD_LIGHT)
    # Receiver.
    d.rectangle([9, 4, 17, 9], fill=METAL_DARK)
    d.rectangle([10, 5, 13, 6], fill=METAL)
    d.point((15, 7), fill=METAL_LIGHT)  # pin
    d.rectangle([11, 8, 12, 8], fill=ACCENT)  # shell port hint
    # Thick barrel with a top rib and bead sight.
    d.rectangle([16, 4, 37, 6], fill=METAL)
    d.rectangle([16, 4, 37, 4], fill=METAL_LIGHT)
    d.rectangle([36, 3, 37, 3], fill=METAL_DARK)  # bead sight
    d.rectangle([37, 4, 37, 6], fill=METAL_DARK)  # muzzle face
    # Magazine tube under the barrel.
    d.rectangle([17, 8, 35, 10], fill=METAL_DARK)
    d.rectangle([34, 8, 35, 10], fill=METAL)
    # Big wooden pump — the part that says "shotgun" at a glance.
    d.rectangle([21, 7, 30, 11], fill=WOOD)
    d.rectangle([21, 7, 30, 8], fill=WOOD_LIGHT)
    for x in (23, 25, 27, 29):
        d.line([(x, 8), (x, 11)], fill=WOOD_DARK)
    # Pistol grip + trigger guard.
    d.polygon([(11, 10), (14, 10), (13, 14), (10, 14)], fill=METAL_DARK)
    d.line([(14, 10), (16, 10), (16, 12)], fill=METAL_DARK)
    return _outlined(img)


def rifle() -> Image.Image:
    img = Image.new("RGBA", (40, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Wooden stock with cheek rest.
    d.polygon([(2, 7), (11, 6), (12, 10), (8, 13), (3, 13), (2, 10)], fill=WOOD)
    d.rectangle([2, 7, 3, 12], fill=WOOD_DARK)
    d.rectangle([5, 6, 10, 7], fill=WOOD_LIGHT)
    # Receiver.
    d.rectangle([10, 5, 20, 9], fill=METAL_DARK)
    d.rectangle([11, 6, 14, 7], fill=METAL)
    d.point((18, 7), fill=METAL_LIGHT)  # bolt handle base
    # Scope: the sniper tell. Fat tube, turret, cyan front lens.
    d.rectangle([13, 2, 24, 4], fill=METAL)
    d.rectangle([13, 2, 24, 2], fill=METAL_LIGHT)
    d.rectangle([23, 2, 24, 4], fill=LENS)
    d.rectangle([12, 2, 13, 4], fill=METAL)  # eyepiece
    d.rectangle([17, 1, 19, 1], fill=METAL_DARK)  # turret
    d.rectangle([15, 5, 16, 5], fill=METAL_DARK)  # mounts
    d.rectangle([21, 5, 22, 5], fill=METAL_DARK)
    # Barrel (3 px, not a hairline) into a slotted muzzle brake.
    d.rectangle([20, 6, 37, 8], fill=METAL)
    d.rectangle([20, 6, 37, 6], fill=METAL_LIGHT)
    d.rectangle([34, 5, 38, 9], fill=METAL_DARK)
    for x in (35, 37):
        d.line([(x, 6), (x, 8)], fill=OUTLINE)
    # Wooden handguard under the barrel.
    d.rectangle([20, 9, 29, 11], fill=WOOD)
    d.rectangle([20, 9, 29, 9], fill=WOOD_LIGHT)
    for x in (22, 25, 28):
        d.line([(x, 10), (x, 11)], fill=WOOD_DARK)
    # Angled magazine + grip, kept apart so they do not merge into
    # one black blob under the receiver.
    d.polygon([(16, 10), (19, 10), (18, 14), (15, 14)], fill=METAL)
    d.line([(16, 12), (18, 12)], fill=METAL_DARK)
    d.polygon([(10, 10), (13, 10), (12, 14), (9, 14)], fill=WOOD_DARK)
    return _outlined(img)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    sprites = {"shotgun": shotgun(), "rifle": rifle()}
    for name, img in sprites.items():
        path = os.path.join("sprites", "weapons", name + ".png")
        img.save(path)
        print(path, img.size, "used", img.getbbox())
    if args.preview:
        scale = 12
        preview = Image.new("RGBA", (40 * scale, 16 * scale * 2 + 8),
                            (96, 160, 72, 255))  # grass green
        for index, img in enumerate(sprites.values()):
            big = img.resize((40 * scale, 16 * scale), Image.NEAREST)
            preview.alpha_composite(big, (0, index * (16 * scale + 8)))
        preview.save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
