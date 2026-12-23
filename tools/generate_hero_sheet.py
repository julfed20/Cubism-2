#!/usr/bin/env python3
"""Generate sprites/hero_sheet.png: frame-by-frame hero animation atlas.

Layout (frame 96x96, 8 columns x 3 rows):
  row 0: idle  — 4 breathing frames (cols 0-3)
  row 1: walk  — 8-frame cycle (contact / down / passing / up, mirrored)
  row 2: dash  — 2 lunge poses (cols 0-1)

Drawn with vector shapes at 4x supersampling so every frame shares the
exact palette, outline weight and proportions (a generated atlas drifts
between frames). The character keeps the original identity: teal helmet
with lamp, orange jacket with teal stripes, yellow chest core, blue
pants, dark boots. Front view on purpose: the body flips toward the aim
while movement can go any direction, so a 3/4 view would often face the
wrong way; the step reads from knee lift, boot height and arm swing.

Run: python3 tools/generate_hero_sheet.py [--preview /tmp/hero_preview.png]
"""
import argparse
from PIL import Image, ImageDraw

SS = 4                 # supersampling factor
FW = FH = 96           # frame size
COLS, ROWS = 8, 3

OUTLINE = (20, 33, 58, 255)
TEAL = (62, 142, 138, 255)
TEAL_DARK = (44, 104, 102, 255)
TEAL_LIGHT = (110, 184, 176, 255)
ORANGE = (224, 123, 69, 255)
ORANGE_DARK = (186, 96, 52, 255)
SKIN = (255, 217, 176, 255)
SKIN_SHADE = (240, 190, 145, 255)
PANTS = (62, 95, 143, 255)
PANTS_DARK = (44, 70, 112, 255)
BOOT = (27, 36, 54, 255)
YELLOW = (255, 216, 61, 255)
BROWN = (110, 72, 40, 255)


def S(v):
    return v * SS


def capsule(d, p1, p2, width, fill, outline=OUTLINE, outline_w=2.6):
    """Thick limb segment with a dark outline."""
    d.line([S(p1[0]), S(p1[1]), S(p2[0]), S(p2[1])],
           fill=outline, width=int(S(width + outline_w * 2)))
    for p in (p1, p2):
        r = (width / 2 + outline_w) * SS
        d.ellipse([S(p[0]) - r, S(p[1]) - r, S(p[0]) + r, S(p[1]) + r], fill=outline)
    d.line([S(p1[0]), S(p1[1]), S(p2[0]), S(p2[1])],
           fill=fill, width=int(S(width)))
    for p in (p1, p2):
        r = width / 2 * SS
        d.ellipse([S(p[0]) - r, S(p[1]) - r, S(p[0]) + r, S(p[1]) + r], fill=fill)


def ellipse(d, cx, cy, w, h, fill, outline=None, outline_w=2.6):
    box = [S(cx - w / 2), S(cy - h / 2), S(cx + w / 2), S(cy + h / 2)]
    d.ellipse(box, fill=fill, outline=outline,
              width=int(S(outline_w)) if outline else 1)


def rrect(d, x0, y0, x1, y1, radius, fill, outline=None, outline_w=2.6):
    d.rounded_rectangle([S(x0), S(y0), S(x1), S(y1)], radius=S(radius),
                        fill=fill, outline=outline,
                        width=int(S(outline_w)) if outline else 1)


def draw_leg(d, hip, foot_dx, lift, knee_dx, knee_lift, shade):
    foot = (48 + foot_dx, 88 - lift)
    knee = ((hip[0] + foot[0]) / 2 + knee_dx, (hip[1] + foot[1]) / 2 - knee_lift)
    pants = PANTS_DARK if shade else PANTS
    capsule(d, hip, knee, 12.5, pants)
    capsule(d, knee, (foot[0], foot[1] - 3), 10.5, pants)
    # Boot: chunky, toe pointing slightly outward; heel rises with lift.
    toe = 3.5 if foot_dx >= 0 else -3.5
    rrect(d, foot[0] - 7.5 + min(toe, 0), foot[1] - 5.5,
          foot[0] + 7.5 + max(toe, 0), foot[1] + 3.5, 3.5, BOOT, OUTLINE, 2.2)
    d.line([S(foot[0] - 6 + min(toe, 0)), S(foot[1] + 1.2),
            S(foot[0] + 6 + max(toe, 0)), S(foot[1] + 1.2)],
           fill=(70, 90, 120, 255), width=int(S(1.6)))


def draw_arm(d, shoulder, side, swing, breath=0.0):
    """swing: +1 swung forward (hand up/inward), -1 back (hand down/out)."""
    elbow = (shoulder[0] + side * (6.5 + breath), shoulder[1] + 9.0 - swing * 1.2)
    hand = (elbow[0] + side * (2.0 - swing * 3.5), elbow[1] + 8.5 - swing * 3.8)
    capsule(d, shoulder, elbow, 11.5, ORANGE)
    capsule(d, elbow, hand, 9.5, ORANGE_DARK if swing < -0.4 else ORANGE)
    # Teal cuff + hand.
    ellipse(d, hand[0], hand[1] - 2.5, 10, 7, TEAL, OUTLINE, 2.0)
    ellipse(d, hand[0], hand[1] + 1.5, 9.5, 9.5, SKIN, OUTLINE, 2.2)


def draw_hero(pose):
    img = Image.new("RGBA", (FW * SS, FH * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    hip_y = pose.get("hip_y", 0.0)
    sway = pose.get("sway", 0.0)
    torso_dx = pose.get("torso_dx", sway * 0.6)
    tilt = pose.get("tilt", 0.0)          # shoulder tilt, + = left down
    breath = pose.get("breath", 0.0)
    head_dx = pose.get("head_dx", sway * 0.35)
    head_dy = pose.get("head_dy", hip_y * 0.55 - breath * 1.2)
    cx = 48 + sway

    # Ground shadow (soft, baked like the original sprite).
    shadow_w = pose.get("shadow_w", 52)
    ellipse(d, 48, 89.5, shadow_w, 9, (10, 25, 15, 95))

    hip_c = (cx, 63 + hip_y)
    # Far leg first so the planted leg overlaps it.
    legs = [("L", -1), ("R", 1)]
    far = pose.get("far", "R")
    for name, side in sorted(legs, key=lambda t: t[0] != far):
        foot_dx, lift, knee_dx, knee_lift = pose["leg" + name]
        draw_leg(d, (cx + side * 8, hip_c[1]), foot_dx + sway * 0.4,
                 lift, knee_dx, knee_lift, shade=(name == far))

    # Torso: orange jacket, slight trapezoid, shoulders tilt with the step.
    tx = 48 + torso_dx
    top_y = 41 + hip_y * 0.7 - breath * 0.8
    bot_y = 66 + hip_y
    half_top = 19.5 + breath * 0.8
    half_bot = 21.5
    poly = [(tx - half_top, top_y + tilt), (tx + half_top, top_y - tilt),
            (tx + half_bot, bot_y), (tx - half_bot, bot_y)]
    d.polygon([(S(x), S(y)) for x, y in poly], fill=ORANGE)
    d.line([(S(x), S(y)) for x, y in poly + [poly[0]]],
           fill=OUTLINE, width=int(S(2.8)), joint="curve")
    # Teal chest stripes following the torso.
    for off in (-11.5, 6.5):
        stripe = [(tx + off, top_y + 3 - tilt * (off / 12)),
                  (tx + off + 5.5, top_y + 3 - tilt * ((off + 5.5) / 12)),
                  (tx + off + 6.5, bot_y - 4), (tx + off + 1, bot_y - 4)]
        d.polygon([(S(x), S(y)) for x, y in stripe], fill=TEAL)
    # Zipper + collar.
    d.line([S(tx), S(top_y + 2), S(tx), S(bot_y - 4)],
           fill=ORANGE_DARK, width=int(S(2.2)))
    rrect(d, tx - 9, top_y - 2.5, tx + 9, top_y + 3, 2.5, TEAL_DARK, OUTLINE, 2.0)
    # Belt + buckle.
    rrect(d, tx - half_bot + 1, bot_y - 5, tx + half_bot - 1, bot_y + 0.5,
          2, BROWN, OUTLINE, 2.0)
    rrect(d, tx - 4.5, bot_y - 4.6, tx + 4.5, bot_y + 0.2, 1.5, YELLOW, OUTLINE, 1.8)
    # Glowing chest core.
    core_y = 53 + hip_y * 0.7 - breath * 0.5
    ellipse(d, tx, core_y, 13.5, 13.5, YELLOW, OUTLINE, 2.4)
    ellipse(d, tx - 1.5, core_y - 1.5, 5, 5, (255, 246, 190, 255))

    # Arms (back arm first).
    arm_l, arm_r = pose["armL"], pose["armR"]
    order = [(-1, arm_l, tilt), (1, arm_r, -tilt)]
    order.sort(key=lambda t: t[1])  # most-back arm drawn first
    for side, swing, sh_tilt in order:
        shoulder = (tx + side * (half_top - 1), top_y + 4 + sh_tilt)
        draw_arm(d, shoulder, side, swing, breath)

    # Head.
    hx, hy = 48 + head_dx, 31.5 + head_dy
    ellipse(d, hx - 17, hy + 2, 7, 9, SKIN_SHADE, OUTLINE, 2.0)   # ears
    ellipse(d, hx + 17, hy + 2, 7, 9, SKIN_SHADE, OUTLINE, 2.0)
    rrect(d, hx - 16.5, hy - 9, hx + 16.5, hy + 12, 8, SKIN, OUTLINE, 2.6)
    blink = pose.get("blink", 0.0)
    for side in (-1, 1):
        ex = hx + side * 7
        if blink > 0.5:
            d.line([S(ex - 2.6), S(hy + 2), S(ex + 2.6), S(hy + 2)],
                   fill=OUTLINE, width=int(S(2.2)))
        else:
            rrect(d, ex - 2.3, hy - 0.5, ex + 2.3, hy + 5, 2, OUTLINE)
            ellipse(d, ex + 0.8, hy + 1.2, 1.8, 1.8, (255, 255, 255, 255))
        # Cheek blush.
        ellipse(d, hx + side * 12, hy + 6.5, 6, 3.6, (255, 150, 130, 110))
    # Mouth: small determined smile.
    d.arc([S(hx - 3.5), S(hy + 4.5), S(hx + 3.5), S(hy + 9.5)],
          start=15, end=165, fill=(150, 85, 60, 255), width=int(S(1.8)))

    # Helmet dome + brim + lamp.
    dome = [S(hx - 22), S(hy - 30), S(hx + 22), S(hy + 6)]
    d.pieslice(dome, start=180, end=360, fill=TEAL, outline=OUTLINE,
               width=int(S(2.8)))
    d.arc([S(hx - 17), S(hy - 27), S(hx + 4), S(hy + 1)],
          start=195, end=295, fill=TEAL_LIGHT, width=int(S(3.2)))
    # Centre ridge stripe over the dome.
    d.line([S(hx), S(hy - 29.5), S(hx), S(hy - 12)],
           fill=TEAL_DARK, width=int(S(4.5)))
    rrect(d, hx - 23.5, hy - 12.5, hx + 23.5, hy - 6, 3.2,
          TEAL_DARK, OUTLINE, 2.4)
    ellipse(d, hx, hy - 22.5, 12.5, 12.5, YELLOW, OUTLINE, 2.4)  # lamp
    ellipse(d, hx - 1.6, hy - 24.2, 4.5, 4.5, (255, 250, 210, 255))

    return img.resize((FW, FH), Image.LANCZOS)


def mirror(pose):
    p = dict(pose)
    p["legL"], p["legR"] = pose["legR"], pose["legL"]
    # Foot/knee x offsets are absolute from centre: negate them.
    for key in ("legL", "legR"):
        fx, lift, kx, kl = p[key]
        p[key] = (-fx, lift, -kx, kl)
    p["armL"], p["armR"] = pose["armR"], pose["armL"]
    p["sway"] = -pose.get("sway", 0.0)
    p["tilt"] = -pose.get("tilt", 0.0)
    p["far"] = "L" if pose.get("far", "R") == "R" else "R"
    if "torso_dx" in pose:
        p["torso_dx"] = -pose["torso_dx"]
    if "head_dx" in pose:
        p["head_dx"] = -pose["head_dx"]
    return p


# Walk half-cycle (left leg planted first); frames 4-7 are the mirror.
# leg = (foot_dx from centre, foot lift, knee_dx, knee lift)
WALK_HALF = [
    # contact: left planted, right toe-off, arms at full opposite swing
    dict(hip_y=1.0, sway=-1.6, tilt=1.6, far="R",
         legL=(-12, 0, -2.5, 1.5), legR=(12, 3.5, 3.0, 4.5),
         armL=-1.0, armR=1.0),
    # down: weight on left, right leg swings through low
    dict(hip_y=2.2, sway=-2.2, tilt=1.0, far="R",
         legL=(-11, 0, -1.5, 1.0), legR=(9.5, 7.5, 5.5, 8.5),
         armL=-0.55, armR=0.55),
    # passing: right knee lifted high beside the support leg
    dict(hip_y=0.2, sway=-1.2, tilt=0.2, far="R",
         legL=(-10, 0, -0.5, 0.5), legR=(6.5, 12.5, 7.0, 13.0),
         armL=-0.15, armR=0.15),
    # up: right leg reaches for contact, left heel rises, body highest
    dict(hip_y=-1.8, sway=0.2, tilt=-0.9, far="L",
         legL=(-11, 2.5, -2.0, 3.5), legR=(12, 6.0, 3.5, 7.0),
         armL=0.55, armR=-0.55),
]

IDLE = [
    dict(breath=b, blink=1.0 if i == 2 else 0.0, far="R",
         legL=(-11, 0, -1.5, 1.0), legR=(11, 0, 1.5, 1.0),
         armL=0.05, armR=0.05)
    for i, b in enumerate([0.0, 0.55, 1.0, 0.55])
]

DASH = [
    # Wide low lunge, arms thrown back.
    dict(hip_y=4.5, sway=0.0, tilt=0.0, far="R", shadow_w=62,
         legL=(-18, 0, -6.0, 3.0), legR=(18, 2.0, 6.0, 5.0),
         armL=-1.15, armR=-1.15, head_dy=3.0),
    # Tucked airborne beat between ghost trails.
    dict(hip_y=2.0, sway=0.0, tilt=0.0, far="R", shadow_w=44,
         legL=(-8, 7.0, -5.0, 8.0), legR=(10, 9.0, 5.0, 10.0),
         armL=-1.3, armR=-1.3, head_dy=1.5),
]


def build_sheet():
    sheet = Image.new("RGBA", (FW * COLS, FH * ROWS), (0, 0, 0, 0))
    walk = WALK_HALF + [mirror(p) for p in WALK_HALF]
    for col, pose in enumerate(IDLE):
        sheet.alpha_composite(draw_hero(pose), (col * FW, 0))
    for col, pose in enumerate(walk):
        sheet.alpha_composite(draw_hero(pose), (col * FW, FH))
    for col, pose in enumerate(DASH):
        sheet.alpha_composite(draw_hero(pose), (col * FW, FH * 2))
    return sheet


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="sprites/hero_sheet.png")
    ap.add_argument("--preview", default="")
    args = ap.parse_args()
    sheet = build_sheet()
    sheet.save(args.out, optimize=True)
    print("wrote", args.out, sheet.size)
    if args.preview:
        scale = 3
        bg = Image.new("RGBA", (sheet.width * scale, sheet.height * scale),
                       (74, 128, 62, 255))
        bg.alpha_composite(sheet.resize(bg.size, Image.NEAREST))
        bg.save(args.preview)
        print("preview", args.preview, bg.size)


if __name__ == "__main__":
    main()
