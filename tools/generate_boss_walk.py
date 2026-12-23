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
for the other leg, with body bob and weight shift.

Quality pass (owner 2026-12-23 23:35: up close the first version
showed seams and flat, unfinished legs): the legs are now shaded
like the rest of the sprite instead of flat vector tubes --
cylindrical fabric shading with grain attached to the leg surface,
knee/hip creases, a stitched cuff over the boot, a textured pelvis
with waistband/seam/pockets covering the hip joints so there is no
cut line under the bat, and the boot itself is the original
generated boot cut out of frame 0 and re-posed (planted, toe-off,
swing), not a black slab. Trouser colours are sampled from the
current sheet so the cartoon palette survives. To re-run after
tweaking poses, first restore the original 4-frame sheets
(git checkout <rev-before-44d0662> -- sprites/zombie/boss_walk.png
sprites/winter/characters/boss_walk.png): extracting the upper
body/boot from an already re-posed sheet lets anti-aliased leg
pixels near the bat leak into it.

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
from collections import deque

import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SHEETS = [os.path.join(ROOT, "sprites", "zombie", "boss_walk.png"),
          os.path.join(ROOT, "sprites", "winter", "characters",
                       "boss_walk.png")]
SS = 3  # supersampling for smooth pixel-art edges
WAIST_Y = 90

INK = np.array([13, 17, 27], dtype=float)
EDGE = np.array([22, 30, 50], dtype=float)  # soft inner outline
PANTS_FRONT = np.array([54, 70, 108], dtype=float)
PANTS_BACK = np.array([37, 48, 78], dtype=float)
LEG_COLOURS = [(46, 62, 98), (66, 84, 122), (31, 42, 70),
               (44, 57, 88), (24, 24, 29), (58, 60, 68)]

HIP_FRONT = (68, 92)  # near leg, lighter trousers, drawn in front
HIP_BACK = (54, 92)   # far leg, darker trousers, drawn behind

# (front ankle, front knee bend, front heel lift,
#  back ankle, back knee bend, back heel lift, body dy, body dx)
# Ankles are where the boot meets the shin; a planted boot's sole
# sits ~5 px below the ankle (ground line y=123-124, as before).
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
                keep[y][x] = (warm or skin or teal) \
                    and (r, g, b) not in LEG_COLOURS
    grown = [row[:] for row in keep]
    for y in range(WAIST_Y, 128):
        for x in range(128):
            if keep[y][x]:
                for dy in range(-2, 3):
                    for dx in range(-2, 3):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < 128 and WAIST_Y <= ny < 128:
                            r, g, b, _a = px[nx, ny]
                            if (r, g, b) not in LEG_COLOURS:
                                grown[ny][nx] = True
    for y in range(WAIST_Y, 128):
        for x in range(128):
            if not grown[y][x]:
                px[x, y] = (0, 0, 0, 0)
    return img


def extract_boot(frame):
    """The original generated boot (front foot) cut out of frame 0:
    dark pixels in its corner, largest connected blob, holes
    filled. Re-posed per frame instead of drawing a flat shoe."""
    box = (60, 112, 88, 126)
    crop = frame.crop(box)
    px = crop.load()
    mask = [[px[x, y][3] > 40 and max(px[x, y][:3]) < 82
             for x in range(crop.width)] for y in range(crop.height)]
    seen = [[False] * crop.width for _ in range(crop.height)]
    best = []
    for sy in range(crop.height):
        for sx in range(crop.width):
            if not mask[sy][sx] or seen[sy][sx]:
                continue
            blob, queue = [], deque([(sx, sy)])
            seen[sy][sx] = True
            while queue:
                x, y = queue.popleft()
                blob.append((x, y))
                for nx, ny in [(x + 1, y), (x - 1, y), (x, y + 1),
                               (x, y - 1)]:
                    if 0 <= nx < crop.width and 0 <= ny < crop.height \
                            and mask[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        queue.append((nx, ny))
            if len(blob) > len(best):
                best = blob
    boot = Image.new("RGBA", crop.size, (0, 0, 0, 0))
    bp = boot.load()
    for x, y in best:
        bp[x, y] = px[x, y]
    # Fill interior holes (highlight pixels above the dark cut).
    filled = boot.copy()
    fp = filled.load()
    for y in range(crop.height):
        row = [x for x in range(crop.width) if bp[x, y][3] > 40]
        if len(row) > 4:
            for x in range(min(row), max(row) + 1):
                if fp[x, y][3] <= 40 and px[x, y][3] > 40 \
                        and max(px[x, y][:3]) < 130:
                    fp[x, y] = px[x, y]
    return filled.crop(filled.getchannel("A").getbbox())


def _hash_noise(a, b, seed):
    """Deterministic value noise in [-1, 1] from quantized coords,
    so fabric grain is attached to the leg surface (t, u) and does
    not swim between frames."""
    h = (a * 374761393 + b * 668265263 + seed * 974634211) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 32767.5 - 1.0


def _centreline(hip, knee, ankle):
    """Hip -> knee -> ankle with a calf bulge point, plus the
    radius profile (thigh muscle, knee, calf, cuff)."""
    calf = (knee[0] + (ankle[0] - knee[0]) * 0.38 - 1.6,
            knee[1] + (ankle[1] - knee[1]) * 0.38)
    # End the trouser leg above the boot: the round cap of the
    # distance field would otherwise swallow the whole boot.
    shin = math.hypot(ankle[0] - calf[0], ankle[1] - calf[1]) or 1.0
    ankle = (ankle[0] - (ankle[0] - calf[0]) / shin * 4.5,
             ankle[1] - (ankle[1] - calf[1]) / shin * 4.5)
    thigh = (hip[0] + (knee[0] - hip[0]) * 0.45,
             hip[1] + (knee[1] - hip[1]) * 0.45)
    pts = [hip, thigh, knee, calf, ankle]
    radii = [9.6, 9.0, 7.4, 7.2, 5.9]
    return pts, radii


def render_leg(hip, knee, ankle, base, seed):
    """One trouser leg as an RGBA array at SS resolution: distance
    field to the centreline gives the silhouette, cylindrical
    shading, fabric grain, creases, stitched cuff and outline."""
    size = 128 * SS
    yy, xx = np.mgrid[0:size, 0:size].astype(float)
    xx /= SS
    yy /= SS
    pts, radii = _centreline(hip, knee, ankle)
    # Cumulative length for t along the leg (0 hip .. 1 ankle).
    seg_len = [math.hypot(pts[i + 1][0] - pts[i][0],
                          pts[i + 1][1] - pts[i][1])
               for i in range(len(pts) - 1)]
    total = sum(seg_len)
    best_d = np.full(xx.shape, 1e9)
    best_u = np.zeros(xx.shape)   # signed across-leg coord, + = front
    best_t = np.zeros(xx.shape)
    best_r = np.zeros(xx.shape)
    walked = 0.0
    for i in range(len(pts) - 1):
        ax, ay = pts[i]
        bx, by = pts[i + 1]
        vx, vy = bx - ax, by - ay
        length2 = vx * vx + vy * vy
        s = np.clip(((xx - ax) * vx + (yy - ay) * vy) / length2, 0, 1)
        cx, cy = ax + s * vx, ay + s * vy
        d = np.hypot(xx - cx, yy - cy)
        radius = radii[i] + (radii[i + 1] - radii[i]) * s
        # Signed side: + when the pixel is on the facing (+x) side.
        cross = vx * (yy - ay) - vy * (xx - ax)
        u = -cross / (math.sqrt(length2) * radius)
        closer = d - radius < best_d - best_r
        best_d = np.where(closer, d, best_d)
        best_u = np.where(closer, u, best_u)
        best_r = np.where(closer, radius, best_r)
        best_t = np.where(closer, (walked + s * seg_len[i]) / total,
                          best_t)
        walked += seg_len[i]
    u = np.clip(best_u, -1.3, 1.3)
    t = best_t
    # Cylindrical shading: bright core toward the front, dark rim
    # at both edges, extra shadow on the back edge.
    light = 0.62 + 0.52 * np.sqrt(np.clip(1 - u * u, 0, 1))
    light += 0.10 * np.exp(-((u - 0.55) / 0.30) ** 2)   # front sheen
    light -= 0.16 * np.exp(-((u + 0.92) / 0.22) ** 2)   # back rim
    # Fabric grain attached to the surface + woven streaks.
    qa = np.round(t * 34).astype(np.int64)
    qb = np.round(u * 7).astype(np.int64)
    grain = np.vectorize(lambda a, b: _hash_noise(int(a), int(b), seed),
                         otypes=[float])(qa, qb)
    light *= 1 + 0.09 * grain
    light *= 1 + 0.045 * np.sin(u * 22 + t * 6)
    # Creases: behind the knee, diagonal hip fold, ankle bunching.
    light *= 1 - 0.20 * np.exp(-((t - 0.52) / 0.035) ** 2) \
        * np.clip(-u, 0, 1)
    light *= 1 - 0.13 * np.exp(-((t - 0.10 - 0.05 * u) / 0.030) ** 2)
    light *= 1 - 0.10 * np.exp(-((t - 0.86) / 0.025) ** 2)
    # Diagonal fabric folds running off the knee and hip.
    light *= 1 - 0.16 * np.exp(-((t - 0.34 - 0.16 * u) / 0.022) ** 2)
    light *= 1 - 0.13 * np.exp(-((t - 0.68 + 0.12 * u) / 0.020) ** 2)
    light *= 1 + 0.10 * np.exp(-((t - 0.40 - 0.16 * u) / 0.018) ** 2)
    # Muscle hint: thigh front bulge highlight, calf shadow.
    light += 0.07 * np.exp(-((t - 0.22) / 0.13) ** 2) \
        * np.exp(-((u - 0.25) / 0.45) ** 2)
    # Cuff band above the boot, darker, with a stitch line.
    cuff = t > 0.905
    light = np.where(cuff, light * 0.78, light)
    stitch = np.abs(t - 0.905) < 0.008
    light = np.where(stitch & (np.sin(u * 26) > 0), light * 1.18, light)
    # Side seam stitching along the front edge.
    seam = np.abs(u - 0.84) < 0.045
    light = np.where(seam & (np.sin(t * 130) > 0.2), light * 1.22, light)
    rgb = base[None, None, :] * light[:, :, None]
    # Soft inner edge, then ink outline.
    edge = (best_d > best_r - 0.85) & (best_d <= best_r)
    rgb = np.where(edge[:, :, None],
                   rgb * 0.45 + EDGE[None, None, :] * 0.55, rgb)
    outline = (best_d > best_r) & (best_d <= best_r + 1.45)
    rgb = np.where(outline[:, :, None], INK[None, None, :], rgb)
    alpha = np.where(best_d <= best_r + 1.45, 255, 0).astype(np.uint8)
    out = np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha])
    return Image.fromarray(out, "RGBA").resize((128, 128), Image.LANCZOS)


def render_pelvis(dx, dy):
    """Trouser seat/waistband covering the hip joints: textured,
    with waistband stitching, centre seam, pocket arcs and crotch
    shadow, so legs emerge from the pelvis with no cut seam."""
    size = 128 * SS
    yy, xx = np.mgrid[0:size, 0:size].astype(float)
    xx = xx / SS - dx
    yy = yy / SS - dy
    # Pelvis silhouette: waist 43..81 at y=83, sides taper to the
    # crotch point (62, 103).
    cx = 62.0
    half = np.where(yy < 94, 15.0 - (yy - 85) * 0.06,
                    14.5 - (yy - 94) * 1.35)
    inside = (yy >= 85) & (yy <= 103) & (np.abs(xx - cx) <= half)
    edge_d = half - np.abs(xx - cx)
    u = np.clip((xx - cx) / 19.0, -1, 1)
    light = 0.70 + 0.42 * np.sqrt(np.clip(1 - u * u, 0, 1))
    light -= 0.20 * np.clip((yy - 94) / 9, 0, 1)      # under-shadow
    light -= 0.25 * np.exp(-((xx - cx) / 5.0) ** 2) \
        * np.clip((yy - 95) / 8, 0, 1)                # crotch shadow
    qa = np.round(yy * 1.4).astype(np.int64)
    qb = np.round(xx * 0.55).astype(np.int64)
    grain = np.vectorize(lambda a, b: _hash_noise(int(a), int(b), 7),
                         otypes=[float])(qa, qb)
    light *= 1 + 0.05 * grain
    # Waistband + stitching, centre seam, pocket arcs.
    band = yy < 88.5
    light = np.where(band, light * 0.80, light)
    stitch = np.abs(yy - 88.5) < 0.45
    light = np.where(stitch & (np.sin(xx * 2.6) > 0), light * 1.4, light)
    seam = np.abs(xx - cx) < 0.55
    light = np.where(seam & (yy > 88.5), light * 0.72, light)
    for px in (47.5, 76.5):
        arc = np.abs(np.hypot(xx - px, (yy - 86) * 1.5) - 7.5) < 0.6
        light = np.where(arc & (yy > 87), light * 0.75, light)
    rgb = PANTS_FRONT[None, None, :] * light[:, :, None] * 0.96
    edge = inside & (edge_d < 0.85)
    rgb = np.where(edge[:, :, None],
                   rgb * 0.45 + EDGE[None, None, :] * 0.55, rgb)
    outline = (~inside) & (yy >= 84) & (yy <= 104) \
        & (np.abs(xx - cx) <= half + 1.45) & (edge_d > -1.45)
    rgb = np.where(outline[:, :, None], INK[None, None, :], rgb)
    alpha = np.where(inside | outline, 255, 0).astype(np.uint8)
    out = np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), alpha])
    return Image.fromarray(out, "RGBA").resize((128, 128), Image.LANCZOS)


def place_boot(boot, ankle, heel_up, tint):
    """Original boot re-posed at the ankle: flat when planted,
    rolled onto the toe for push-off, toe-down in swing."""
    img = boot.resize((round(boot.width * 1.18),
                       round(boot.height * 1.18)), Image.LANCZOS)
    if tint != 1.0:
        arr = np.asarray(img).astype(float)
        arr[:, :, :3] *= tint
        img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8),
                              "RGBA")
    if heel_up >= 2.0:
        angle = -18.0   # heel kicked up, toe still on the ground
    elif ankle[1] < 114:
        angle = 10.0    # swinging / reaching, toe points down
    else:
        angle = 0.0
    if angle:
        img = img.rotate(angle, resample=Image.BICUBIC, expand=True)
    # Anchor: boot top-centre sits just under the cuff, toe forward.
    x = round(ankle[0] + 1 - img.width / 2)
    # Planted sole lands at ankle+5 (ground line); the cuff covers
    # the boot top. Swing/toe-off boots hang a little higher.
    y = round(ankle[1] - 6) if angle == 0 else round(ankle[1] - 5)
    layer = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    layer.alpha_composite(img, (x, y))
    return layer


def knee_for(hip, ankle, bend):
    return ((hip[0] + ankle[0]) / 2 + bend,
            (hip[1] + ankle[1]) / 2 - 1)


def make_frames(sheet_path):
    sheet = Image.open(sheet_path).convert("RGBA")
    first = sheet.crop((0, 0, 128, 128))
    upper = upper_body(first)
    boot = extract_boot(first)
    frames = []
    for fa, fb, fh, ba, bb, bh, dy, dx in POSES:
        hip_f = (HIP_FRONT[0] + dx, HIP_FRONT[1] + dy)
        hip_b = (HIP_BACK[0] + dx, HIP_BACK[1] + dy)
        frame = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        # Far leg (boot first, cuff over it), then near leg.
        frame.alpha_composite(place_boot(boot, ba, bh, 0.76))
        frame.alpha_composite(render_leg(
            hip_b, knee_for(hip_b, ba, bb), ba, PANTS_BACK, seed=3))
        frame.alpha_composite(place_boot(boot, fa, fh, 1.0))
        frame.alpha_composite(render_leg(
            hip_f, knee_for(hip_f, fa, fb), fa, PANTS_FRONT, seed=5))
        # Pelvis over the hip joints, then the approved upper body
        # (bat and fists pass in front of the waistband).
        frame.alpha_composite(render_pelvis(dx, dy))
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
