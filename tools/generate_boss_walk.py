#!/usr/bin/env python3
"""Re-pose the zombie boss walk cycle so the legs actually step.

The Creative Studio sheet (tools/boss_sheet_source.jpg, sliced by
tools/generate_boss_sprites.py) gave four walk frames in almost the
same crossed-stride pose, so in game the boss glided with frozen
legs (owner playtest video 2026-12-23: "зомби босс не двигает
нормально ногами"). This script keeps the approved upper body --
head, torso, arms, bat, backpack -- from frame 0 of the current
sprites/zombie/boss_walk.png, removes the trousers/shoes below the
waist, and draws a real 8-frame lumbering cycle underneath:
contact -> recoil -> passing (knee lifted) -> push-off, mirrored
for the other leg, with body bob and weight shift. Trouser/boot
colours are sampled from the current sheet so the cartoon palette
survives. To re-run after tweaking poses, first restore the
original 4-frame sheets (git checkout -- sprites/zombie/boss_walk.png
sprites/winter/characters/boss_walk.png): extracting the upper
body from an already re-posed sheet lets anti-aliased leg pixels
near the bat leak into it.

Both the summer sheet and the winter sheet (Santa hat painted in)
are re-posed the same way, each from its own frame 0 -- do NOT
regenerate the winter sheet with
tools/generate_winter_character_sprites.py for this, that would
revert the cartoon-palette recolour applied to the winter sheets
after they were generated.

    python3 tools/generate_boss_walk.py

Outputs sprites/zombie/boss_walk.png and
sprites/winter/characters/boss_walk.png (8 x 128 px each) and a
preview strip + GIF in /tmp.
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SHEETS = [os.path.join(ROOT, "sprites", "zombie", "boss_walk.png"),
          os.path.join(ROOT, "sprites", "winter", "characters",
                       "boss_walk.png")]
SS = 4  # supersampling for smooth pixel-art edges
WAIST_Y = 90

INK = (13, 17, 27, 255)
PANTS_FRONT = (46, 62, 98, 255)
PANTS_FRONT_LT = (66, 84, 122, 255)
PANTS_BACK = (31, 42, 70, 255)
PANTS_BACK_LT = (44, 57, 88, 255)
SHOE = (24, 24, 29, 255)
SHOE_LT = (58, 60, 68, 255)

HIP_FRONT = (68, 92)  # near leg, lighter trousers, drawn in front
HIP_BACK = (54, 92)   # far leg, darker trousers, drawn behind

# (front ankle, front knee bend, front heel lift,
#  back ankle, back knee bend, back heel lift, body dy, body dx)
# Ankles are where the boot meets the shin; a planted boot's sole
# sits ~4 px below the ankle (ground line y=122-123, as before).
POSES = [
    ((86, 118), 3.0, 0.0, (40, 116), 1.0, 3.0, 0, 0),    # contact, near fwd
    ((82, 119), 5.0, 0.0, (46, 112), 6.0, 2.0, 1, 0),    # recoil, far lifts
    ((66, 119), 4.0, 0.0, (56, 108), 9.0, 1.0, 0, -1),   # passing, far swings
    ((54, 118), 2.0, 2.0, (74, 112), 5.0, 0.0, -1, -1),  # push-off, far reaches
    ((40, 116), 1.0, 3.0, (86, 118), 3.0, 0.0, 0, 0),    # contact, far fwd
    ((46, 112), 6.0, 2.0, (82, 119), 5.0, 0.0, 1, 0),    # recoil, near lifts
    ((56, 108), 9.0, 1.0, (66, 119), 4.0, 0.0, 0, -1),   # passing, near swings
    ((74, 112), 5.0, 0.0, (54, 118), 2.0, 2.0, -1, -1),  # push-off, near reaches
]


def upper_body(frame):
    """Frame with trousers/shoes below the waist removed. The bat,
    fists and backpack (warm brown / green skin / teal shirt hem)
    stay, dilated by 2 px so their dark outlines survive."""
    img = frame.copy()
    px = img.load()
    keep = [[False] * 128 for _ in range(128)]
    for y in range(128):
        for x in range(128):
            r, g, b, a = px[x, y]
            if a < 40:
                continue
            if y < WAIST_Y:
                keep[y][x] = True
            else:
                warm = r > g + 18 and g > b + 6    # bat / backpack
                skin = g > r + 8 and g > b + 18    # arms / fists
                teal = g > r + 25 and b > r + 10   # shirt hem
                # Never keep the re-posed legs' own colours, so
                # rerunning on an already re-posed sheet is stable.
                leg = (r, g, b) in [(c[0], c[1], c[2]) for c in
                                    (PANTS_FRONT, PANTS_FRONT_LT,
                                     PANTS_BACK, PANTS_BACK_LT,
                                     SHOE, SHOE_LT)]
                keep[y][x] = (warm or skin or teal) and not leg
    leg_colours = [(c[0], c[1], c[2]) for c in
                   (PANTS_FRONT, PANTS_FRONT_LT, PANTS_BACK,
                    PANTS_BACK_LT, SHOE, SHOE_LT)]
    grown = [row[:] for row in keep]
    for y in range(WAIST_Y, 128):
        for x in range(128):
            if keep[y][x]:
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < 128 and WAIST_Y <= ny < 128:
                            r, g, b, _a = px[nx, ny]
                            if (r, g, b) not in leg_colours:
                                grown[ny][nx] = True
    for y in range(WAIST_Y, 128):
        for x in range(128):
            if not grown[y][x]:
                px[x, y] = (0, 0, 0, 0)
    return img


def _segment(d, p, q, wp, wq, col):
    ang = math.atan2(q[1] - p[1], q[0] - p[0]) + math.pi / 2
    ux, uy = math.cos(ang), math.sin(ang)
    pts = [(p[0] + ux * wp / 2, p[1] + uy * wp / 2),
           (q[0] + ux * wq / 2, q[1] + uy * wq / 2),
           (q[0] - ux * wq / 2, q[1] - uy * wq / 2),
           (p[0] - ux * wp / 2, p[1] - uy * wp / 2)]
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=col)


def _joint(d, p, w, col):
    d.ellipse([(p[0] - w / 2) * SS, (p[1] - w / 2) * SS,
               (p[0] + w / 2) * SS, (p[1] + w / 2) * SS], fill=col)


def limb(d, hip, knee, ankle, fill, light):
    """Chunky two-segment trouser leg with ink outline and a
    highlight stripe along the front edge."""
    w_hip, w_knee, w_ankle = 18, 15, 12
    for p, q, wp, wq in [(hip, knee, w_hip, w_knee),
                         (knee, ankle, w_knee, w_ankle)]:
        _segment(d, p, q, wp + 3.4, wq + 3.4, INK)
    _joint(d, knee, w_knee + 3.4, INK)
    for p, q, wp, wq in [(hip, knee, w_hip, w_knee),
                         (knee, ankle, w_knee, w_ankle)]:
        _segment(d, p, q, wp, wq, fill)
    _joint(d, knee, w_knee, fill)
    for p, q, wp, wq in [(hip, knee, w_hip, w_knee),
                         (knee, ankle, w_knee, w_ankle)]:
        ang = math.atan2(q[1] - p[1], q[0] - p[0]) + math.pi / 2
        ux, uy = math.cos(ang), math.sin(ang)
        s = 1 if ux > 0 else -1  # front edge faces the facing dir (+x)
        pts = [(p[0] + s * ux * (wp / 2 - 1.6),
                p[1] + s * uy * (wp / 2 - 1.6)),
               (q[0] + s * ux * (wq / 2 - 1.6),
                q[1] + s * uy * (wq / 2 - 1.6))]
        d.line([(x * SS, y * SS) for x, y in pts], fill=light,
               width=int(2.2 * SS))


def shoe(d, ankle, heel_up=0.0):
    """Boot at the ankle, toe in the facing direction (+x, flipped
    by the sprite when walking left); heel_up rolls it onto the toe
    for push-off / swing frames."""
    ax, ay = ankle
    pts = [(ax - 6, ay - 3 - heel_up), (ax + 3, ay - 4),
           (ax + 9, ay - 1.5), (ax + 10, ay + 2.5),
           (ax + 8, ay + 4), (ax - 6, ay + 4 - heel_up * 0.6)]
    d.polygon([(x * SS, y * SS) for x, y in pts], fill=INK)
    inner = [(x + (0.8 if x < ax else -0.8),
              y + (0.8 if y < ay else -0.8)) for x, y in pts]
    d.polygon([(x * SS, y * SS) for x, y in inner], fill=SHOE)
    d.line([((ax - 3) * SS, (ay - 2.2) * SS),
            ((ax + 5) * SS, (ay - 1.6) * SS)],
           fill=SHOE_LT, width=int(1.6 * SS))


def knee_for(hip, ankle, bend):
    return ((hip[0] + ankle[0]) / 2 + bend,
            (hip[1] + ankle[1]) / 2 - 1)


def make_frames(sheet_path):
    sheet = Image.open(sheet_path).convert("RGBA")
    upper = upper_body(sheet.crop((0, 0, 128, 128)))
    frames = []
    for fa, fb, fh, ba, bb, bh, dy, dx in POSES:
        legs = Image.new("RGBA", (128 * SS, 128 * SS), (0, 0, 0, 0))
        d = ImageDraw.Draw(legs)
        hip_f = (HIP_FRONT[0] + dx, HIP_FRONT[1] + dy)
        hip_b = (HIP_BACK[0] + dx, HIP_BACK[1] + dy)
        limb(d, hip_b, knee_for(hip_b, ba, bb), ba,
             PANTS_BACK, PANTS_BACK_LT)
        shoe(d, ba, heel_up=bh)
        limb(d, hip_f, knee_for(hip_f, fa, fb), fa,
             PANTS_FRONT, PANTS_FRONT_LT)
        shoe(d, fa, heel_up=fh)
        frame = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        frame.alpha_composite(legs.resize((128, 128), Image.LANCZOS))
        shifted = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        shifted.alpha_composite(upper, (dx, dy))
        frame.alpha_composite(shifted)
        frames.append(frame)
    return frames


def main():
    frames = None
    for sheet_path in SHEETS:
        frames = make_frames(sheet_path)
        out = Image.new("RGBA", (128 * len(frames), 128), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            out.alpha_composite(f, (i * 128, 0))
        out.save(sheet_path, optimize=True)
        print("saved", sheet_path, out.size)
    strip = Image.new("RGB", (128 * len(frames) * 2, 256),
                      (222, 192, 146))
    gif = []
    for i, f in enumerate(frames):
        big = f.resize((256, 256), Image.NEAREST)
        strip.paste(big, (i * 256, 0), big)
        bg = Image.new("RGBA", (128, 128), (222, 192, 146, 255))
        bg.alpha_composite(f)
        gif.append(bg.convert("RGB").resize((384, 384), Image.NEAREST))
    strip.save("/tmp/boss_walk_strip.png")
    gif[0].save("/tmp/boss_walk.gif", save_all=True,
                append_images=gif[1:], duration=125, loop=0)
    print("preview /tmp/boss_walk_strip.png /tmp/boss_walk.gif")


if __name__ == "__main__":
    main()
