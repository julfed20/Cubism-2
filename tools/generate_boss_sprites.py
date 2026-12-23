#!/usr/bin/env python3
"""Generate the zombie boss sprite sheets (128x128 frames).

The boss is one integrated character -- crown, backpack stuffed
with stones, bat, torn shirt, stitches -- drawn frame by frame so
idle / walk / bat swing / stone throw / death all share the same
body. Replaces the old vector gear glued over the normal zombie.

Sheets (sprites/zombie/):
  boss_idle.png   4 frames
  boss_walk.png   6 frames
  boss_bat.png    5 frames (windup x3, swing, recover)
  boss_throw.png  5 frames (reach, grab, raise, throw, recover)
  boss_death.png  5 frames
"""
import math
import os

from PIL import Image, ImageDraw

F = 128  # frame size
OUT = os.path.join(os.path.dirname(__file__), "..", "sprites", "zombie")

OUTLINE = (29, 43, 31, 255)
SKIN_L = (154, 205, 112, 255)
SKIN = (112, 168, 80, 255)
SKIN_D = (76, 122, 56, 255)
SKIN_XD = (53, 89, 42, 255)
SHIRT_L = (46, 163, 160, 255)
SHIRT = (31, 122, 120, 255)
SHIRT_D = (20, 82, 79, 255)
PANTS = (44, 53, 80, 255)
PANTS_D = (29, 36, 56, 255)
SHOE = (38, 32, 40, 255)
PACK_L = (176, 122, 58, 255)
PACK = (138, 90, 43, 255)
PACK_D = (95, 60, 26, 255)
STRAP = (74, 47, 22, 255)
GOLD_L = (255, 217, 94, 255)
GOLD = (242, 184, 59, 255)
GOLD_D = (196, 127, 29, 255)
BAT_L = (232, 184, 120, 255)
BAT = (201, 141, 78, 255)
BAT_D = (150, 98, 44, 255)
STONE_L = (195, 202, 212, 255)
STONE = (139, 147, 161, 255)
STONE_D = (91, 98, 112, 255)
GRASS = (92, 184, 74, 255)
DIRT = (120, 82, 48, 255)
RED = (214, 48, 49, 255)
TEAL_GEM = (38, 214, 200, 255)
PURPLE = (150, 90, 220, 255)
WHITE = (245, 248, 240, 255)
TEETH = (238, 230, 196, 255)


def limb(d, a, b, width, color, outline=OUTLINE):
    d.line([a, b], fill=outline, width=width + 5)
    d.ellipse([a[0] - (width + 5) / 2, a[1] - (width + 5) / 2,
               a[0] + (width + 5) / 2, a[1] + (width + 5) / 2], fill=outline)
    d.ellipse([b[0] - (width + 5) / 2, b[1] - (width + 5) / 2,
               b[0] + (width + 5) / 2, b[1] + (width + 5) / 2], fill=outline)
    d.line([a, b], fill=color, width=width)
    d.ellipse([a[0] - width / 2, a[1] - width / 2,
               a[0] + width / 2, a[1] + width / 2], fill=color)
    d.ellipse([b[0] - width / 2, b[1] - width / 2,
               b[0] + width / 2, b[1] + width / 2], fill=color)


def rrect(d, box, radius, fill, outline=OUTLINE, width=3):
    d.rounded_rectangle(box, radius=radius, fill=fill,
                        outline=outline, width=width)


def poly(d, points, fill, outline=OUTLINE, width=3):
    d.polygon(points, fill=fill)
    d.line(points + [points[0]], fill=outline, width=width, joint="curve")


def stone(d, cx, cy, r, spin=0.0):
    pts = []
    for i in range(8):
        a = spin + math.tau * i / 8
        rr = r * (0.86 + 0.14 * math.sin(i * 2.3))
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.92))
    poly(d, pts, STONE, width=3)
    d.polygon([(cx - r * 0.55, cy - r * 0.35), (cx - r * 0.05, cy - r * 0.7),
               (cx + r * 0.3, cy - r * 0.2), (cx - r * 0.1, cy + r * 0.15),
               (cx - r * 0.6, cy + r * 0.1)], fill=STONE_L)
    d.polygon([(cx + r * 0.15, cy + r * 0.25), (cx + r * 0.65, cy + r * 0.05),
               (cx + r * 0.5, cy + r * 0.6), (cx, cy + r * 0.7)],
              fill=STONE_D)


def bat(d, hand, angle_deg, length=52):
    a = math.radians(angle_deg)
    dirv = (math.cos(a), math.sin(a))
    side = (-dirv[1], dirv[0])
    tip = (hand[0] + dirv[0] * length, hand[1] + dirv[1] * length)
    grip = (hand[0] - dirv[0] * 8, hand[1] - dirv[1] * 8)
    pts = [(grip[0] + side[0] * 3.5, grip[1] + side[1] * 3.5),
           (tip[0] + side[0] * 8, tip[1] + side[1] * 8),
           (tip[0] - side[0] * 8, tip[1] - side[1] * 8),
           (grip[0] - side[0] * 3.5, grip[1] - side[1] * 3.5)]
    poly(d, pts, BAT, width=3)
    # Barrel shading + wood grain.
    mid = (hand[0] + dirv[0] * length * 0.55,
           hand[1] + dirv[1] * length * 0.55)
    d.polygon([(mid[0] + side[0] * 6.5, mid[1] + side[1] * 6.5),
               (tip[0] + side[0] * 8, tip[1] + side[1] * 8),
               (tip[0] - side[0] * 8, tip[1] - side[1] * 8),
               (mid[0] - side[0] * 6.5, mid[1] - side[1] * 6.5)],
              fill=BAT_D)
    hl = [(grip[0] + side[0] * 2, grip[1] + side[1] * 2),
          (tip[0] + side[0] * 5, tip[1] + side[1] * 5)]
    d.line(hl, fill=BAT_L, width=3)
    for t in (0.35, 0.6, 0.82):
        p = (hand[0] + dirv[0] * length * t, hand[1] + dirv[1] * length * t)
        w = 3.5 + t * 4.5
        d.line([(p[0] + side[0] * w, p[1] + side[1] * w),
                (p[0] - side[0] * w, p[1] - side[1] * w)],
               fill=BAT_D, width=2)
    # Grip wrap.
    for t in (-0.05, 0.06, 0.17):
        p = (hand[0] + dirv[0] * length * t, hand[1] + dirv[1] * length * t)
        d.line([(p[0] + side[0] * 4, p[1] + side[1] * 4),
                (p[0] - side[0] * 4, p[1] - side[1] * 4)],
               fill=STRAP, width=3)
    d.ellipse([tip[0] - 7, tip[1] - 7, tip[0] + 7, tip[1] + 7],
              fill=BAT_D, outline=OUTLINE, width=3)
    d.ellipse([tip[0] - 4, tip[1] - 5, tip[0] + 1, tip[1]], fill=BAT_L)


def hand(d, pos, r=8):
    d.ellipse([pos[0] - r, pos[1] - r, pos[0] + r, pos[1] + r],
              fill=SKIN, outline=OUTLINE, width=3)
    for dx in (-4, 0, 4):
        d.line([(pos[0] + dx, pos[1] + r - 4), (pos[0] + dx, pos[1] + r - 1)],
               fill=SKIN_XD, width=2)


def draw_boss(pose):
    img = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)          # x shift of the upper body
    pack_bob = pose.get("pack_bob", bob)
    blink = pose.get("blink", False)
    grit = pose.get("grit", False)
    leg_swing = pose.get("leg_swing", 0)  # -1..1
    foot_lift = pose.get("foot_lift", 0)
    hand_l = pose.get("hand_l", (34, 86 + bob))
    hand_r = pose.get("hand_r", (94, 78 + bob))
    bat_angle = pose.get("bat_angle", -62)
    held_stone = pose.get("held_stone")  # (x, y, r) or None
    swoosh = pose.get("swoosh", False)

    cx = 64 + lean
    # ---- backpack (behind everything) ----
    py = pack_bob
    stone(d, 31, 36 + py, 15, 0.4)
    stone(d, 97, 34 + py, 16, 1.7)
    stone(d, 64, 27 + py, 11, 2.6)
    # Grass block poking out.
    rrect(d, [86, 32 + py, 110, 54 + py], 3, DIRT, width=3)
    d.rectangle([86, 32 + py, 110, 41 + py], fill=GRASS)
    d.line([(86, 41 + py), (110, 41 + py)], fill=OUTLINE, width=2)
    for gx in (90, 97, 104):
        d.line([(gx, 33 + py), (gx - 2, 27 + py)], fill=GRASS, width=2)
    rrect(d, [19, 42 + py, 109, 96 + py], 12, PACK, width=3)
    rrect(d, [19, 42 + py, 109, 62 + py], 12, PACK_L, width=3)
    d.rectangle([19, 54 + py, 109, 62 + py], fill=PACK_L)
    d.line([(19, 62 + py), (109, 62 + py)], fill=PACK_D, width=3)
    # Side pockets + stitching.
    rrect(d, [21, 70 + py, 39, 92 + py], 5, PACK_D, width=2)
    rrect(d, [89, 70 + py, 107, 92 + py], 5, PACK_D, width=2)
    for sx in range(27, 104, 8):
        d.line([(sx, 57 + py), (sx + 4, 57 + py)], fill=STRAP, width=2)
    d.ellipse([58, 48 + py, 70, 60 + py], fill=GOLD, outline=OUTLINE, width=2)
    d.ellipse([62, 52 + py, 66, 56 + py], fill=GOLD_D)

    # ---- legs ----
    hip_y = 94 + bob
    foot_l = (50 - leg_swing * 13, 118 - max(0, leg_swing) * foot_lift)
    foot_r = (78 + leg_swing * 13, 118 - max(0, -leg_swing) * foot_lift)
    knee_l = ((52 + foot_l[0]) / 2 - 3, (hip_y + foot_l[1]) / 2)
    knee_r = ((76 + foot_r[0]) / 2 + 3, (hip_y + foot_r[1]) / 2)
    limb(d, (52, hip_y), knee_l, 15, PANTS)
    limb(d, knee_l, (foot_l[0], foot_l[1] - 4), 13, PANTS_D)
    limb(d, (76, hip_y), knee_r, 15, PANTS)
    limb(d, knee_r, (foot_r[0], foot_r[1] - 4), 13, PANTS_D)
    for foot in (foot_l, foot_r):
        d.ellipse([foot[0] - 11, foot[1] - 7, foot[0] + 12, foot[1] + 3],
                  fill=SHOE, outline=OUTLINE, width=3)
        d.rectangle([foot[0] - 11, foot[1] - 1, foot[0] + 12, foot[1] + 3],
                    fill=(70, 60, 66, 255))

    # ---- torso ----
    ty = bob
    poly(d, [(cx - 27, 62 + ty), (cx + 27, 62 + ty), (cx + 24, 96 + ty),
             (cx - 24, 96 + ty)], SHIRT, width=3)
    d.polygon([(cx + 8, 62 + ty), (cx + 27, 62 + ty), (cx + 24, 96 + ty),
               (cx + 6, 96 + ty)], fill=SHIRT_D)
    d.polygon([(cx - 27, 62 + ty), (cx - 12, 62 + ty), (cx - 14, 96 + ty),
               (cx - 24, 96 + ty)], fill=SHIRT_L)
    # Belly + torn hole with skin + patch.
    d.ellipse([cx - 15, 76 + ty, cx + 15, 98 + ty], fill=SHIRT)
    poly(d, [(cx - 16, 74 + ty), (cx - 4, 71 + ty), (cx - 6, 82 + ty),
             (cx - 15, 84 + ty)], SKIN_D, width=2)
    rrect(d, [cx + 8, 80 + ty, cx + 20, 90 + ty], 2, (196, 120, 60, 255),
          width=2)
    for sx in range(int(cx + 9), int(cx + 20), 4):
        d.line([(sx, 81 + ty), (sx + 2, 81 + ty)], fill=STRAP, width=1)
    # Backpack straps over the chest + buckles.
    for sx in (cx - 20, cx + 14):
        d.polygon([(sx, 62 + ty), (sx + 9, 62 + ty), (sx + 7, 94 + ty),
                   (sx - 2, 94 + ty)], fill=STRAP)
        rrect(d, [sx - 1, 76 + ty, sx + 8, 84 + ty], 2, GOLD, width=2)
    # Belt.
    d.rectangle([cx - 24, 92 + ty, cx + 24, 99 + ty], fill=STRAP)
    d.line([(cx - 24, 92 + ty), (cx + 24, 92 + ty)], fill=OUTLINE, width=2)
    rrect(d, [cx - 6, 92 + ty, cx + 6, 100 + ty], 2, GOLD, width=2)

    # ---- arms (behind bat, in front of torso sides) ----
    shoulder_l = (cx - 25, 68 + ty)
    shoulder_r = (cx + 25, 68 + ty)
    elbow_l = ((shoulder_l[0] + hand_l[0]) / 2 - 6,
               (shoulder_l[1] + hand_l[1]) / 2 + 4)
    elbow_r = ((shoulder_r[0] + hand_r[0]) / 2 + 6,
               (shoulder_r[1] + hand_r[1]) / 2 + 4)
    limb(d, shoulder_l, elbow_l, 15, SHIRT)
    limb(d, elbow_l, hand_l, 12, SKIN)
    limb(d, shoulder_r, elbow_r, 15, SHIRT_D)
    limb(d, elbow_r, hand_r, 12, SKIN_D)

    # ---- head ----
    hy = ty
    # Ears.
    d.ellipse([cx - 27, 40 + hy, cx - 17, 52 + hy], fill=SKIN_D,
              outline=OUTLINE, width=3)
    d.ellipse([cx + 17, 40 + hy, cx + 27, 52 + hy], fill=SKIN_D,
              outline=OUTLINE, width=3)
    rrect(d, [cx - 23, 22 + hy, cx + 23, 64 + hy], 9, SKIN, width=3)
    d.polygon([(cx + 9, 22 + hy), (cx + 23, 26 + hy), (cx + 23, 60 + hy),
               (cx + 9, 64 + hy)], fill=SKIN_D)
    d.polygon([(cx - 23, 26 + hy), (cx - 13, 22 + hy), (cx - 13, 64 + hy),
               (cx - 23, 60 + hy)], fill=SKIN_L)
    # Jaw shading.
    d.rectangle([cx - 18, 56 + hy, cx + 18, 63 + hy], fill=SKIN_D)
    # Scar stitches on the cheek.
    d.line([(cx + 12, 48 + hy), (cx + 19, 55 + hy)], fill=SKIN_XD, width=2)
    for t in (0.2, 0.5, 0.8):
        sx = cx + 12 + 7 * t
        sy = 48 + hy + 7 * t
        d.line([(sx - 2, sy + 2), (sx + 2, sy - 2)], fill=OUTLINE, width=2)
    # Eyes: angry brows, glowing pupils (blink = closed lids).
    for ex, brow_dy in ((cx - 11, 0), (cx + 11, 0)):
        if blink:
            d.line([(ex - 6, 43 + hy), (ex + 6, 43 + hy)],
                   fill=OUTLINE, width=3)
        else:
            d.ellipse([ex - 6, 37 + hy, ex + 6, 48 + hy], fill=WHITE,
                      outline=OUTLINE, width=2)
            d.ellipse([ex - 3, 40 + hy, ex + 3, 47 + hy], fill=(40, 26, 20, 255))
            d.ellipse([ex - 1, 41 + hy, ex + 1, 43 + hy], fill=RED)
    d.line([(cx - 18, 34 + hy), (cx - 4, 38 + hy)], fill=OUTLINE, width=4)
    d.line([(cx + 18, 34 + hy), (cx + 4, 38 + hy)], fill=OUTLINE, width=4)
    # Nose + mouth with teeth.
    d.polygon([(cx - 3, 46 + hy), (cx + 3, 46 + hy), (cx, 51 + hy)],
              fill=SKIN_XD)
    if grit:
        rrect(d, [cx - 11, 53 + hy, cx + 11, 60 + hy], 3, TEETH, width=2)
        for tx in range(int(cx - 7), int(cx + 11), 5):
            d.line([(tx, 53 + hy), (tx, 60 + hy)], fill=OUTLINE, width=1)
        d.line([(cx - 11, 56 + hy), (cx + 11, 56 + hy)], fill=OUTLINE, width=1)
    else:
        d.arc([cx - 11, 49 + hy, cx + 11, 62 + hy], start=15, end=165,
              fill=OUTLINE, width=3)
        for tx, th in ((cx - 8, 5), (cx - 2, 7), (cx + 5, 5)):
            d.polygon([(tx, 56 + hy), (tx + 4, 56 + hy),
                       (tx + 2, 56 + hy + th)], fill=TEETH)
    # ---- crown ----
    cy = hy
    crown_pts = [(cx - 20, 26 + cy), (cx - 20, 12 + cy), (cx - 11, 20 + cy),
                 (cx - 4, 8 + cy), (cx + 3, 19 + cy), (cx + 11, 10 + cy),
                 (cx + 17, 20 + cy), (cx + 20, 13 + cy), (cx + 20, 26 + cy)]
    poly(d, crown_pts, GOLD, width=3)
    d.rectangle([cx - 20, 21 + cy, cx + 20, 26 + cy], fill=GOLD_D)
    d.line([(cx - 20, 21 + cy), (cx + 20, 21 + cy)], fill=OUTLINE, width=2)
    for gx, gem in ((cx - 12, TEAL_GEM), (cx, RED), (cx + 12, PURPLE)):
        d.polygon([(gx, 16 + cy), (gx + 4, 21 + cy), (gx, 25 + cy),
                   (gx - 4, 21 + cy)], fill=gem)
    for gx in (cx - 18, cx - 6, cx + 6, cx + 18):
        d.ellipse([gx - 2, 22 + cy, gx + 2, 26 + cy], fill=GOLD_L)

    # ---- swoosh, bat, hands, held stone ----
    if swoosh:
        overlay = Image.new("RGBA", (F, F), (0, 0, 0, 0))
        od = ImageDraw.Draw(overlay)
        for i, alpha in enumerate((50, 90, 140)):
            r = 36 + i * 8
            od.arc([hand_r[0] - r, hand_r[1] - r, hand_r[0] + r,
                    hand_r[1] + r], start=-115, end=38,
                   fill=(255, 255, 255, alpha), width=6)
        img.alpha_composite(overlay)
        d = ImageDraw.Draw(img, "RGBA")
    bat(d, hand_r, bat_angle)
    hand(d, hand_r, 8)
    if held_stone:
        stone(d, held_stone[0], held_stone[1], held_stone[2], 0.7)
    hand(d, hand_l, 8)
    return img


def sheet(frames, name):
    img = Image.new("RGBA", (F * len(frames), F), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        img.paste(frame, (i * F, 0), frame)
    path = os.path.join(OUT, name)
    img.save(path)
    print("saved", path, img.size)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    idle = []
    for i in range(4):
        bob = [0, 1, 2, 1][i]
        idle.append(draw_boss({
            "bob": bob, "pack_bob": bob,
            "bat_angle": -62 + [0, -3, -5, -3][i],
            "hand_l": (34, 86 + bob), "hand_r": (94, 78 + bob),
            "blink": i == 3,
        }))
    walk = []
    for i in range(6):
        phase = math.sin(math.tau * i / 6)
        bob = -abs(math.cos(math.tau * i / 6)) * 2
        walk.append(draw_boss({
            "bob": bob, "pack_bob": bob + phase * 1.5,
            "lean": phase * 2,
            "leg_swing": phase, "foot_lift": 7,
            "bat_angle": -58 + phase * 9,
            "hand_l": (34 + phase * 7, 84 + bob),
            "hand_r": (94 - phase * 4, 78 + bob),
        }))
    bat_frames = [
        draw_boss({"bob": 2, "lean": 2, "bat_angle": -38,
                   "hand_r": (96, 62), "hand_l": (32, 88), "grit": True}),
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -96,
                   "hand_r": (94, 42), "hand_l": (30, 86), "grit": True}),
        draw_boss({"bob": 0, "lean": 4, "bat_angle": -128,
                   "hand_r": (90, 34), "hand_l": (28, 84), "grit": True}),
        draw_boss({"bob": 3, "lean": -4, "bat_angle": 34,
                   "hand_r": (98, 74), "hand_l": (36, 90),
                   "grit": True, "swoosh": True}),
        draw_boss({"bob": 4, "lean": -2, "bat_angle": 68,
                   "hand_r": (94, 86), "hand_l": (34, 92)}),
    ]
    throw_frames = [
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -30,
                   "hand_r": (95, 84), "hand_l": (32, 48)}),
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -30,
                   "hand_r": (95, 84), "hand_l": (30, 40),
                   "held_stone": (29, 32, 15)}),
        draw_boss({"bob": 0, "lean": 2, "bat_angle": -36,
                   "hand_r": (95, 82), "hand_l": (32, 26),
                   "held_stone": (31, 17, 16), "grit": True}),
        draw_boss({"bob": 2, "lean": -4, "bat_angle": -24,
                   "hand_r": (96, 84), "hand_l": (24, 52),
                   "grit": True}),
        draw_boss({"bob": 3, "lean": -1, "bat_angle": -40,
                   "hand_r": (94, 84), "hand_l": (32, 88)}),
    ]
    # Death: squash toward the ground, crown tips off, cubes pop out.
    death = []
    base = draw_boss({"bob": 2, "bat_angle": 55, "hand_r": (94, 86),
                      "blink": True})
    for i, squash in enumerate((0.92, 0.74, 0.55, 0.38, 0.3)):
        frame = Image.new("RGBA", (F, F), (0, 0, 0, 0))
        h = int(F * squash)
        squashed = base.resize((int(F * (2 - squash) * 0.72), h),
                               Image.NEAREST)
        frame.paste(squashed, ((F - squashed.width) // 2, F - h - 4),
                    squashed)
        d = ImageDraw.Draw(frame, "RGBA")
        for j in range(i * 2):
            px = 24 + (j * 23) % 80
            py = 96 - (j * 17) % 40
            d.rectangle([px, py, px + 7, py + 7],
                        fill=[SKIN, GOLD, PACK_L, SHIRT][j % 4],
                        outline=OUTLINE, width=2)
        death.append(frame)

    sheets = [sheet(idle, "boss_idle.png"), sheet(walk, "boss_walk.png"),
              sheet(bat_frames, "boss_bat.png"),
              sheet(throw_frames, "boss_throw.png"),
              sheet(death, "boss_death.png")]

    # Preview montage on grass, 3x nearest.
    rows = [(idle, "idle"), (walk, "walk"), (bat_frames, "bat"),
            (throw_frames, "throw"), (death, "death")]
    scale = 3
    width = max(len(r[0]) for r in rows) * F * scale
    preview = Image.new("RGBA", (width, len(rows) * F * scale),
                        (86, 168, 72, 255))
    for row, (frames, _name) in enumerate(rows):
        for i, frame in enumerate(frames):
            big = frame.resize((F * scale, F * scale), Image.NEAREST)
            preview.paste(big, (i * F * scale, row * F * scale), big)
    preview_path = "/tmp/boss_preview.png"
    preview.save(preview_path)
    print("saved", preview_path, preview.size)


if __name__ == "__main__":
    main()
