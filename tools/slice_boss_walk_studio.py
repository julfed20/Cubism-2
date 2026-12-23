#!/usr/bin/env python3
"""Slice the Creative Studio boss sheets into the game sheets.

The owner asked (2026-12-23 23:44) to fully regenerate the boss
through Creative Studio instead of code-drawn legs. Generated in
conversation 99e75ef9 with the image_edit skill, after several
iterations (near-identical leg poses, clipped heads/boots and
repeated rows were rejected):

- tools/boss_walk_studio_source.jpg -- 4x2 walk cycle, 8 frames
  with wide stride / lift / high-knee / reach leg poses.
- tools/boss_idle_throw_studio_source.jpg -- 4x2: idle row (bat
  on shoulder, breathing) + stone-throw row.
- tools/boss_actions_studio_source.jpg -- 4x2 bat attack, both
  rows the same sequence; the bottom row is used (top-row bat tips clipped).
Heads are cubes like the normal zombie (owner 2026-12-24 00:34:
the first studio regeneration drifted to a rounded human head).

This script removes the white background (flood fill from the
edges, so white teeth/eyes survive), slices the cells and
normalises frames into 128 px, feet aligned, one scale per sheet
chosen so the body height matches across sheets. Bat gets the
idle frame prepended and throw gets it appended as recovery, so
entering/leaving attacks never pops; frame durations in zombie.gd
sum to the windup clocks. Death is the idle frame squashing into
cubes, like the normal zombie.

Winter: after slicing, paint the Santa hat into every winter boss
sheet with the winter generator's boss_sheets():

    python3 tools/slice_boss_walk_studio.py
    python3 -c "import sys; sys.path.insert(0,'tools'); \
        import generate_winter_character_sprites as g; g.boss_sheets()"
"""
import os
import random
from collections import deque

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "sprites", "zombie")
F = 128
BODY_H = 112  # target body height in px, matched across sheets;
# leaves headroom above the cube for the winter Santa hat crown
# (at 120 the hat top clipped against the frame edge)


def remove_background(img):
    """Flood-fill near-white from the borders to transparent."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    seen = [[False] * w for _ in range(h)]
    queue = deque()
    for x in range(w):
        queue.append((x, 0))
        queue.append((x, h - 1))
    for y in range(h):
        queue.append((0, y))
        queue.append((w - 1, y))
    while queue:
        x, y = queue.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or seen[y][x]:
            continue
        seen[y][x] = True
        r, g, b, _a = px[x, y]
        if r > 236 and g > 236 and b > 236:
            px[x, y] = (255, 255, 255, 0)
            queue.extend([(x + 1, y), (x - 1, y), (x, y + 1),
                          (x, y - 1)])
    # Enclosed near-white pockets (between arm and torso) too.
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a and r > 244 and g > 244 and b > 244:
                px[x, y] = (255, 255, 255, 0)
    return img


def slice_row(source, cols, rows, row, scale_factor=1.0):
    """One grid row -> normalised 128 px frames, feet aligned."""
    img = remove_background(Image.open(source))
    w, h = img.size
    cells = [img.crop((col * w // cols, row * h // rows,
                       (col + 1) * w // cols,
                       (row + 1) * h // rows)) for col in range(cols)]
    boxes = [c.getchannel("A").getbbox() for c in cells]
    heights = sorted(b[3] - b[1] for b in boxes)
    median_h = heights[len(heights) // 2]
    max_w = max(b[2] - b[0] for b in boxes)
    # scale_factor is available for rows whose median bbox includes
    # raised props that would shrink the body vs the idle row.
    scale = min(BODY_H / median_h, 124 / max_w) * scale_factor
    frames = []
    for cell, bbox in zip(cells, boxes):
        body = cell.crop(bbox)
        nw = max(1, round(body.width * scale))
        nh = max(1, round(body.height * scale))
        body = body.resize((nw, nh), Image.LANCZOS)
        frame = Image.new("RGBA", (F, F), (0, 0, 0, 0))
        frame.alpha_composite(body, ((F - nw) // 2, 124 - nh))
        frames.append(frame)
    return frames


def sheet(frames, name):
    out = Image.new("RGBA", (F * len(frames), F), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * F, 0))
    path = os.path.join(OUT, name)
    out.save(path, optimize=True)
    print("saved", path, out.size)
    return frames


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


def main():
    walk_src = os.path.join(TOOLS, "boss_walk_studio_source.jpg")
    idle_throw_src = os.path.join(
        TOOLS, "boss_idle_throw_studio_source.jpg")
    actions_src = os.path.join(TOOLS, "boss_actions_studio_source.jpg")
    walk = slice_row(walk_src, 4, 2, 0) + slice_row(walk_src, 4, 2, 1)
    idle = slice_row(idle_throw_src, 4, 2, 0)
    throw = slice_row(idle_throw_src, 4, 2, 1)
    bat = slice_row(actions_src, 4, 2, 1)  # bottom row: top-row bat tips clipped
    sheet(walk, "boss_walk.png")
    sheet(idle, "boss_idle.png")
    sheet([idle[0]] + bat, "boss_bat.png")
    sheet(throw + [idle[0]], "boss_throw.png")
    death = [
        idle[0],
        cubes(squash(idle[0], 0.85, 1.04), 5, seed=1),
        cubes(squash(idle[0], 0.62, 1.10), 9, seed=2),
        cubes(squash(idle[0], 0.38, 1.18), 13, seed=3),
        cubes(Image.new("RGBA", (F, F), (0, 0, 0, 0)), 16, seed=4,
              alpha=170, spread=1.25),
    ]
    sheet(death, "boss_death.png")
    # Preview strip + GIF of the walk cycle.
    strip = Image.new("RGB", (F * len(walk) * 2, F * 2),
                      (222, 192, 146))
    gif = []
    for i, f in enumerate(walk):
        big = f.resize((F * 2, F * 2), Image.NEAREST)
        strip.paste(big, (i * F * 2, 0), big)
        bg = Image.new("RGBA", (F, F), (222, 192, 146, 255))
        bg.alpha_composite(f)
        gif.append(bg.convert("RGB").resize((384, 384), Image.NEAREST))
    strip.save("/tmp/boss_walk_strip.png")
    gif[0].save("/tmp/boss_walk.gif", save_all=True,
                append_images=gif[1:], duration=125, loop=0)
    print("preview /tmp/boss_walk_strip.png /tmp/boss_walk.gif")


if __name__ == "__main__":
    main()
