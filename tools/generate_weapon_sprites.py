#!/usr/bin/env python3
"""Redraw all four weapon sprites for Cubism 2 in one chunky style.

Play-test feedback (2026-12-23): the shotgun and especially the
rifle read as thin pixel sticks in hand — the old art occupied only
~7 of its 16 canvas rows, with a 2-3 px barrel. They were redrawn
chunky first; the owner then asked for the pistol and SMG in the
same style so the whole set matches. Every gun keeps its original
canvas (pistol 32x16, SMG 50x25, shotgun/rifle 40x16), so held
position, muzzle flash, ground-loot scales and inventory icons
keep working. Shared family look: thick shapes filling the canvas,
1 px black outline, slate metal + warm wood, one small coral/teal
accent per gun (shell port, scope lens, selector dot, red dot).
Colours match the cartoon palette pass that recoloured the shipped
PNGs, so regenerating reproduces them.

Run: python3 tools/generate_weapon_sprites.py [--preview /tmp/guns.png]
"""

import argparse
import os

from PIL import Image, ImageDraw

OUTLINE = (16, 19, 22, 255)
METAL_DARK = (44, 50, 55, 255)
METAL = (75, 85, 95, 255)
METAL_LIGHT = (140, 153, 164, 255)
WOOD = (149, 88, 51, 255)
WOOD_LIGHT = (189, 119, 65, 255)
WOOD_DARK = (106, 60, 34, 255)
LENS = (100, 219, 217, 255)
ACCENT = (214, 100, 78, 255)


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


def pistol() -> Image.Image:
    img = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Chunky slide with top highlight, rear serrations, sights.
    d.rectangle([4, 3, 28, 7], fill=METAL)
    d.rectangle([4, 3, 28, 3], fill=METAL_LIGHT)
    d.rectangle([28, 3, 28, 7], fill=METAL_DARK)  # muzzle face
    d.point((28, 5), fill=OUTLINE)  # barrel hole
    for x in (6, 8):
        d.line([(x, 4), (x, 7)], fill=METAL_DARK)
    d.rectangle([4, 2, 6, 2], fill=METAL_DARK)  # rear sight
    d.rectangle([25, 2, 26, 2], fill=METAL_DARK)  # front sight
    d.rectangle([3, 5, 3, 7], fill=METAL_DARK)  # hammer
    d.rectangle([14, 5, 19, 6], fill=METAL_DARK)  # ejection port
    d.point((11, 6), fill=ACCENT)  # safety dot
    # Frame + accessory rail under the front.
    d.rectangle([5, 8, 25, 9], fill=METAL)
    for x in (19, 22):
        d.line([(x, 10), (x, 10)], fill=METAL_DARK)
    d.rectangle([18, 10, 24, 10], fill=METAL_DARK)
    # Trigger guard (hollow) and trigger.
    d.line([(14, 10), (19, 10), (19, 12), (15, 12)], fill=METAL_DARK, width=2)
    d.line([(16, 10), (16, 11)], fill=OUTLINE)
    # Wooden grip, angled, with grooves and a magazine baseplate.
    d.polygon([(5, 9), (12, 9), (11, 14), (5, 14)], fill=WOOD)
    d.line([(6, 10), (11, 10)], fill=WOOD_LIGHT)
    for y in (11, 13):
        d.line([(6, y), (11, y)], fill=WOOD_DARK)
    d.rectangle([5, 14, 11, 14], fill=METAL_DARK)
    return _outlined(img)


def smg() -> Image.Image:
    img = Image.new("RGBA", (50, 25), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Skeleton stock with butt plate.
    d.rectangle([2, 7, 4, 14], fill=METAL_DARK)
    d.rectangle([4, 8, 11, 10], fill=METAL_DARK)
    d.rectangle([4, 12, 11, 13], fill=METAL_DARK)
    # Receiver with top rail and a red-dot sight.
    d.rectangle([10, 6, 34, 13], fill=METAL_DARK)
    d.rectangle([11, 7, 20, 9], fill=METAL)
    d.rectangle([26, 8, 31, 10], fill=METAL)  # ejection port
    d.point((16, 11), fill=ACCENT)  # selector dot
    d.rectangle([13, 4, 33, 5], fill=METAL)
    for x in range(15, 33, 3):
        d.line([(x, 4), (x, 5)], fill=METAL_DARK)
    d.rectangle([22, 2, 27, 3], fill=METAL_DARK)  # red-dot body
    d.rectangle([26, 2, 27, 3], fill=ACCENT)  # lens
    d.rectangle([23, 4, 25, 4], fill=METAL_DARK)  # mount
    # Wooden handguard with grooves, thick suppressor.
    d.rectangle([34, 7, 43, 12], fill=WOOD)
    d.rectangle([34, 7, 43, 8], fill=WOOD_LIGHT)
    for x in (36, 39, 42):
        d.line([(x, 9), (x, 12)], fill=WOOD_DARK)
    d.rectangle([43, 8, 47, 11], fill=METAL_DARK)
    d.rectangle([43, 8, 47, 8], fill=METAL)
    d.point((47, 9), fill=OUTLINE)
    d.point((47, 10), fill=OUTLINE)
    # Long curved magazine — the SMG tell — plus grips.
    d.polygon([(24, 13), (29, 13), (30, 21), (26, 22), (24, 20)],
              fill=METAL)
    d.line([(25, 16), (29, 16)], fill=METAL_DARK)
    d.line([(26, 19), (30, 19)], fill=METAL_DARK)
    d.rectangle([26, 21, 30, 22], fill=METAL_DARK)  # baseplate
    d.polygon([(12, 13), (16, 13), (15, 19), (11, 19)], fill=WOOD_DARK)
    d.line([(12, 15), (15, 15)], fill=WOOD)
    d.rectangle([36, 13, 39, 17], fill=METAL_DARK)  # foregrip
    d.line([(20, 13), (23, 13), (23, 15)], fill=METAL_DARK, width=2)
    return _outlined(img)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    sprites = {"pistol": pistol(), "smg": smg(),
               "shotgun": shotgun(), "rifle": rifle()}
    for name, img in sprites.items():
        path = os.path.join("sprites", "weapons", name + ".png")
        img.save(path)
        print(path, img.size, "used", img.getbbox())
    if args.preview:
        scale = 10
        width = max(img.width for img in sprites.values()) * scale
        height = sum(img.height * scale + 8 for img in sprites.values())
        preview = Image.new("RGBA", (width, height),
                            (121, 182, 87, 255))  # cartoon grass
        y = 0
        for img in sprites.values():
            big = img.resize((img.width * scale, img.height * scale),
                             Image.NEAREST)
            preview.alpha_composite(big, (0, y))
            y += img.height * scale + 8
        preview.save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
