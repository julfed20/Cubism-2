#!/usr/bin/env python3
"""Generate the zombie boss sheets in the game's own zombie style.

Owner feedback 2026-12-23: the first sprite boss (front-facing,
bright, crowned) did not fit the game's style. So the boss is now
derived from the normal zombie's walk frames exactly like
tools/generate_zombie_sheets.py derives idle/attack/death: same
cube head, same muted palette, same forward-arm pose -- only
pumped up. The torso/arms/legs are widened per row (head barely),
a stone backpack and a bat are drawn in the same pixel style and
palette, and there is NO crown.

Work happens on the zombie's native 64 px grid, then frames are
upscaled x2 nearest to the 128 px boss frame, so pixel size and
animation timing match the normal zombie.

Sheets (sprites/zombie/): boss_idle 4, boss_walk 6, boss_bat 5
(windup x3, swing, recover), boss_throw 5 (reach, grab, raise,
throw, recover), boss_death 5. Frame durations live in zombie.gd
and sum to the bat/throw windup clocks.
"""
import math
import os
import random

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "sprites", "zombie")
WALK = Image.open(os.path.join(OUT, "zombie_walk.png")).convert("RGBA")
FW = 64
WAIST = 40
CENTER = 26  # body centre after the pumped warp (room for the bat)

# Normal zombie palette (sampled from zombie_walk.png).
SKIN = (116, 156, 88, 255)
SKIN_D = (104, 142, 80, 255)
SKIN_XD = (47, 73, 50, 255)
SHIRT = (37, 136, 129, 255)
PANTS = (32, 47, 69, 255)
DARK = (21, 22, 33, 255)
# Gear in the same muted register.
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


def frame(i):
    return WALK.crop((i * FW, 0, i * FW + FW, FW))


BASE = frame(2)
BRACE = frame(0)


def _factor(y):
    """Pumped warp: head ~same, torso/arms much wider, legs wider."""
    if y < 22:
        return 1.12
    if y < 30:
        return 1.12 + (y - 22) / 8 * 0.38
    if y < 42:
        return 1.5
    if y < 48:
        return 1.5 - (y - 42) / 6 * 0.18
    return 1.32


def pump(img):
    """Widen each row around the body centre, nearest neighbour."""
    out = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    for y in range(FW):
        row = img.crop((0, y, FW, y + 1))
        f = _factor(y)
        nw = round(FW * f)
        row = row.resize((nw, 1), Image.NEAREST)
        # Original centre 30 maps to CENTER.
        x0 = round(CENTER - 30 * f)
        out.alpha_composite(row, (x0, y))
    return out


def map_x(x, y):
    return CENTER + (x - 30) * _factor(y)


def upper_lower(img):
    return img.crop((0, 0, FW, WAIST)), img.crop((0, WAIST, FW, FW))


def compose(upper, lower, upper_dx=0, upper_dy=0, lean=0.0):
    out = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    out.alpha_composite(lower, (0, WAIST))
    if upper_dy < 0:
        top = lower.crop((0, 0, FW, 1))
        for i in range(-upper_dy):
            out.alpha_composite(top, (0, WAIST - 1 - i))
    for y in range(WAIST):
        dx = upper_dx + round(lean * (WAIST - y) / WAIST)
        out.alpha_composite(upper.crop((0, y, FW, y + 1)),
                            (dx, y + upper_dy))
    return out


def blink(img):
    out = img.copy()
    d = ImageDraw.Draw(out)
    for (x0, y0, x1, y1) in [(27, 21, 29, 24), (35, 17, 37, 20)]:
        mx0, mx1 = round(map_x(x0, y0)), round(map_x(x1, y0))
        d.rectangle([mx0, y0, mx1, y1], fill=SKIN)
        d.line([mx0, (y0 + y1) // 2, mx1, (y0 + y1) // 2],
               fill=SKIN_XD, width=1)
    return out


def stone(d, cx, cy, r, spin=0.0):
    pts = []
    for i in range(8):
        a = spin + math.tau * i / 8
        rr = r * (0.86 + 0.14 * math.sin(i * 2.3))
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * 0.92))
    d.polygon(pts, fill=STONE)
    d.line(pts + [pts[0]], fill=STONE_D, width=1)
    d.polygon([(cx - r * 0.5, cy - r * 0.3), (cx, cy - r * 0.65),
               (cx + r * 0.25, cy - r * 0.15), (cx - r * 0.1, cy + r * 0.1)],
              fill=STONE_L)


def backpack(dy=0):
    """Stone backpack behind the left shoulder, zombie palette."""
    img = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    stone(d, 8, 15 + dy, 8, 0.4)
    stone(d, 17, 11 + dy, 7, 1.7)
    # Grass block poking out of the top.
    d.rectangle([12, 12 + dy, 23, 24 + dy], fill=DIRT, outline=PACK_OUT)
    d.rectangle([12, 12 + dy, 23, 17 + dy], fill=GRASS)
    # Pack body + flap + pocket + stitching.
    d.rounded_rectangle([1, 20 + dy, 23, 46 + dy], radius=4, fill=PACK,
                        outline=PACK_OUT, width=1)
    d.rounded_rectangle([1, 20 + dy, 23, 30 + dy], radius=4, fill=PACK_L,
                        outline=PACK_OUT, width=1)
    d.rectangle([1, 27 + dy, 23, 30 + dy], fill=PACK_L)
    d.line([1, 30 + dy, 23, 30 + dy], fill=PACK_D, width=1)
    d.rounded_rectangle([3, 34 + dy, 13, 44 + dy], radius=2, fill=PACK_D,
                        outline=PACK_OUT, width=1)
    for sx in range(4, 21, 4):
        d.line([sx, 28 + dy, sx + 2, 28 + dy], fill=PACK_D, width=1)
    return img


def strap(img):
    """Backpack strap across the chest + deltoid/trap shading."""
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    d.polygon([(16, 27), (21, 26), (34, 42), (29, 43)], fill=PACK_D)
    d.rectangle([24, 33, 28, 37], fill=(196, 154, 94, 255),
                outline=PACK_OUT)
    return out


def bat(img, hand, angle_deg, length=23):
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    a = math.radians(angle_deg)
    dirv = (math.cos(a), math.sin(a))
    side = (-dirv[1], dirv[0])
    tip = (hand[0] + dirv[0] * length, hand[1] + dirv[1] * length)
    grip = (hand[0] - dirv[0] * 4, hand[1] - dirv[1] * 4)
    pts = [(grip[0] + side[0] * 1.6, grip[1] + side[1] * 1.6),
           (tip[0] + side[0] * 3.6, tip[1] + side[1] * 3.6),
           (tip[0] - side[0] * 3.6, tip[1] - side[1] * 3.6),
           (grip[0] - side[0] * 1.6, grip[1] - side[1] * 1.6)]
    d.polygon(pts, fill=BAT)
    d.line(pts + [pts[0]], fill=BAT_D, width=1)
    mid = (hand[0] + dirv[0] * length * 0.55,
           hand[1] + dirv[1] * length * 0.55)
    d.polygon([(mid[0] + side[0] * 2.8, mid[1] + side[1] * 2.8),
               (tip[0] + side[0] * 3.6, tip[1] + side[1] * 3.6),
               (tip[0] - side[0] * 3.6, tip[1] - side[1] * 3.6),
               (mid[0] - side[0] * 2.8, mid[1] - side[1] * 2.8)],
              fill=BAT_D)
    d.line([(grip[0] + side[0], grip[1] + side[1]),
            (tip[0] + side[0] * 2.2, tip[1] + side[1] * 2.2)],
           fill=BAT_L, width=1)
    for t in (-0.04, 0.07, 0.18):
        p = (hand[0] + dirv[0] * length * t, hand[1] + dirv[1] * length * t)
        d.line([(p[0] + side[0] * 2, p[1] + side[1] * 2),
                (p[0] - side[0] * 2, p[1] - side[1] * 2)],
               fill=PACK_D, width=1)
    # Fist over the grip.
    d.rounded_rectangle([hand[0] - 4, hand[1] - 4, hand[0] + 4, hand[1] + 4],
                        radius=2, fill=SKIN, outline=SKIN_XD, width=1)
    return out


def swoosh(img, center, strength=1.0):
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    for r, a in [(15, 150), (19, 90)]:
        box = [center[0] - r, center[1] - r, center[0] + r, center[1] + r]
        d.arc(box, start=-70, end=50,
              fill=(235, 255, 220, int(a * strength)), width=2)
    return out


# Far-arm extraction on the ORIGINAL frame, then pump the result so
# the moved arm is as thick as the rest of the pumped body.
ARM_BOX = (36, 22, 52, 38)
ARM_PIVOT = (38, 28)


def extract_arm(img):
    body = img.copy()
    arm = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    px_b, px_a, px_i = body.load(), arm.load(), img.load()
    for y in range(ARM_BOX[1], ARM_BOX[3]):
        for x in range(38, ARM_BOX[2]):
            if px_i[x, y][3] > 0:
                px_a[x, y] = px_i[x, y]
                px_b[x, y] = (0, 0, 0, 0)
    return body, arm


def rotate_about(layer, angle_deg, pivot=ARM_PIVOT):
    big = Image.new("RGBA", (FW * 3, FW * 3), (0, 0, 0, 0))
    big.alpha_composite(layer, (FW, FW))
    rot = big.rotate(-angle_deg, resample=Image.NEAREST,
                     center=(FW + pivot[0], FW + pivot[1]))
    return rot.crop((FW, FW, FW * 2, FW * 2))


def limb(img, p1, p2):
    out = img.copy()
    d = ImageDraw.Draw(out)
    d.line([p1, p2], fill=SKIN_XD, width=9)
    d.line([p1, p2], fill=SKIN, width=6)
    d.line([(p1[0], p1[1] + 2), (p2[0], p2[1] + 2)], fill=SKIN_D, width=2)
    return out


def far_arm(img, elbow, hand):
    """Thick pumped far arm in zombie style: teal sleeve, skin
    forearm, blocky fist. Drawn manually so the pumped warp does
    not stretch it into a trunk."""
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    shoulder = (37, 28)
    sleeve_end = (shoulder[0] + (elbow[0] - shoulder[0]) * 0.4,
                  shoulder[1] + (elbow[1] - shoulder[1]) * 0.4)
    d.line([shoulder, elbow], fill=SKIN_XD, width=11)
    d.line([shoulder, elbow], fill=SKIN, width=8)
    d.line([shoulder, sleeve_end], fill=SHIRT, width=9)
    d.line([elbow, hand], fill=SKIN_XD, width=10)
    d.line([elbow, hand], fill=SKIN, width=7)
    d.line([(elbow[0], elbow[1] + 2), (hand[0], hand[1] + 2)],
           fill=SKIN_D, width=2)
    return out


def finish(body, pack_dy=0, elbow=(45, 34), hand=(53, 32),
           bat_hand=None, bat_angle=-62, held=None,
           swoosh_at=None, swoosh_strength=1.0):
    """Backpack behind, pumped body (far arm already extracted),
    strap, manual far arm, bat/stone."""
    out = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    out.alpha_composite(backpack(pack_dy))
    out.alpha_composite(pump(body))
    out = strap(out)
    if swoosh_at is not None:
        out = swoosh(out, swoosh_at, swoosh_strength)
    out = far_arm(out, elbow, hand)
    out = bat(out, bat_hand if bat_hand is not None else hand, bat_angle)
    if held is not None:
        d = ImageDraw.Draw(out, "RGBA")
        stone(d, held[0], held[1], held[2], 0.7)
        # Fingers over the stone.
        d.rounded_rectangle([held[0] - 4, held[1] + 2, held[0] + 4,
                             held[1] + 7], radius=2, fill=SKIN,
                            outline=SKIN_XD, width=1)
    return out


def no_far_arm(img):
    return extract_arm(img)[0]


HAND = (53, 32)
NEAR_HAND = (31, 41)  # bat rests here while throwing


def make_idle():
    up, lo = upper_lower(no_far_arm(BASE))
    bodies = [compose(up, lo, 0, 0, 0), compose(up, lo, 0, 1, 1),
              compose(up, lo, 0, 1, 1), compose(up, lo, 0, 0, 0)]
    frames = []
    for i, body in enumerate(bodies):
        f = finish(body, pack_dy=1 if i in (1, 2) else 0,
                   hand=(HAND[0], HAND[1] + (1 if i in (1, 2) else 0)),
                   bat_angle=-62 + [0, -3, -3, 0][i])
        if i == 2:
            f = blink(f)
        frames.append(f)
    return frames


def make_walk():
    frames = []
    for i in range(6):
        phase = math.sin(math.tau * i / 6)
        frames.append(finish(
            no_far_arm(frame(i)), pack_dy=round(abs(phase)),
            elbow=(45, 34 + round(phase)),
            hand=(HAND[0], HAND[1] + round(phase)),
            bat_angle=-58 + phase * 8))
    return frames


def make_bat():
    frames = []
    # 0: neutral (same as idle 0, bat resting) -- no pop.
    frames.append(finish(no_far_arm(BASE), hand=HAND, bat_angle=-62))
    # 1-2: windup, arm + bat raised high.
    body = no_far_arm(BRACE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=-1, upper_dy=-1, lean=-3)
    frames.append(finish(f, elbow=(43, 23), hand=(47, 15),
                         bat_angle=-112))
    f = compose(up, lo, upper_dx=-2, upper_dy=-1, lean=-4)
    frames.append(finish(f, elbow=(41, 21), hand=(43, 12),
                         bat_angle=-138))
    # 3: swing -- lunge, bat whips down-forward with arcs.
    body = no_far_arm(BASE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=2, upper_dy=1, lean=5)
    frames.append(finish(f, elbow=(47, 37), hand=(55, 41),
                         bat_angle=40, swoosh_at=(45, 30)))
    # 4: recover, bat low.
    f = compose(up, lo, upper_dx=1, upper_dy=2, lean=3)
    frames.append(finish(f, elbow=(46, 40), hand=(52, 45),
                         bat_angle=68, swoosh_at=(45, 32),
                         swoosh_strength=0.4))
    return frames


def make_throw():
    frames = []
    body = no_far_arm(BASE)
    up, lo = upper_lower(body)
    # 0: reach back over the shoulder into the backpack.
    f = compose(up, lo, upper_dx=-1, upper_dy=0, lean=-2)
    frames.append(finish(f, elbow=(33, 19), hand=(22, 15),
                         bat_hand=NEAR_HAND, bat_angle=96))
    # 1: grab -- stone in the hand above the pack.
    frames.append(finish(f, elbow=(33, 19), hand=(22, 14),
                         bat_hand=NEAR_HAND, bat_angle=96,
                         held=(21, 9, 6)))
    # 2: raise the stone high, lean back.
    body = no_far_arm(BRACE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=-1, upper_dy=-1, lean=-3)
    frames.append(finish(f, elbow=(42, 20), hand=(45, 12),
                         bat_hand=NEAR_HAND, bat_angle=96,
                         held=(46, 7, 7)))
    # 3: throw -- arm whips forward, stone gone (projectile spawns).
    body = no_far_arm(BASE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=2, upper_dy=1, lean=5)
    frames.append(finish(f, elbow=(47, 33), hand=(55, 34),
                         bat_hand=NEAR_HAND, bat_angle=96,
                         swoosh_at=(46, 25), swoosh_strength=0.8))
    # 4: recover, bat back in the far hand.
    f = compose(up, lo, upper_dx=0, upper_dy=1, lean=1)
    frames.append(finish(f, hand=HAND, bat_angle=-48))
    return frames


CUBE_COLORS = [(116, 156, 88), (47, 73, 50), (37, 136, 129),
               (32, 47, 69), (104, 142, 80), (21, 22, 33),
               (107, 74, 42), (125, 133, 144)]


def cubes(img, count, seed, alpha=255, spread=1.0):
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    rng = random.Random(seed)
    for _ in range(count):
        s = rng.choice([2, 3, 3, 4])
        x = 30 + rng.uniform(-22, 22) * spread
        y = 59 - rng.uniform(0, 12) * spread
        d.rectangle([x, y, x + s, y + s],
                    fill=rng.choice(CUBE_COLORS) + (alpha,))
    return out


def squash(img, sy, sx=1.0):
    bbox = img.getchannel("A").getbbox()
    body = img.crop(bbox)
    nw, nh = round(body.width * sx), round(body.height * sy)
    body = body.resize((nw, nh), Image.NEAREST)
    out = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    out.alpha_composite(body, ((FW - nw) // 2, 62 - nh))
    return out


def make_death():
    up, lo = upper_lower(no_far_arm(BASE))
    hit = finish(compose(up, lo, upper_dx=-1, upper_dy=0, lean=-3),
                 elbow=(43, 34), hand=(51, 32), bat_angle=-30)
    base = finish(no_far_arm(BASE), elbow=(46, 38), hand=(53, 42),
                  bat_angle=55)
    return [
        hit,
        cubes(squash(base, 0.85, 1.04), 5, seed=1),
        cubes(squash(base, 0.62, 1.10), 9, seed=2),
        cubes(squash(base, 0.38, 1.18), 13, seed=3),
        cubes(Image.new("RGBA", (FW, FW), (0, 0, 0, 0)), 16, seed=4,
              alpha=170, spread=1.25),
    ]


def sheet(frames, name):
    out = Image.new("RGBA", (FW * 2 * len(frames), FW * 2), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        big = f.resize((FW * 2, FW * 2), Image.NEAREST)
        out.alpha_composite(big, (i * FW * 2, 0))
    path = os.path.join(OUT, name)
    out.save(path, optimize=True)
    print("saved", path, out.size)
    return frames


def main():
    sets = [("idle", make_idle()), ("walk", make_walk()),
            ("bat", make_bat()), ("throw", make_throw()),
            ("death", make_death())]
    for name, frames in sets:
        sheet(frames, f"boss_{name}.png")
    # Preview: boss rows + the normal zombie for style comparison.
    S = 4
    rows = [(name, frames) for name, frames in sets]
    zombie = [frame(i) for i in range(6)]
    width = 6 * FW * S + 20
    height = (len(rows) + 1) * (FW * S + 28) + 10
    preview = Image.new("RGB", (width, height), (90, 170, 80))
    d = ImageDraw.Draw(preview)
    for r, (name, frames) in enumerate(rows + [("normal zombie", zombie)]):
        y = 10 + r * (FW * S + 28)
        d.text((10, y), name, fill="white")
        for i, f in enumerate(frames):
            big = f.resize((FW * S, FW * S), Image.NEAREST)
            x = 10 + i * FW * S
            preview.paste(big, (x, y + 24), big)
            d.rectangle([x, y + 24, x + FW * S - 1, y + 24 + FW * S - 1],
                        outline=(255, 255, 255))
    preview.save("/tmp/boss_preview.png")
    print("preview /tmp/boss_preview.png", preview.size)


if __name__ == "__main__":
    main()
