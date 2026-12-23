#!/usr/bin/env python3
"""Generate armor overlay sheets + inventory icons for Cubism 2.

Each armor piece gets a transparent overlay sheet with the exact layout
of sprites/hero_sheet.png (96x96 frames, 8 cols x 3 rows: idle 4 /
walk 8 / dash 2), drawn from the same pose table as
tools/generate_hero_sheet.py, so the helmet/chestplate tracks the hero's
head and torso bob, sway and tilt frame by frame instead of sliding
over the skin. The player stacks the equipped overlays on the body
sprite and copies its frame/flip/rotation every frame.

Pieces (ItemDB ids):
  miner_helmet      head  - yellow miner's hard hat with a big lamp
  combat_helmet     head  - olive combat helmet with ear covers
  bulletproof_vest  chest - dark plate carrier with pouches
  steel_chestplate  chest - polished steel cuirass, gold trim, pauldrons

Outputs:
  sprites/armor/<id>_sheet.png   overlay atlas (768x288)
  sprites/items/<id>.png         64x64 inventory / loot icon

Run: python3 tools/generate_armor_sprites.py [--preview /tmp/armor.png]
"""
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_hero_sheet as hero
from PIL import Image, ImageDraw

FW, FH, COLS, ROWS = hero.FW, hero.FH, hero.COLS, hero.ROWS
S, OUTLINE = hero.S, hero.OUTLINE
ellipse, rrect = hero.ellipse, hero.rrect

YELLOW = (233, 180, 76, 255)
YELLOW_DARK = (196, 138, 52, 255)
YELLOW_LIGHT = (255, 226, 110, 255)
OLIVE = (96, 118, 62, 255)
OLIVE_DARK = (66, 84, 42, 255)
OLIVE_LIGHT = (132, 154, 88, 255)
NAVY = (66, 84, 118, 255)
NAVY_DARK = (42, 56, 84, 255)
NAVY_LIGHT = (100, 124, 160, 255)
STEEL = (186, 200, 216, 255)
STEEL_DARK = (128, 144, 164, 255)
STEEL_LIGHT = (226, 236, 246, 255)
GOLD = (255, 190, 46, 255)
LAMP = (255, 244, 190, 255)


def head_center(pose):
    """Same head placement math as generate_hero_sheet.draw_hero."""
    hip_y = pose.get("hip_y", 0.0)
    sway = pose.get("sway", 0.0)
    breath = pose.get("breath", 0.0)
    head_dx = pose.get("head_dx", sway * 0.35)
    head_dy = pose.get("head_dy", hip_y * 0.55 - breath * 1.2)
    return 48 + head_dx, 31.5 + head_dy


def torso_box(pose):
    """Same torso placement math as generate_hero_sheet.draw_hero."""
    hip_y = pose.get("hip_y", 0.0)
    sway = pose.get("sway", 0.0)
    breath = pose.get("breath", 0.0)
    tx = 48 + pose.get("torso_dx", sway * 0.6)
    top_y = 41 + hip_y * 0.7 - breath * 0.8
    bot_y = 66 + hip_y
    half_top = 19.5 + breath * 0.8
    half_bot = 21.5
    return tx, top_y, bot_y, half_top, half_bot, pose.get("tilt", 0.0)


def draw_miner_helmet(d, pose):
    hx, hy = head_center(pose)
    # Dome fully covers the hero's teal helmet (a touch larger).
    dome = [S(hx - 23), S(hy - 31), S(hx + 23), S(hy + 7)]
    d.pieslice(dome, start=180, end=360, fill=YELLOW, outline=OUTLINE,
               width=int(S(2.8)))
    d.arc([S(hx - 18), S(hy - 28), S(hx + 4), S(hy + 2)],
          start=195, end=295, fill=YELLOW_LIGHT, width=int(S(3.4)))
    # Centre ridge.
    d.line([S(hx), S(hy - 30.5), S(hx), S(hy - 13)],
           fill=YELLOW_DARK, width=int(S(5.0)))
    # Wide brim, darker underside band.
    rrect(d, hx - 25.5, hy - 13.5, hx + 25.5, hy - 6.0, 3.4,
          YELLOW_DARK, OUTLINE, 2.4)
    rrect(d, hx - 25.5, hy - 13.5, hx + 25.5, hy - 10.0, 3.0, YELLOW)
    # Big lamp with a hot centre.
    ellipse(d, hx, hy - 22.5, 15, 15, OUTLINE)
    ellipse(d, hx, hy - 22.5, 12, 12, LAMP)
    ellipse(d, hx - 1.8, hy - 24.4, 5, 5, (255, 255, 245, 255))


def draw_combat_helmet(d, pose):
    hx, hy = head_center(pose)
    # Ear covers first: they hang below the dome over the ears.
    for side in (-1, 1):
        rrect(d, hx + side * 15.5 - 5.5, hy - 10, hx + side * 15.5 + 5.5,
              hy + 7.5, 4.5, OLIVE_DARK, OUTLINE, 2.4)
        ellipse(d, hx + side * 15.5, hy + 1.5, 4.5, 4.5, OLIVE_LIGHT,
                OUTLINE, 1.6)
    dome = [S(hx - 23.5), S(hy - 31.5), S(hx + 23.5), S(hy + 7)]
    d.pieslice(dome, start=180, end=360, fill=OLIVE, outline=OUTLINE,
               width=int(S(2.8)))
    d.arc([S(hx - 18), S(hy - 28.5), S(hx + 3), S(hy + 1)],
          start=195, end=292, fill=OLIVE_LIGHT, width=int(S(3.4)))
    # Camo blobs.
    ellipse(d, hx - 11, hy - 20, 11, 7, OLIVE_DARK)
    ellipse(d, hx + 12, hy - 24, 9, 6, OLIVE_LIGHT)
    ellipse(d, hx + 7, hy - 15.5, 10, 6, OLIVE_DARK)
    # Goggle strap across the forehead + short brim.
    rrect(d, hx - 22, hy - 14.5, hx + 22, hy - 10.5, 2.0,
          OLIVE_DARK, OUTLINE, 1.8)
    rrect(d, hx - 24, hy - 10.5, hx + 24, hy - 5.5, 2.6,
          OLIVE_DARK, OUTLINE, 2.4)
    # Rivets along the brim.
    for off in (-16, -8, 8, 16):
        ellipse(d, hx + off, hy - 8, 3.2, 3.2, STEEL_LIGHT, OUTLINE, 1.2)


def _torso_poly(tx, top_y, bot_y, half_top, half_bot, tilt, grow=1.6):
    return [(tx - half_top - grow, top_y + tilt),
            (tx + half_top + grow, top_y - tilt),
            (tx + half_bot + grow, bot_y),
            (tx - half_bot - grow, bot_y)]


def draw_bulletproof_vest(d, pose):
    tx, top_y, bot_y, half_top, half_bot, tilt = torso_box(pose)
    poly = _torso_poly(tx, top_y, bot_y, half_top, half_bot, tilt)
    d.polygon([(S(x), S(y)) for x, y in poly], fill=NAVY)
    d.line([(S(x), S(y)) for x, y in poly + [poly[0]]],
           fill=OUTLINE, width=int(S(2.8)), joint="curve")
    # Shoulder straps over the jacket collar.
    for side in (-1, 1):
        sx = tx + side * 11
        rrect(d, sx - 5.5, top_y - 3.5 - tilt * side, sx + 5.5,
              top_y + 6 - tilt * side, 2.4, NAVY_DARK, OUTLINE, 2.0)
    # Two chest plates with a centre seam and stitch lines.
    mid_y = (top_y + bot_y) / 2 + 1
    for side in (-1, 1):
        x0 = tx + (1.5 if side > 0 else -half_top + 2.5)
        x1 = tx + (half_top - 2.5 if side > 0 else -1.5)
        rrect(d, x0, top_y + 4.5, x1, mid_y + 3, 3.0,
              NAVY_LIGHT, OUTLINE, 2.0)
        d.line([S(x0 + 3), S(top_y + 8), S(x1 - 3), S(top_y + 8)],
               fill=NAVY_DARK, width=int(S(1.6)))
    # Small glowing badge where the chest core was.
    ellipse(d, tx, top_y + 11, 8.5, 8.5, hero.YELLOW, OUTLINE, 2.0)
    ellipse(d, tx - 1.2, top_y + 9.8, 3.2, 3.2, (255, 246, 190, 255))
    # Three pouches along the belt line.
    for off in (-13.5, 0, 13.5):
        rrect(d, tx + off - 6, bot_y - 10.5, tx + off + 6, bot_y - 1.5,
              2.2, NAVY_DARK, OUTLINE, 2.0)
        d.line([S(tx + off - 6), S(bot_y - 7), S(tx + off + 6),
                S(bot_y - 7)], fill=NAVY_LIGHT, width=int(S(1.8)))


def draw_steel_chestplate(d, pose):
    tx, top_y, bot_y, half_top, half_bot, tilt = torso_box(pose)
    # Pauldrons on the shoulders first, plate overlaps their inner edge.
    for side in (-1, 1):
        px = tx + side * (half_top + 1.5)
        py = top_y + 3.5 - tilt * side
        ellipse(d, px, py, 17, 14, STEEL_DARK, OUTLINE, 2.4)
        ellipse(d, px, py - 1.5, 13.5, 10, STEEL, OUTLINE, 1.8)
        ellipse(d, px - side * 2, py - 3.5, 6, 3.6, STEEL_LIGHT)
    poly = [(tx - half_top - 0.5, top_y + tilt), (tx + half_top + 0.5, top_y - tilt),
            (tx + half_bot + 1.8, bot_y), (tx - half_bot - 1.8, bot_y)]
    d.polygon([(S(x), S(y)) for x, y in poly], fill=STEEL)
    d.line([(S(x), S(y)) for x, y in poly + [poly[0]]],
           fill=OUTLINE, width=int(S(2.8)), joint="curve")
    # Polished highlight down the left plate.
    shine = [(tx - half_top + 3, top_y + 4), (tx - 6, top_y + 4),
             (tx - 8, bot_y - 5), (tx - half_bot + 4, bot_y - 5)]
    d.polygon([(S(x), S(y)) for x, y in shine], fill=STEEL_LIGHT)
    # Horizontal bands + gold trim at the waist.
    for frac in (0.42, 0.68):
        y = top_y + (bot_y - top_y) * frac
        half = half_top + (half_bot - half_top) * frac
        d.line([S(tx - half), S(y), S(tx + half), S(y)],
               fill=STEEL_DARK, width=int(S(2.2)))
    rrect(d, tx - half_bot - 1, bot_y - 5.5, tx + half_bot + 1, bot_y + 0.5,
          2.0, GOLD, OUTLINE, 2.0)
    # Centre ridge and the hero's core set into the plate.
    d.line([S(tx), S(top_y + 3), S(tx), S(bot_y - 6)],
           fill=STEEL_DARK, width=int(S(2.4)))
    core_y = top_y + 12.5
    ellipse(d, tx, core_y, 13, 13, GOLD, OUTLINE, 2.2)
    ellipse(d, tx, core_y, 9, 9, hero.YELLOW, OUTLINE, 1.8)
    ellipse(d, tx - 1.5, core_y - 1.5, 3.6, 3.6, (255, 250, 210, 255))
    # Rivets.
    for off, frac in ((-half_top + 4, 0.18), (half_top - 4, 0.18),
                      (-half_bot + 4, 0.82), (half_bot - 4, 0.82)):
        y = top_y + (bot_y - top_y) * frac
        ellipse(d, tx + off, y, 3.4, 3.4, STEEL_DARK, OUTLINE, 1.2)


PIECES = {
    "miner_helmet": draw_miner_helmet,
    "combat_helmet": draw_combat_helmet,
    "bulletproof_vest": draw_bulletproof_vest,
    "steel_chestplate": draw_steel_chestplate,
}

NEUTRAL_POSE = dict(breath=0.4, far="R", legL=(-11, 0, -1.5, 1.0),
                    legR=(11, 0, 1.5, 1.0), armL=0.05, armR=0.05)


def draw_piece(item_id, pose):
    img = Image.new("RGBA", (FW * hero.SS, FH * hero.SS), (0, 0, 0, 0))
    PIECES[item_id](ImageDraw.Draw(img), pose)
    return img.resize((FW, FH), Image.LANCZOS)


def build_sheet(item_id):
    sheet = Image.new("RGBA", (FW * COLS, FH * ROWS), (0, 0, 0, 0))
    walk = hero.WALK_HALF + [hero.mirror(p) for p in hero.WALK_HALF]
    for col, pose in enumerate(hero.IDLE):
        sheet.alpha_composite(draw_piece(item_id, pose), (col * FW, 0))
    for col, pose in enumerate(walk):
        sheet.alpha_composite(draw_piece(item_id, pose), (col * FW, FH))
    for col, pose in enumerate(hero.DASH):
        sheet.alpha_composite(draw_piece(item_id, pose), (col * FW, FH * 2))
    return sheet


def build_icon(item_id):
    """64x64 icon: the piece cropped tight and centred, big in the slot."""
    frame = draw_piece(item_id, NEUTRAL_POSE)
    bbox = frame.getbbox()
    piece = frame.crop(bbox)
    if item_id in ("bulletproof_vest", "steel_chestplate"):
        # Chest pieces are wide and short on the body; stretch the
        # icon taller so it fills the inventory slot instead of
        # reading as a thin dark strip.
        size = (58, 46)
    else:
        scale = min(58 / piece.width, 58 / piece.height)
        size = (max(1, round(piece.width * scale)),
                max(1, round(piece.height * scale)))
    piece = piece.resize(size, Image.LANCZOS)
    icon = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    icon.alpha_composite(piece, ((64 - size[0]) // 2, (64 - size[1]) // 2))
    return icon


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", default="")
    args = ap.parse_args()
    os.makedirs("sprites/armor", exist_ok=True)
    for item_id in PIECES:
        sheet_path = "sprites/armor/%s_sheet.png" % item_id
        build_sheet(item_id).save(sheet_path, optimize=True)
        print("wrote", sheet_path)
        icon_path = "sprites/items/%s.png" % item_id
        build_icon(item_id).save(icon_path, optimize=True)
        print("wrote", icon_path)
    if args.preview:
        # Hero idle frame wearing each head+chest combo, x4 on grass.
        hero_sheet = Image.open("sprites/hero_sheet.png")
        combos = [("miner_helmet", "bulletproof_vest"),
                  ("combat_helmet", "steel_chestplate"),
                  ("miner_helmet", "steel_chestplate"),
                  ("combat_helmet", "bulletproof_vest")]
        scale = 4
        bg = Image.new("RGBA", (FW * len(combos) * scale, FH * scale),
                       (74, 128, 62, 255))
        for i, (head, chest) in enumerate(combos):
            frame = hero_sheet.crop((0, 0, FW, FH)).copy()
            for item_id in (chest, head):
                sheet = Image.open("sprites/armor/%s_sheet.png" % item_id)
                frame.alpha_composite(sheet.crop((0, 0, FW, FH)))
            bg.alpha_composite(
                frame.resize((FW * scale, FH * scale), Image.NEAREST),
                (i * FW * scale, 0))
        bg.save(args.preview)
        print("preview", args.preview, bg.size)


if __name__ == "__main__":
    main()
