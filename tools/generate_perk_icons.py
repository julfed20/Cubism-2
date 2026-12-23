#!/usr/bin/env python3
"""Perk card icons for Cubism 2 (backlog #1 remainder, 2026-12-24).

The perk choice cards were colour + tag + text only, so under the
online 20 s deadline a player had to read three descriptions to tell
the cards apart. Each perk (and filler reward) now has a big chunky
icon at the top of its card: one silhouette, readable at a glance on
a phone, in the same family as the weapon sprites -- thick shapes,
deep ink outline, warm cartoon palette (scripts/cartoon_palette.gd),
a soft top highlight and a little grain so it reads as painted art,
not a flat vector sticker.

Drawn at 4x (512) and downscaled to 128x128 transparent PNGs in
sprites/ui/perks/<perk_id>.png. Regenerate after changing a perk:
    python3 tools/generate_perk_icons.py [--preview /tmp/perks.png]
"""

import argparse
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

S = 4                      # supersample factor
SIZE = 128 * S
OUT = os.path.join(os.path.dirname(__file__), "..", "sprites", "ui", "perks")

INK = (42, 50, 71, 255)        # cartoon_palette INK
PAPER = (255, 248, 236, 255)
GOLD = (242, 192, 99, 255)
GOLD_DARK = (169, 111, 40, 255)
CORAL = (222, 91, 77, 255)
CORAL_DARK = (168, 58, 48, 255)
TEAL = (99, 179, 166, 255)
TEAL_DARK = (44, 101, 92, 255)
BLUE = (111, 168, 216, 255)
BLUE_DARK = (47, 86, 126, 255)
DUSTY_PURPLE = (150, 128, 196, 255)
PURPLE_DARK = (94, 76, 140, 255)
LEAF = (116, 195, 101, 255)
LEAF_DARK = (53, 122, 69, 255)
TAR = (122, 81, 56, 255)
TAR_DARK = (74, 48, 32, 255)
TAR_LIGHT = (176, 137, 104, 255)
SLATE = (140, 153, 164, 255)
SLATE_DARK = (75, 85, 95, 255)
ZOMBIE = (140, 168, 96, 255)
ZOMBIE_DARK = (94, 122, 114, 255)
ORANGE = (224, 123, 69, 255)


def _canvas():
    return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))


def _finish(img: Image.Image) -> Image.Image:
    """Ink outline around the silhouette + grain, then downscale."""
    alpha = img.getchannel("A")
    grown = alpha.filter(ImageFilter.MaxFilter(7 * S // 2 * 2 + 1))
    outline = Image.new("RGBA", img.size, INK)
    outline.putalpha(grown)
    outline.alpha_composite(img)
    # Grain inside the silhouette only, so flat fills read as paint.
    rng = random.Random(20261224)
    noise = Image.new("L", img.size, 0)
    noise.putdata([rng.randint(0, 26) for _ in range(img.size[0] * img.size[1])])
    shade = Image.new("RGBA", img.size, (30, 24, 18, 255))
    shade.putalpha(Image.composite(noise, Image.new("L", img.size, 0),
                                     outline.getchannel("A")))
    outline.alpha_composite(shade)
    return outline.resize((128, 128), Image.LANCZOS)


def _ring(d, cx, cy, r, width, color):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=color, width=width)


def _starburst(d, cx, cy, r_out, r_in, points, color, rot=0.0):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / points
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d.polygon(pts, fill=color)


def _coin(d, cx, cy, r):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GOLD)
    d.ellipse([cx - r * 0.72, cy - r * 0.72, cx + r * 0.72, cy + r * 0.72],
              outline=GOLD_DARK, width=5 * S)
    d.ellipse([cx - r * 0.45, cy - r * 0.62, cx - r * 0.05, cy - r * 0.25],
              fill=(255, 226, 150, 255))


def _zombie_head(d, cx, cy, w):
    """Cube head like the in-game zombie: flat top, square jaw."""
    h = w
    d.rounded_rectangle([cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2],
                        radius=10 * S, fill=ZOMBIE)
    d.rectangle([cx + w * 0.18, cy - h / 2, cx + w / 2, cy + h / 2],
                fill=ZOMBIE_DARK)  # side plane
    eye = w * 0.11
    for ex in (-0.22, 0.10):
        d.ellipse([cx + w * ex - eye, cy - h * 0.12 - eye,
                   cx + w * ex + eye, cy - h * 0.12 + eye], fill=PAPER)
        d.ellipse([cx + w * ex - eye * 0.45, cy - h * 0.12 - eye * 0.45,
                   cx + w * ex + eye * 0.45, cy - h * 0.12 + eye * 0.45],
                  fill=INK)
    d.rectangle([cx - w * 0.26, cy + h * 0.22, cx + w * 0.10,
                 cy + h * 0.34], fill=(70, 60, 50, 255))  # mouth


def tar_trail():
    img, d = _canvas(), None
    d = ImageDraw.Draw(img)
    # Dash streaks splashing into a glossy dark resin puddle.
    for i, y in enumerate((30, 48, 66)):
        d.rounded_rectangle([6 * S, y * S, (52 - i * 6) * S, (y + 9) * S],
                            radius=4 * S, fill=BLUE)
    for cx, cy, r in ((38, 88, 10), (52, 102, 8), (30, 104, 6)):
        d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
                  fill=TAR_DARK)
    d.ellipse([36 * S, 56 * S, 124 * S, 118 * S], fill=(52, 36, 26, 255))
    d.ellipse([44 * S, 60 * S, 116 * S, 108 * S], fill=TAR_DARK)
    d.arc([50 * S, 62 * S, 104 * S, 96 * S], start=150, end=300,
          fill=(232, 190, 130, 255), width=6 * S)
    for cx, cy, r in ((64, 78, 7), (94, 92, 6), (80, 70, 5)):
        d.ellipse([(cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S],
                  fill=TAR_DARK)
        d.ellipse([(cx - r // 2) * S, (cy - r) * S, cx * S, (cy - r // 3) * S],
                  fill=PAPER)
    return img


def kill_recharge():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Circular second-wind arrow around a lightning bolt.
    d.arc([18 * S, 18 * S, 110 * S, 110 * S], start=40, end=330,
          fill=TEAL, width=13 * S)
    d.polygon([(96 * S, 8 * S), (116 * S, 34 * S), (84 * S, 38 * S)],
              fill=TEAL)
    d.polygon([(70 * S, 30 * S), (48 * S, 70 * S), (62 * S, 70 * S),
               (54 * S, 100 * S), (84 * S, 58 * S), (68 * S, 58 * S)],
              fill=GOLD)
    return img


def _portal(d, cx, cy, r, main, dark):
    _ring(d, cx, cy, r, 15 * S, dark)
    _ring(d, cx, cy, r - 6 * S, 9 * S, main)
    _ring(d, cx, cy, r - 17 * S, 6 * S, PAPER)
    d.ellipse([cx - r + 24 * S, cy - r + 24 * S,
               cx + r - 24 * S, cy + r - 24 * S], fill=dark)


def portal_blast():
    img = _canvas()
    d = ImageDraw.Draw(img)
    _portal(d, 64 * S, 64 * S, 46 * S, DUSTY_PURPLE, PURPLE_DARK)
    _starburst(d, 64 * S, 64 * S, 34 * S, 15 * S, 8, GOLD, rot=0.2)
    _starburst(d, 64 * S, 64 * S, 19 * S, 9 * S, 8, CORAL, rot=0.55)
    return img


def portal_dash():
    img = _canvas()
    d = ImageDraw.Draw(img)
    _portal(d, 52 * S, 64 * S, 42 * S, BLUE, BLUE_DARK)
    # Speed arrow bursting out to the right.
    d.polygon([(58 * S, 50 * S), (92 * S, 50 * S), (92 * S, 36 * S),
               (120 * S, 64 * S), (92 * S, 92 * S), (92 * S, 78 * S),
               (58 * S, 78 * S)], fill=GOLD)
    return img


def ricochet():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Bounce path: in, off the point, into the zombie head.
    for a, b in (((16, 34), (30, 52)), ((38, 62), (48, 78)),
                 ((60, 72), (72, 58)), ((78, 52), (86, 46))):
        d.line([(a[0] * S, a[1] * S), (b[0] * S, b[1] * S)],
               fill=PAPER, width=8 * S)
    _starburst(d, 52 * S, 84 * S, 17 * S, 8 * S, 6, ORANGE)
    _zombie_head(d, 94 * S, 40 * S, 46 * S)
    # Chunky gold bullet flying down the first leg of the path.
    d.polygon([(32 * S, 36 * S), (22 * S, 16 * S), (8 * S, 8 * S),
               (4 * S, 20 * S), (14 * S, 32 * S)], fill=GOLD)
    d.polygon([(8 * S, 8 * S), (22 * S, 16 * S), (16 * S, 24 * S),
               (4 * S, 20 * S)], fill=GOLD_DARK)
    return img


def magnet_greed():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Horseshoe magnet pulling coins in.
    d.arc([28 * S, 16 * S, 100 * S, 96 * S], start=180, end=0,
          fill=CORAL, width=26 * S)
    d.rectangle([28 * S, 52 * S, 54 * S, 92 * S], fill=CORAL)
    d.rectangle([74 * S, 52 * S, 100 * S, 92 * S], fill=CORAL)
    d.rectangle([28 * S, 76 * S, 54 * S, 96 * S], fill=SLATE)
    d.rectangle([74 * S, 76 * S, 100 * S, 96 * S], fill=SLATE)
    d.arc([36 * S, 22 * S, 92 * S, 84 * S], start=190, end=260,
          fill=(240, 140, 120, 255), width=7 * S)
    _coin(d, 64 * S, 104 * S, 17 * S)
    _coin(d, 30 * S, 112 * S, 11 * S)
    _coin(d, 100 * S, 112 * S, 11 * S)
    return img


def echo_amp():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Echo beacon: post + spreading rings, zombie caught in them.
    for r, col in ((48, TEAL), (36, TEAL_DARK), (25, TEAL)):
        d.arc([(64 - r) * S, (58 - r) * S, (64 + r) * S, (58 + r) * S],
              start=200, end=340, fill=col, width=8 * S)
    d.ellipse([54 * S, 48 * S, 74 * S, 68 * S], fill=GOLD)
    d.polygon([(58 * S, 66 * S), (70 * S, 66 * S), (76 * S, 112 * S),
               (52 * S, 112 * S)], fill=SLATE_DARK)
    d.rectangle([44 * S, 108 * S, 84 * S, 118 * S], fill=SLATE)
    _zombie_head(d, 98 * S, 92 * S, 40 * S)
    return img


def armor_nova():
    img = _canvas()
    d = ImageDraw.Draw(img)
    _starburst(d, 64 * S, 64 * S, 58 * S, 40 * S, 8, GOLD, rot=0.39)
    # Shield in front of the nova.
    d.polygon([(64 * S, 22 * S), (96 * S, 34 * S), (96 * S, 66 * S),
               (64 * S, 106 * S), (32 * S, 66 * S), (32 * S, 34 * S)],
              fill=SLATE)
    d.polygon([(64 * S, 30 * S), (88 * S, 40 * S), (88 * S, 64 * S),
               (64 * S, 96 * S), (40 * S, 64 * S), (40 * S, 40 * S)],
              fill=BLUE)
    d.polygon([(64 * S, 30 * S), (88 * S, 40 * S), (88 * S, 64 * S),
               (64 * S, 96 * S)], fill=BLUE_DARK)
    _starburst(d, 64 * S, 60 * S, 15 * S, 7 * S, 4, PAPER)
    return img


def field_bargain():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Price tag with a coin: cheaper field shop.
    d.polygon([(30 * S, 14 * S), (78 * S, 14 * S), (114 * S, 50 * S),
               (66 * S, 98 * S), (30 * S, 62 * S)], fill=LEAF)
    d.polygon([(30 * S, 14 * S), (78 * S, 14 * S), (114 * S, 50 * S),
               (98 * S, 66 * S), (46 * S, 30 * S), (30 * S, 46 * S)],
              fill=LEAF_DARK)
    d.ellipse([40 * S, 24 * S, 58 * S, 42 * S], fill=PAPER)
    _coin(d, 76 * S, 88 * S, 26 * S)
    return img


def filler_heal():
    img = _canvas()
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([18 * S, 38 * S, 110 * S, 106 * S],
                        radius=12 * S, fill=PAPER)
    d.rounded_rectangle([18 * S, 38 * S, 110 * S, 60 * S],
                        radius=12 * S, fill=CORAL)
    d.arc([44 * S, 14 * S, 84 * S, 52 * S], start=180, end=0,
          fill=SLATE_DARK, width=10 * S)
    d.rectangle([56 * S, 62 * S, 72 * S, 98 * S], fill=CORAL)
    d.rectangle([46 * S, 72 * S, 82 * S, 88 * S], fill=CORAL)
    return img


def filler_coins():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Coin stack + one big coin leaning on it.
    for i in range(3):
        y = 96 - i * 16
        d.ellipse([16 * S, (y - 12) * S, 72 * S, (y + 12) * S],
                  fill=GOLD if i % 2 == 0 else GOLD_DARK,
                  outline=GOLD_DARK, width=4 * S)
    _coin(d, 88 * S, 56 * S, 34 * S)
    _coin(d, 34 * S, 34 * S, 15 * S)
    return img


def filler_supply():
    img = _canvas()
    d = ImageDraw.Draw(img)
    # Supply crate with a tar bomb on top.
    d.rectangle([22 * S, 58 * S, 106 * S, 112 * S], fill=TAR)
    d.rectangle([22 * S, 58 * S, 106 * S, 74 * S], fill=TAR_LIGHT)
    d.line([(22 * S, 58 * S), (106 * S, 112 * S)], fill=TAR_DARK, width=8 * S)
    d.line([(106 * S, 58 * S), (22 * S, 112 * S)], fill=TAR_DARK, width=8 * S)
    d.ellipse([44 * S, 18 * S, 84 * S, 58 * S], fill=SLATE_DARK)
    d.ellipse([52 * S, 24 * S, 68 * S, 38 * S], fill=SLATE)
    d.arc([58 * S, 4 * S, 86 * S, 30 * S], start=270, end=60,
          fill=GOLD_DARK, width=6 * S)
    _starburst(d, 90 * S, 14 * S, 13 * S, 6 * S, 6, GOLD)
    return img


ICONS = {
    "tar_trail": tar_trail,
    "kill_recharge": kill_recharge,
    "portal_blast": portal_blast,
    "portal_dash": portal_dash,
    "ricochet": ricochet,
    "magnet_greed": magnet_greed,
    "echo_amp": echo_amp,
    "armor_nova": armor_nova,
    "field_bargain": field_bargain,
    "filler_heal": filler_heal,
    "filler_coins": filler_coins,
    "filler_supply": filler_supply,
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", default="")
    args = parser.parse_args()
    os.makedirs(OUT, exist_ok=True)
    made = {}
    for perk_id, draw in ICONS.items():
        icon = _finish(draw())
        icon.save(os.path.join(OUT, perk_id + ".png"))
        made[perk_id] = icon
        print("wrote", perk_id)
    if args.preview:
        # Preview on the real card accent colours, 4 per row.
        accents = {
            "tar_trail": (115, 82, 51), "kill_recharge": (89, 191, 217),
            "portal_blast": (166, 115, 242), "portal_dash": (115, 140, 255),
            "ricochet": (242, 166, 64), "magnet_greed": (242, 204, 77),
            "echo_amp": (77, 217, 204), "armor_nova": (191, 199, 217),
            "field_bargain": (140, 217, 115), "filler_heal": (230, 115, 128),
            "filler_coins": (242, 204, 77), "filler_supply": (140, 217, 115),
        }
        sheet = Image.new("RGB", (4 * 160, 3 * 160), (36, 52, 77))
        for i, (perk_id, icon) in enumerate(made.items()):
            x, y = (i % 4) * 160, (i // 4) * 160
            card = Image.new("RGB", (144, 144), accents[perk_id])
            card.paste(icon, (8, 8), icon)
            sheet.paste(card, (x + 8, y + 8))
        sheet = sheet.resize((sheet.width * 2, sheet.height * 2),
                             Image.NEAREST)
        sheet.save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
