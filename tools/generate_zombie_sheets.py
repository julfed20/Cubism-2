#!/usr/bin/env python3
#!/usr/bin/env python3
"""Generate sprites/zombie/zombie_{idle,attack,death}.png from the walk
sheet, so every animation shows the SAME zombie (same palette,
proportions and clothes as zombie_walk.png).

The old sheets were three different characters -- pale front-facing in
idle, dark-green in a torn beige shirt in attack, another pale one in
death -- so the zombie visibly changed identity whenever the animation
switched (playtest complaint 2026-12-23). Deriving the poses from the
walk frames themselves (upper-body lean/bob, far-arm raise and swipe,
squash into cubes on death) guarantees the identity cannot drift.

Attack timing is authored in ZombieFrames.tres to match zombie.gd:
frames 0-1 are the 0.35 s windup, frame 2 (the swipe) starts exactly
when the strike lands, frames 3-4 cover the 1.0 s recovery.
Frame 0 is pixel-identical to idle frame 0, so entering the attack
never pops.

Run: python3 tools/generate_zombie_sheets.py [--preview /tmp/z.png]
"""
from PIL import Image, ImageDraw
import math, random

import argparse, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
WALK = Image.open(os.path.join(ROOT, "sprites/zombie/zombie_walk.png")).convert("RGBA")
FW = 64
WAIST = 40  # rows above move as upper body, below stay planted


def frame(i):
    return WALK.crop((i * FW, 0, i * FW + FW, FW))


BASE = frame(2)     # legs apart, both feet planted: neutral stance
BRACE = frame(0)    # slightly wider stance for the windup


def upper_lower(img):
    return img.crop((0, 0, FW, WAIST)), img.crop((0, WAIST, FW, FW))


def compose(upper, lower, upper_dx=0, upper_dy=0, lean=0.0):
    """lean: px the top row shifts; rows shift proportionally to height
    above the waist (per-row integer shift keeps pixels crisp)."""
    out = Image.new("RGBA", (FW, FW), (0, 0, 0, 0))
    out.alpha_composite(lower, (0, WAIST))
    if upper_dy < 0:  # fill the waist gap with the lower body's top row
        top = lower.crop((0, 0, FW, 1))
        for i in range(-upper_dy):
            out.alpha_composite(top, (0, WAIST - 1 - i))
    for y in range(WAIST):
        dx = upper_dx + round(lean * (WAIST - y) / WAIST)
        row = upper.crop((0, y, FW, y + 1))
        out.alpha_composite(row, (dx, y + upper_dy))
    return out


# --- far arm (the horizontal arm reaching forward, x>=38) -------------
ARM_BOX = (36, 22, 52, 38)
ARM_PIVOT = (38, 28)


def extract_arm(img):
    """Return (body_without_far_arm, arm_layer) from a full frame."""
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
    """Rotate a full-frame layer around pivot, nearest neighbour.
    Positive angle = clockwise on screen (arm swings down)."""
    # PIL rotate() is counter-clockwise around the image centre.
    big = Image.new("RGBA", (FW * 3, FW * 3), (0, 0, 0, 0))
    big.alpha_composite(layer, (FW, FW))
    rot = big.rotate(-angle_deg, resample=Image.NEAREST,
                     center=(FW + pivot[0], FW + pivot[1]))
    return rot.crop((FW, FW, FW * 2, FW * 2))


def blink(img):
    """Close the eyes: paint skin-green over the black eye blocks."""
    out = img.copy()
    d = ImageDraw.Draw(out)
    skin = (116, 156, 88, 255)
    dark = (47, 73, 50, 255)
    for (x0, y0, x1, y1) in [(27, 21, 29, 24), (35, 17, 37, 20)]:
        d.rectangle([x0, y0, x1, y1], fill=skin)
        d.line([x0, (y0 + y1) // 2, x1, (y0 + y1) // 2], fill=dark, width=1)
    return out


def limb(img, p1, p2):
    """Skin segment connecting shoulder to the moved far arm."""
    out = img.copy()
    d = ImageDraw.Draw(out)
    d.line([p1, p2], fill=(47, 73, 50, 255), width=9)
    d.line([p1, p2], fill=(116, 156, 88, 255), width=6)
    d.line([(p1[0], p1[1] + 2), (p2[0], p2[1] + 2)],
           fill=(104, 142, 80, 255), width=2)
    return out


def swoosh(img, strength=1.0):
    """Claw arcs in front of the zombie (forward = +x, flip_h mirrors)."""
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    for r, a, w in [(16, 150, 2), (20, 90, 2)]:
        box = [41 - r, 29 - r, 41 + r, 29 + r]
        d.arc(box, start=-65, end=45,
              fill=(235, 255, 220, int(a * strength)), width=w)
    return out


def make_idle():
    up, lo = upper_lower(BASE)
    frames = [
        compose(up, lo, upper_dy=0, lean=0),
        compose(up, lo, upper_dy=1, lean=1),
        blink(compose(up, lo, upper_dy=1, lean=1)),
        compose(up, lo, upper_dy=0, lean=0),
    ]
    return frames


def make_attack():
    frames = []
    # 0: neutral, identical to idle frame 0 -> no pop entering attack.
    frames.append(BASE.copy())
    # 1: windup - lean back, far arm raised.
    body, arm = extract_arm(BRACE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=-1, upper_dy=-1, lean=-3)
    f = limb(f, (35, 26), (43, 20))
    f.alpha_composite(rotate_about(arm, -50), (-1, -4))
    frames.append(f)
    # 2: strike - lunge forward, arm swipes down, claw arcs.
    body, arm = extract_arm(BASE)
    up, lo = upper_lower(body)
    f = compose(up, lo, upper_dx=2, upper_dy=1, lean=5)
    f = limb(f, (41, 29), (50, 38))
    f.alpha_composite(rotate_about(arm, 30), (7, 5))
    frames.append(swoosh(f, 1.0))
    # 3: follow-through - arm low, arcs fading.
    f = compose(up, lo, upper_dx=1, upper_dy=2, lean=3)
    f = limb(f, (39, 29), (46, 41))
    f.alpha_composite(rotate_about(arm, 55), (5, 7))
    frames.append(swoosh(f, 0.45))
    # 4: recover, almost neutral again.
    f = compose(up, lo, upper_dx=0, upper_dy=1, lean=1)
    f = limb(f, (38, 28), (45, 33))
    f.alpha_composite(rotate_about(arm, 14), (1, 1))
    frames.append(f)
    return frames


CUBE_COLORS = [(116, 156, 88), (47, 73, 50), (37, 136, 129),
               (32, 47, 69), (104, 142, 80), (21, 22, 33)]


def cubes(img, count, seed, alpha=255, spread=1.0):
    out = img.copy()
    d = ImageDraw.Draw(out, "RGBA")
    rng = random.Random(seed)
    for _ in range(count):
        s = rng.choice([2, 3, 3, 4])
        x = 32 + rng.uniform(-20, 20) * spread
        y = 59 - rng.uniform(0, 12) * spread
        c = rng.choice(CUBE_COLORS)
        d.rectangle([x, y, x + s, y + s], fill=c + (alpha,))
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
    up, lo = upper_lower(BASE)
    hit = compose(up, lo, upper_dx=-1, upper_dy=0, lean=-3)
    frames = [
        hit,
        cubes(squash(BASE, 0.85, 1.04), 5, seed=1),
        cubes(squash(BASE, 0.62, 1.10), 9, seed=2),
        cubes(squash(BASE, 0.38, 1.18), 13, seed=3),
        cubes(Image.new("RGBA", (FW, FW), (0, 0, 0, 0)), 16, seed=4,
              alpha=170, spread=1.25),
    ]
    return frames


def sheet(frames):
    out = Image.new("RGBA", (FW * len(frames), FW), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * FW, 0))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", default="")
    args = ap.parse_args()
    sets = {"idle": make_idle(), "walk": [frame(i) for i in range(6)],
            "attack": make_attack(), "death": make_death()}
    for name in ("idle", "attack", "death"):
        path = os.path.join(ROOT, "sprites/zombie", f"zombie_{name}.png")
        sheet(sets[name]).save(path, optimize=True)
        print("wrote", path)
    if args.preview:
        S = 4
        out = Image.new("RGB", (6 * FW * S + 20,
                                len(sets) * (FW * S + 28) + 10), (90, 170, 80))
        d = ImageDraw.Draw(out)
        for r, (name, frames) in enumerate(sets.items()):
            y = 10 + r * (FW * S + 28)
            d.text((10, y), name, fill="white")
            for i, f in enumerate(frames):
                big = f.resize((FW * S, FW * S), Image.NEAREST)
                x = 10 + i * FW * S
                out.paste(big, (x, y + 24), big)
                d.rectangle([x, y + 24, x + FW * S - 1, y + 24 + FW * S - 1],
                            outline=(255, 255, 255))
        out.save(args.preview)
        print("preview", args.preview)


if __name__ == "__main__":
    main()
