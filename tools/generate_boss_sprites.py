#!/usr/bin/env python3
"""Generate the zombie boss sheets: the normal zombie, pumped.

Owner direction (2026-12-23, after three rejected looks): same
style as the normal zombie -- square cube face, same teal shirt,
same navy pants -- but big and pumped, with muscles visible
through the clothes. No crown. Normal animation.

So this draws the zombie's own design (3/4 cube head, muted
palette sampled from zombie_walk.png, forward arms) with real
muscle anatomy: trapezius, deltoids, biceps/forearms, pecs and
abs shading through the stretched shirt, quad shading through
the pants. A stone backpack and a bat complete the boss.

128 px frames. Sheets: boss_idle 4, boss_walk 6, boss_bat 5
(windup x3, swing, recover), boss_throw 5 (reach, grab, raise,
throw, recover), boss_death 5. Frame durations live in
zombie.gd and sum to the bat/throw windup clocks.
"""
import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "sprites", "zombie")
F = 128

# Normal zombie palette (sampled from zombie_walk.png) + shades.
OUTLINE = (21, 22, 33, 255)
SKIN_L = (138, 184, 104, 255)
SKIN = (116, 156, 88, 255)
SKIN_D = (104, 142, 80, 255)
SKIN_XD = (47, 73, 50, 255)
SHIRT_L = (53, 168, 159, 255)
SHIRT = (37, 136, 129, 255)
SHIRT_D = (26, 95, 92, 255)
PANTS_L = (44, 62, 92, 255)
PANTS = (32, 47, 69, 255)
PANTS_D = (22, 33, 50, 255)
PACK = (107, 74, 42, 255)
PACK_L = (134, 96, 58, 255)
PACK_D = (74, 51, 25, 255)
PACK_OUT = (42, 32, 24, 255)
STONE = (125, 133, 144, 255)
STONE_L = (167, 174, 184, 255)
STONE_D = (86, 94, 104, 255)
GRASS = (77, 143, 63, 255)
DIRT = (110, 79, 48, 255)
BAT = (169, 124, 70, 255)
BAT_L = (196, 154, 94, 255)
BAT_D = (125, 90, 48, 255)
TEETH = (232, 224, 192, 255)


def limb(d, a, b, width, color):
    d.line([a, b], fill=OUTLINE, width=width + 5)
    for p in (a, b):
        r = (width + 5) / 2
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=OUTLINE)
    d.line([a, b], fill=color, width=width)
    for p in (a, b):
        r = width / 2
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=color)


def poly(d, points, fill, width=3):
    d.polygon(points, fill=fill)
    d.line(points + [points[0]], fill=OUTLINE, width=width, joint="curve")


def stone(d, cx, cy, r, spin=0.0):
    pts = []
    for i in range(8):
        a = spin + math.tau * i / 8
        rr = r * (0.86 + 0.14 * math.sin(i * 2.3))
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.92))
    d.polygon(pts, fill=STONE)
    d.line(pts + [pts[0]], fill=STONE_D, width=2)
    d.polygon([(cx - r * 0.5, cy - r * 0.3), (cx, cy - r * 0.65),
               (cx + r * 0.25, cy - r * 0.15), (cx - r * 0.1, cy + r * 0.1)],
              fill=STONE_L)


def bat(d, hand, angle_deg, length=46):
    a = math.radians(angle_deg)
    dirv = (math.cos(a), math.sin(a))
    side = (-dirv[1], dirv[0])
    tip = (hand[0] + dirv[0] * length, hand[1] + dirv[1] * length)
    grip = (hand[0] - dirv[0] * 8, hand[1] - dirv[1] * 8)
    pts = [(grip[0] + side[0] * 3.2, grip[1] + side[1] * 3.2),
           (tip[0] + side[0] * 7, tip[1] + side[1] * 7),
           (tip[0] - side[0] * 7, tip[1] - side[1] * 7),
           (grip[0] - side[0] * 3.2, grip[1] - side[1] * 3.2)]
    poly(d, pts, BAT, width=3)
    mid = (hand[0] + dirv[0] * length * 0.55,
           hand[1] + dirv[1] * length * 0.55)
    d.polygon([(mid[0] + side[0] * 5.6, mid[1] + side[1] * 5.6),
               (tip[0] + side[0] * 7, tip[1] + side[1] * 7),
               (tip[0] - side[0] * 7, tip[1] - side[1] * 7),
               (mid[0] - side[0] * 5.6, mid[1] - side[1] * 5.6)],
              fill=BAT_D)
    d.line([(grip[0] + side[0] * 1.8, grip[1] + side[1] * 1.8),
            (tip[0] + side[0] * 4.4, tip[1] + side[1] * 4.4)],
           fill=BAT_L, width=3)
    for t in (-0.04, 0.07, 0.18):
        p = (hand[0] + dirv[0] * length * t, hand[1] + dirv[1] * length * t)
        d.line([(p[0] + side[0] * 3.8, p[1] + side[1] * 3.8),
                (p[0] - side[0] * 3.8, p[1] - side[1] * 3.8)],
               fill=PACK_D, width=3)
    fist(d, hand)


def fist(d, pos, r=9):
    d.rounded_rectangle([pos[0] - r, pos[1] - r, pos[0] + r, pos[1] + r],
                        radius=4, fill=SKIN, outline=OUTLINE, width=3)
    for dx in (-4, 0, 4):
        d.line([(pos[0] + dx, pos[1] + r - 5), (pos[0] + dx, pos[1] + r - 2)],
               fill=SKIN_XD, width=2)


def arm(d, shoulder, elbow, hand, sleeve=True):
    """Pumped arm: deltoid ball, thick bicep, thick forearm."""
    limb(d, shoulder, elbow, 21, SKIN)
    # Bicep bulge shading.
    mx = (shoulder[0] + elbow[0]) / 2
    my = (shoulder[1] + elbow[1]) / 2
    d.ellipse([mx - 9, my - 11, mx + 9, my + 11], fill=SKIN_L)
    d.arc([mx - 9, my - 11, mx + 9, my + 11], start=300, end=120,
          fill=SKIN_XD, width=2)
    limb(d, elbow, hand, 17, SKIN_D)
    # Forearm vein.
    vx = (elbow[0] + hand[0]) / 2
    vy = (elbow[1] + hand[1]) / 2
    d.line([(vx - 5, vy - 7), (vx + 2, vy), (vx - 4, vy + 7)],
           fill=SKIN_XD, width=2)
    # Deltoid + torn sleeve.
    d.ellipse([shoulder[0] - 14, shoulder[1] - 14,
               shoulder[0] + 14, shoulder[1] + 14],
              fill=SKIN, outline=OUTLINE, width=3)
    d.ellipse([shoulder[0] - 10, shoulder[1] - 12,
               shoulder[0] + 4, shoulder[1] - 2], fill=SKIN_L)
    if sleeve:
        d.polygon([(shoulder[0] - 13, shoulder[1] - 9),
                   (shoulder[0] + 13, shoulder[1] - 9),
                   (shoulder[0] + 11, shoulder[1] - 1),
                   (shoulder[0] + 4, shoulder[1] - 5),
                   (shoulder[0] - 4, shoulder[1] - 1),
                   (shoulder[0] - 11, shoulder[1] - 4)],
                  fill=SHIRT_D)


def draw_boss(pose):
    img = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    bob = pose.get("bob", 0)
    lean = pose.get("lean", 0)
    pack_bob = pose.get("pack_bob", bob)
    blink = pose.get("blink", False)
    grit = pose.get("grit", False)
    swing = pose.get("leg_swing", 0)
    lift = pose.get("foot_lift", 0)
    far_elbow = pose.get("far_elbow", (104, 66 + bob))
    far_hand = pose.get("far_hand", (110, 80 + bob))
    near_elbow = pose.get("near_elbow", (50, 88 + bob))
    near_hand = pose.get("near_hand", (68, 94 + bob))
    bat_hand = pose.get("bat_hand")  # None = far hand
    bat_angle = pose.get("bat_angle", -58)
    held = pose.get("held")
    swoosh = pose.get("swoosh", False)
    cx = 68 + lean

    # ---- backpack behind the left shoulder ----
    py = pack_bob
    stone(d, 22, 34 + py, 14, 0.4)
    stone(d, 38, 27 + py, 11, 1.7)
    d.rectangle([14, 26 + py, 34, 46 + py], fill=DIRT, outline=PACK_OUT,
                width=2)
    d.rectangle([14, 26 + py, 34, 34 + py], fill=GRASS)
    d.rounded_rectangle([8, 42 + py, 48, 92 + py], radius=9, fill=PACK,
                        outline=PACK_OUT, width=3)
    d.rounded_rectangle([8, 42 + py, 48, 60 + py], radius=9, fill=PACK_L,
                        outline=PACK_OUT, width=3)
    d.rectangle([8, 54 + py, 48, 60 + py], fill=PACK_L)
    d.line([(8, 60 + py), (48, 60 + py)], fill=PACK_D, width=3)
    d.rounded_rectangle([12, 68 + py, 30, 86 + py], radius=4, fill=PACK_D,
                        outline=PACK_OUT, width=2)
    for sx in range(14, 46, 7):
        d.line([(sx, 56 + py), (sx + 4, 56 + py)], fill=PACK_D, width=2)

    # ---- legs: thick quads in the same navy pants ----
    hip_y = 94 + bob
    foot_l = (50 - swing * 14, 121 - max(0, swing) * lift)
    foot_r = (88 + swing * 14, 121 - max(0, -swing) * lift)
    knee_l = ((56 + foot_l[0]) / 2 + 5, (hip_y + foot_l[1]) / 2)
    knee_r = ((82 + foot_r[0]) / 2 + 5, (hip_y + foot_r[1]) / 2)
    limb(d, (56, hip_y), knee_l, 25, PANTS)
    limb(d, knee_l, (foot_l[0], foot_l[1] - 5), 19, PANTS_D)
    limb(d, (82, hip_y), knee_r, 25, PANTS)
    limb(d, knee_r, (foot_r[0], foot_r[1] - 5), 19, PANTS_D)
    # Quad shading through the pants.
    for hip, knee in (((56, hip_y), knee_l), ((82, hip_y), knee_r)):
        mx = (hip[0] + knee[0]) / 2
        my = (hip[1] + knee[1]) / 2
        d.ellipse([mx - 8, my - 12, mx + 8, my + 12], fill=PANTS_L)
        d.arc([mx - 8, my - 12, mx + 8, my + 12], start=300, end=110,
              fill=PANTS_D, width=2)
    for foot in (foot_l, foot_r):
        d.ellipse([foot[0] - 13, foot[1] - 8, foot[0] + 15, foot[1] + 3],
                  fill=OUTLINE)
        d.rectangle([foot[0] - 13, foot[1] - 2, foot[0] + 15, foot[1] + 3],
                    fill=(52, 54, 68, 255))

    # ---- torso: same teal shirt, stretched over pecs/abs ----
    ty = bob
    poly(d, [(cx - 34, 56 + ty), (cx + 34, 56 + ty), (cx + 26, 98 + ty),
             (cx - 26, 98 + ty)], SHIRT, width=3)
    d.polygon([(cx + 16, 56 + ty), (cx + 34, 56 + ty), (cx + 26, 98 + ty),
               (cx + 12, 98 + ty)], fill=SHIRT_D)
    d.polygon([(cx - 34, 56 + ty), (cx - 20, 56 + ty), (cx - 18, 98 + ty),
               (cx - 26, 98 + ty)], fill=SHIRT_L)
    # Pecs bulging through the shirt.
    for px in (cx - 14, cx + 14):
        d.ellipse([px - 15, 58 + ty, px + 15, 80 + ty], fill=SHIRT_L)
        d.arc([px - 15, 58 + ty, px + 15, 80 + ty], start=15, end=165,
              fill=SHIRT_D, width=3)
        d.ellipse([px - 9, 61 + ty, px + 2, 68 + ty], fill=(96, 196, 186, 255))
    d.line([(cx, 60 + ty), (cx, 96 + ty)], fill=SHIRT_D, width=2)
    # Abs through the shirt.
    for ay in (83, 90):
        d.line([(cx - 13, ay + ty), (cx + 13, ay + ty)],
               fill=SHIRT_D, width=2)
    for ax in (cx - 7, cx + 7):
        d.line([(ax, 79 + ty), (ax, 96 + ty)], fill=SHIRT_D, width=1)
    # Backpack strap across the chest.
    d.polygon([(cx - 30, 57 + ty), (cx - 21, 56 + ty), (cx + 4, 97 + ty),
               (cx - 5, 98 + ty)], fill=PACK_D)
    d.rectangle([cx - 16, 74 + ty, cx - 8, 82 + ty], fill=BAT_L,
                outline=PACK_OUT, width=2)
    # Belt.
    d.rectangle([cx - 26, 95 + ty, cx + 26, 101 + ty], fill=PACK_D)
    d.line([(cx - 26, 95 + ty), (cx + 26, 95 + ty)], fill=OUTLINE, width=2)

    # ---- near arm (front, lower) ----
    arm(d, (cx - 30, 64 + ty), near_elbow, near_hand)
    fist(d, near_hand)

    # ---- trapezius + thick neck ----
    d.polygon([(cx - 30, 58 + ty), (cx - 12, 47 + ty), (cx + 12, 47 + ty),
               (cx + 30, 58 + ty)], fill=SKIN_D)
    d.rectangle([cx - 11, 44 + ty, cx + 11, 58 + ty], fill=SKIN_D)

    # ---- square cube head, same as the normal zombie ----
    hx = cx - 4
    hy = ty
    # Side face (left, darker) + top face (lighter) + front face.
    poly(d, [(hx - 22, 18 + hy), (hx - 14, 10 + hy), (hx - 14, 46 + hy),
             (hx - 22, 38 + hy)], SKIN_XD, width=3)
    poly(d, [(hx - 22, 18 + hy), (hx - 14, 10 + hy), (hx + 22, 10 + hy),
             (hx + 14, 18 + hy)], SKIN_L, width=3)
    poly(d, [(hx - 14, 18 + hy), (hx + 22, 18 + hy), (hx + 22, 54 + hy),
             (hx - 14, 54 + hy)], SKIN, width=3)
    d.polygon([(hx + 12, 18 + hy), (hx + 22, 18 + hy), (hx + 22, 54 + hy),
               (hx + 12, 54 + hy)], fill=SKIN_D)
    # Jaw shading + stubble.
    d.rectangle([hx - 12, 47 + hy, hx + 20, 53 + hy], fill=SKIN_D)
    for sx in range(int(hx - 10), int(hx + 20), 5):
        d.line([(sx, 50 + hy), (sx + 2, 53 + hy)], fill=SKIN_XD, width=2)
    # Diagonal brow line + small black eyes (zombie face).
    d.line([(hx - 10, 27 + hy), (hx + 18, 33 + hy)], fill=SKIN_XD, width=3)
    for ex, ey in ((hx - 3, 36), (hx + 13, 34)):
        if blink:
            d.line([(ex - 3, ey + 3 + hy), (ex + 3, ey + 3 + hy)],
                   fill=OUTLINE, width=3)
        else:
            d.rectangle([ex - 3, ey + hy, ex + 3, ey + 6 + hy], fill=OUTLINE)
    # Nose + mouth.
    d.polygon([(hx + 4, 40 + hy), (hx + 10, 40 + hy), (hx + 7, 45 + hy)],
              fill=SKIN_XD)
    if grit:
        d.rounded_rectangle([hx - 4, 46 + hy, hx + 14, 52 + hy], radius=2,
                            fill=TEETH, outline=OUTLINE, width=2)
        for tx in range(int(hx), int(hx + 14), 5):
            d.line([(tx, 46 + hy), (tx, 52 + hy)], fill=OUTLINE, width=1)
    else:
        d.line([(hx - 3, 48 + hy), (hx + 13, 47 + hy)], fill=OUTLINE, width=3)
        for tx, th in ((hx, 5), (hx + 8, 6)):
            d.polygon([(tx, 48 + hy), (tx + 4, 48 + hy),
                       (tx + 2, 48 + hy + th)], fill=TEETH)

    # ---- far arm + bat / held stone ----
    if swoosh:
        overlay = Image.new("RGBA", (F, F), (0, 0, 0, 0))
        od = ImageDraw.Draw(overlay)
        for r, a in [(34, 130), (43, 80)]:
            od.arc([cx + 30 - r, 66 + ty - r, cx + 30 + r, 66 + ty + r],
                   start=-75, end=55, fill=(235, 255, 220, a), width=4)
        img.alpha_composite(overlay)
        d = ImageDraw.Draw(img, "RGBA")
    arm(d, (cx + 30, 62 + ty), far_elbow, far_hand)
    bat(d, bat_hand if bat_hand is not None else far_hand, bat_angle)
    fist(d, far_hand)
    if held is not None:
        stone(d, held[0], held[1], held[2], 0.7)
        fist(d, (held[0], held[1] + held[2] - 2), r=8)
    return img


def make_idle():
    frames = []
    for i in range(4):
        bob = [0, 1, 2, 1][i]
        frames.append(draw_boss({
            "bob": bob, "blink": i == 2,
            "far_elbow": (104, 66 + bob), "far_hand": (110, 80 + bob),
            "bat_angle": -58 + [0, -3, -3, 0][i],
        }))
    return frames


def make_walk():
    frames = []
    for i in range(6):
        phase = math.sin(math.tau * i / 6)
        bob = -abs(math.cos(math.tau * i / 6)) * 2
        frames.append(draw_boss({
            "bob": bob, "lean": phase * 2, "pack_bob": bob + phase,
            "leg_swing": phase, "foot_lift": 8,
            "far_elbow": (104, 66 + bob), "far_hand": (110, 80 + bob),
            "near_elbow": (50 + phase * 4, 88 + bob),
            "near_hand": (68 + phase * 5, 94 + bob),
            "bat_angle": -54 + phase * 8,
        }))
    return frames


def make_bat():
    return [
        draw_boss({"bat_angle": -58}),
        draw_boss({"bob": 1, "lean": 2, "grit": True,
                   "far_elbow": (102, 52), "far_hand": (106, 34),
                   "bat_angle": -112}),
        draw_boss({"bob": 0, "lean": 3, "grit": True,
                   "far_elbow": (98, 48), "far_hand": (100, 28),
                   "bat_angle": -140}),
        draw_boss({"bob": 3, "lean": -4, "grit": True, "swoosh": True,
                   "far_elbow": (106, 78), "far_hand": (112, 92),
                   "bat_angle": 42}),
        draw_boss({"bob": 4, "lean": -2, "swoosh": True,
                   "far_elbow": (104, 84), "far_hand": (108, 98),
                   "bat_angle": 70}),
    ]


def make_throw():
    near = {"near_elbow": (50, 88), "near_hand": (66, 96),
            "bat_hand": (66, 96), "bat_angle": 96}
    return [
        draw_boss({"lean": 2, "far_elbow": (76, 44),
                   "far_hand": (48, 36), **near}),
        draw_boss({"lean": 2, "far_elbow": (76, 44),
                   "far_hand": (48, 34), "held": (47, 27, 11), **near}),
        draw_boss({"lean": 2, "grit": True, "far_elbow": (100, 48),
                   "far_hand": (104, 30), "held": (105, 21, 12), **near}),
        draw_boss({"bob": 2, "lean": -4, "grit": True, "swoosh": True,
                   "far_elbow": (106, 70), "far_hand": (112, 78), **near}),
        draw_boss({"bob": 2, "bat_angle": -46}),
    ]


CUBE_COLORS = [(116, 156, 88), (47, 73, 50), (37, 136, 129),
               (32, 47, 69), (104, 142, 80), (21, 22, 33),
               (107, 74, 42), (125, 133, 144)]


def cubes(img, count, seed, alpha=255, spread=1.0):
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    rng = random.Random(seed)
    for _ in range(count):
        s = rng.choice([4, 6, 6, 8])
        x = 64 + rng.uniform(-42, 42) * spread
        y = 118 - rng.uniform(0, 24) * spread
        d.rectangle([x, y, x + s, y + s],
                    fill=rng.choice(CUBE_COLORS) + (alpha,))
    return out


def squash(img, sy, sx=1.0):
    bbox = img.getchannel("A").getbbox()
    body = img.crop(bbox)
    nw, nh = round(body.width * sx), round(body.height * sy)
    body = body.resize((nw, nh), Image.NEAREST)
    out = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    out.alpha_composite(body, ((F - nw) // 2, 124 - nh))
    return out


def make_death():
    hit = draw_boss({"lean": 3, "blink": True, "bat_angle": -28})
    base = draw_boss({"blink": True, "far_elbow": (104, 80),
                      "far_hand": (108, 94), "bat_angle": 58})
    return [
        hit,
        cubes(squash(base, 0.85, 1.04), 5, seed=1),
        cubes(squash(base, 0.62, 1.10), 9, seed=2),
        cubes(squash(base, 0.38, 1.18), 13, seed=3),
        cubes(Image.new("RGBA", (F, F), (0, 0, 0, 0)), 16, seed=4,
              alpha=170, spread=1.25),
    ]


def sheet(frames, name):
    out = Image.new("RGBA", (F * len(frames), F), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * F, 0))
    path = os.path.join(OUT, name)
    out.save(path, optimize=True)
    print("saved", path, out.size)


def main():
    sets = [("idle", make_idle()), ("walk", make_walk()),
            ("bat", make_bat()), ("throw", make_throw()),
            ("death", make_death())]
    for name, frames in sets:
        sheet(frames, f"boss_{name}.png")
    # Preview with the normal zombie (x2) for style comparison.
    walk = Image.open(os.path.join(OUT, "zombie_walk.png")).convert("RGBA")
    zombie = [walk.crop((i * 64, 0, i * 64 + 64, 64)).resize(
        (128, 128), Image.NEAREST) for i in range(6)]
    rows = sets + [("normal zombie", zombie)]
    preview = Image.new("RGB", (6 * F + 20, len(rows) * (F + 28) + 10),
                        (90, 170, 80))
    d = ImageDraw.Draw(preview)
    for r, (name, frames) in enumerate(rows):
        y = 10 + r * (F + 28)
        d.text((10, y), name, fill="white")
        for i, f in enumerate(frames):
            x = 10 + i * F
            preview.paste(f, (x, y + 24), f)
            d.rectangle([x, y + 24, x + F - 1, y + 24 + F - 1],
                        outline=(255, 255, 255))
    preview = preview.resize((preview.width * 2, preview.height * 2),
                             Image.NEAREST)
    preview.save("/tmp/boss_preview.png")
    print("preview /tmp/boss_preview.png", preview.size)


if __name__ == "__main__":
    main()
