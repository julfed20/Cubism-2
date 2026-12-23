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
SKIN_L = (138, 188, 96, 255)
SKIN = (94, 150, 66, 255)
SKIN_D = (62, 106, 46, 255)
SKIN_XD = (53, 89, 42, 255)
SHIRT_L = (46, 163, 160, 255)
SHIRT = (24, 102, 100, 255)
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
    """Buff boss: huge shoulders/arms/chest, small heavy head.

    Proportions are deliberately anti-chibi -- the head is narrow
    and low between trapezius muscles, the torso is a wide V of
    torn shirt over pecs and abs, arms and legs are thick.
    """
    img = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    pack_bob = pose.get("pack_bob", bob)
    blink = pose.get("blink", False)
    grit = pose.get("grit", False)
    leg_swing = pose.get("leg_swing", 0)
    foot_lift = pose.get("foot_lift", 0)
    hand_l = pose.get("hand_l", (24, 90 + bob))
    hand_r = pose.get("hand_r", (104, 82 + bob))
    bat_angle = pose.get("bat_angle", -58)
    held_stone = pose.get("held_stone")
    swoosh = pose.get("swoosh", False)
    cx = 64 + lean

    # ---- backpack: wider than the shoulders, stones on top ----
    py = pack_bob
    stone(d, 24, 34 + py, 16, 0.4)
    stone(d, 104, 32 + py, 17, 1.7)
    stone(d, 64, 24 + py, 12, 2.6)
    rrect(d, [90, 30 + py, 116, 54 + py], 3, DIRT, width=3)
    d.rectangle([90, 30 + py, 116, 40 + py], fill=GRASS)
    d.line([(90, 40 + py), (116, 40 + py)], fill=OUTLINE, width=2)
    for gx in (95, 103, 111):
        d.line([(gx, 31 + py), (gx - 2, 25 + py)], fill=GRASS, width=2)
    rrect(d, [12, 42 + py, 116, 98 + py], 14, PACK, width=3)
    rrect(d, [12, 42 + py, 116, 64 + py], 14, PACK_L, width=3)
    d.rectangle([12, 56 + py, 116, 64 + py], fill=PACK_L)
    d.line([(12, 64 + py), (116, 64 + py)], fill=PACK_D, width=3)
    rrect(d, [14, 72 + py, 32, 94 + py], 5, PACK_D, width=2)
    rrect(d, [96, 72 + py, 114, 94 + py], 5, PACK_D, width=2)
    for sx in range(20, 112, 8):
        d.line([(sx, 59 + py), (sx + 4, 59 + py)], fill=STRAP, width=2)

    # ---- thick legs, wide stance ----
    hip_y = 96 + bob
    foot_l = (44 - leg_swing * 14, 119 - max(0, leg_swing) * foot_lift)
    foot_r = (84 + leg_swing * 14, 119 - max(0, -leg_swing) * foot_lift)
    knee_l = ((48 + foot_l[0]) / 2 - 4, (hip_y + foot_l[1]) / 2)
    knee_r = ((80 + foot_r[0]) / 2 + 4, (hip_y + foot_r[1]) / 2)
    limb(d, (48, hip_y), knee_l, 19, PANTS)
    limb(d, knee_l, (foot_l[0], foot_l[1] - 4), 16, PANTS_D)
    limb(d, (80, hip_y), knee_r, 19, PANTS)
    limb(d, knee_r, (foot_r[0], foot_r[1] - 4), 16, PANTS_D)
    for foot in (foot_l, foot_r):
        d.ellipse([foot[0] - 13, foot[1] - 8, foot[0] + 14, foot[1] + 3],
                  fill=SHOE, outline=OUTLINE, width=3)
        d.rectangle([foot[0] - 13, foot[1] - 1, foot[0] + 14, foot[1] + 3],
                    fill=(70, 60, 66, 255))

    # ---- torso: wide V, torn shirt over pecs/abs ----
    ty = bob
    poly(d, [(cx - 36, 58 + ty), (cx + 36, 58 + ty), (cx + 24, 98 + ty),
             (cx - 24, 98 + ty)], SHIRT, width=3)
    d.polygon([(cx + 14, 58 + ty), (cx + 36, 58 + ty), (cx + 24, 98 + ty),
               (cx + 10, 98 + ty)], fill=SHIRT_D)
    d.polygon([(cx - 36, 58 + ty), (cx - 20, 58 + ty), (cx - 16, 98 + ty),
               (cx - 24, 98 + ty)], fill=SHIRT_L)
    # Open chest: skin wedge with pecs and abs.
    poly(d, [(cx - 15, 60 + ty), (cx + 15, 60 + ty), (cx + 9, 96 + ty),
             (cx - 9, 96 + ty)], SKIN, width=2)
    d.arc([cx - 15, 62 + ty, cx - 1, 78 + ty], start=10, end=170,
          fill=SKIN_XD, width=3)
    d.arc([cx + 1, 62 + ty, cx + 15, 78 + ty], start=10, end=170,
          fill=SKIN_XD, width=3)
    d.line([(cx, 64 + ty), (cx, 94 + ty)], fill=SKIN_XD, width=2)
    for ay in (80, 87):
        d.line([(cx - 8, ay + ty), (cx + 8, ay + ty)], fill=SKIN_XD, width=2)
    d.ellipse([cx - 12, 66 + ty, cx - 5, 71 + ty], fill=SKIN_L)
    # Torn shirt edges.
    for tx, flip in ((cx - 16, 1), (cx + 16, -1)):
        for i in range(4):
            yy = 64 + ty + i * 8
            d.polygon([(tx, yy), (tx + flip * 6, yy + 4), (tx, yy + 8)],
                      fill=SHIRT_D if flip < 0 else SHIRT_L)
    # Backpack straps + buckles over the shoulders.
    for sx in (cx - 30, cx + 21):
        d.polygon([(sx, 58 + ty), (sx + 10, 58 + ty), (sx + 8, 96 + ty),
                   (sx - 2, 96 + ty)], fill=STRAP)
        rrect(d, [sx - 1, 78 + ty, sx + 9, 87 + ty], 2, GOLD, width=2)
    # Belt with a big buckle.
    d.rectangle([cx - 25, 94 + ty, cx + 25, 101 + ty], fill=STRAP)
    d.line([(cx - 25, 94 + ty), (cx + 25, 94 + ty)], fill=OUTLINE, width=2)
    rrect(d, [cx - 8, 93 + ty, cx + 8, 102 + ty], 2, GOLD, width=2)
    d.ellipse([cx - 3, 95 + ty, cx + 3, 100 + ty], fill=GOLD_D)

    # ---- massive arms: deltoids, biceps, forearms ----
    shoulder_l = (cx - 34, 64 + ty)
    shoulder_r = (cx + 34, 64 + ty)
    elbow_l = ((shoulder_l[0] + hand_l[0]) / 2 - 8,
               (shoulder_l[1] + hand_l[1]) / 2 + 5)
    elbow_r = ((shoulder_r[0] + hand_r[0]) / 2 + 8,
               (shoulder_r[1] + hand_r[1]) / 2 + 5)
    limb(d, shoulder_l, elbow_l, 21, SKIN)
    limb(d, elbow_l, hand_l, 16, SKIN_D)
    limb(d, shoulder_r, elbow_r, 21, SKIN_D)
    limb(d, elbow_r, hand_r, 16, SKIN_D)
    # Deltoid caps + bicep shading + veins.
    for sh, col in ((shoulder_l, SKIN_L), (shoulder_r, SKIN)):
        d.ellipse([sh[0] - 13, sh[1] - 12, sh[0] + 13, sh[1] + 12],
                  fill=col, outline=OUTLINE, width=3)
        d.arc([sh[0] - 10, sh[1] - 9, sh[0] + 10, sh[1] + 9],
              start=200, end=330, fill=SKIN_XD, width=2)
    for elbow, hand_pos in ((elbow_l, hand_l), (elbow_r, hand_r)):
        mx = (elbow[0] + hand_pos[0]) / 2
        my = (elbow[1] + hand_pos[1]) / 2
        d.line([(mx - 4, my - 6), (mx + 2, my), (mx - 3, my + 6)],
               fill=SKIN_XD, width=2)
    # Torn sleeves at the shoulders.
    for sh in (shoulder_l, shoulder_r):
        d.polygon([(sh[0] - 13, sh[1] - 6), (sh[0] + 13, sh[1] - 6),
                   (sh[0] + 9, sh[1] + 6), (sh[0] + 3, sh[1] + 1),
                   (sh[0] - 3, sh[1] + 7), (sh[0] - 9, sh[1] + 1)],
                  fill=SHIRT_D)

    # ---- trapezius + thick neck ----
    poly(d, [(cx - 26, 62 + ty), (cx - 11, 48 + ty), (cx + 11, 48 + ty),
             (cx + 26, 62 + ty), (cx + 16, 64 + ty), (cx - 16, 64 + ty)],
         SKIN_D, width=2)
    d.rectangle([cx - 10, 48 + ty, cx + 10, 62 + ty], fill=SKIN_D)

    # ---- head: narrow, heavy jaw, angry ----
    hy = ty
    d.ellipse([cx - 23, 36 + hy, cx - 14, 48 + hy], fill=SKIN_D,
              outline=OUTLINE, width=3)
    d.ellipse([cx + 14, 36 + hy, cx + 23, 48 + hy], fill=SKIN_D,
              outline=OUTLINE, width=3)
    # Skull + jaw block.
    rrect(d, [cx - 19, 18 + hy, cx + 19, 50 + hy], 7, SKIN, width=3)
    poly(d, [(cx - 17, 44 + hy), (cx + 17, 44 + hy), (cx + 14, 60 + hy),
             (cx - 14, 60 + hy)], SKIN_D, width=3)
    d.polygon([(cx + 7, 18 + hy), (cx + 19, 22 + hy), (cx + 19, 48 + hy),
               (cx + 7, 50 + hy)], fill=SKIN_D)
    d.polygon([(cx - 19, 22 + hy), (cx - 11, 18 + hy), (cx - 11, 50 + hy),
               (cx - 19, 48 + hy)], fill=SKIN_L)
    # Stubble on the jaw.
    for sx in range(int(cx - 13), int(cx + 14), 4):
        d.line([(sx, 56 + hy), (sx + 2, 59 + hy)], fill=SKIN_XD, width=2)
    # Scar across the cheek.
    d.line([(cx + 9, 40 + hy), (cx + 16, 48 + hy)], fill=SKIN_XD, width=2)
    for t in (0.25, 0.55, 0.85):
        sx = cx + 9 + 7 * t
        sy = 40 + hy + 8 * t
        d.line([(sx - 2, sy + 2), (sx + 2, sy - 2)], fill=OUTLINE, width=2)
    # Heavy brow ridge, small glowing eyes underneath.
    d.polygon([(cx - 17, 30 + hy), (cx + 17, 30 + hy), (cx + 15, 37 + hy),
               (cx - 15, 37 + hy)], fill=SKIN_XD)
    for ex in (cx - 9, cx + 9):
        if blink:
            d.line([(ex - 5, 40 + hy), (ex + 5, 40 + hy)],
                   fill=OUTLINE, width=3)
        else:
            d.ellipse([ex - 5, 36 + hy, ex + 5, 44 + hy],
                      fill=(30, 20, 16, 255), outline=OUTLINE, width=2)
            d.ellipse([ex - 2, 38 + hy, ex + 2, 42 + hy], fill=RED)
            d.ellipse([ex - 1, 38 + hy, ex + 1, 40 + hy], fill=WHITE)
    d.line([(cx - 16, 31 + hy), (cx - 3, 35 + hy)], fill=OUTLINE, width=4)
    d.line([(cx + 16, 31 + hy), (cx + 3, 35 + hy)], fill=OUTLINE, width=4)
    # Broken nose + snarling mouth with big fangs.
    d.polygon([(cx - 4, 41 + hy), (cx + 3, 41 + hy), (cx + 1, 47 + hy),
               (cx - 3, 47 + hy)], fill=SKIN_XD)
    if grit:
        rrect(d, [cx - 12, 49 + hy, cx + 12, 57 + hy], 3, TEETH, width=2)
        for tx in range(int(cx - 8), int(cx + 12), 5):
            d.line([(tx, 49 + hy), (tx, 57 + hy)], fill=OUTLINE, width=1)
        d.line([(cx - 12, 53 + hy), (cx + 12, 53 + hy)], fill=OUTLINE, width=1)
    else:
        d.polygon([(cx - 12, 49 + hy), (cx + 12, 49 + hy),
                   (cx + 9, 57 + hy), (cx - 9, 57 + hy)],
                  fill=(74, 30, 28, 255))
        d.line([(cx - 12, 49 + hy), (cx + 12, 49 + hy)],
               fill=OUTLINE, width=3)
        for tx, th in ((cx - 10, 7), (cx - 3, 5), (cx + 4, 8)):
            d.polygon([(tx, 50 + hy), (tx + 5, 50 + hy),
                       (tx + 2, 50 + hy + th)], fill=TEETH)
        for tx in (cx - 6, cx + 7):
            d.polygon([(tx, 57 + hy), (tx + 4, 57 + hy),
                       (tx + 2, 52 + hy)], fill=TEETH)
    # ---- crown: heavy, spiky, one big red gem ----
    cy = hy
    crown_pts = [(cx - 19, 22 + cy), (cx - 21, 6 + cy), (cx - 12, 15 + cy),
                 (cx - 6, 3 + cy), (cx + 1, 14 + cy), (cx + 8, 4 + cy),
                 (cx + 14, 15 + cy), (cx + 20, 7 + cy), (cx + 19, 22 + cy)]
    poly(d, crown_pts, GOLD, width=3)
    d.rectangle([cx - 19, 17 + cy, cx + 19, 22 + cy], fill=GOLD_D)
    d.line([(cx - 19, 17 + cy), (cx + 19, 17 + cy)], fill=OUTLINE, width=2)
    d.polygon([(cx, 12 + cy), (cx + 5, 17 + cy), (cx, 22 + cy),
               (cx - 5, 17 + cy)], fill=RED)
    for gx, gem in ((cx - 12, TEAL_GEM), (cx + 12, PURPLE)):
        d.polygon([(gx, 14 + cy), (gx + 3, 18 + cy), (gx, 22 + cy),
                   (gx - 3, 18 + cy)], fill=gem)
    for gx in (cx - 17, cx - 7, cx + 7, cx + 17):
        d.ellipse([gx - 2, 18 + cy, gx + 2, 22 + cy], fill=GOLD_L)

    # ---- swoosh, bat, big hands, held stone ----
    if swoosh:
        overlay = Image.new("RGBA", (F, F), (0, 0, 0, 0))
        od = ImageDraw.Draw(overlay)
        for i, alpha in enumerate((50, 90, 140)):
            r = 38 + i * 8
            od.arc([hand_r[0] - r, hand_r[1] - r, hand_r[0] + r,
                    hand_r[1] + r], start=-115, end=38,
                   fill=(255, 255, 255, alpha), width=6)
        img.alpha_composite(overlay)
        d = ImageDraw.Draw(img, "RGBA")
    bat(d, hand_r, bat_angle, length=58)
    hand(d, hand_r, 10)
    if held_stone:
        stone(d, held_stone[0], held_stone[1], held_stone[2], 0.7)
    hand(d, hand_l, 10)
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
            "hand_l": (24, 90 + bob), "hand_r": (104, 82 + bob),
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
            "hand_l": (24 + phase * 7, 88 + bob),
            "hand_r": (104 - phase * 4, 82 + bob),
        }))
    bat_frames = [
        draw_boss({"bob": 2, "lean": 2, "bat_angle": -38,
                   "hand_r": (104, 64), "hand_l": (22, 92), "grit": True}),
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -96,
                   "hand_r": (100, 40), "hand_l": (20, 90), "grit": True}),
        draw_boss({"bob": 0, "lean": 4, "bat_angle": -128,
                   "hand_r": (96, 32), "hand_l": (18, 88), "grit": True}),
        draw_boss({"bob": 3, "lean": -4, "bat_angle": 34,
                   "hand_r": (104, 76), "hand_l": (26, 94),
                   "grit": True, "swoosh": True}),
        draw_boss({"bob": 4, "lean": -2, "bat_angle": 68,
                   "hand_r": (102, 90), "hand_l": (24, 96)}),
    ]
    throw_frames = [
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -30,
                   "hand_r": (103, 88), "hand_l": (24, 50)}),
        draw_boss({"bob": 1, "lean": 3, "bat_angle": -30,
                   "hand_r": (103, 88), "hand_l": (22, 42),
                   "held_stone": (21, 34, 15)}),
        draw_boss({"bob": 0, "lean": 2, "bat_angle": -36,
                   "hand_r": (103, 86), "hand_l": (24, 28),
                   "held_stone": (23, 19, 16), "grit": True}),
        draw_boss({"bob": 2, "lean": -4, "bat_angle": -24,
                   "hand_r": (104, 88), "hand_l": (16, 54),
                   "grit": True}),
        draw_boss({"bob": 3, "lean": -1, "bat_angle": -40,
                   "hand_r": (102, 88), "hand_l": (24, 92)}),
    ]
    # Death: squash toward the ground, crown tips off, cubes pop out.
    death = []
    base = draw_boss({"bob": 2, "bat_angle": 55, "hand_r": (102, 90),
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
