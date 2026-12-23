#!/usr/bin/env python3
"""Slice the Creative Studio zombie-boss sheet into game sprites.

The boss art was generated with Creative Studio (owner request
2026-12-23: generate it properly, truly pumped with abs) from
tools/boss_sheet_source.jpg -- a 4x4 grid: idle / walk / bat
attack / stone throw, square cube face, teal shirt torn over a
six-pack, navy pants, stone backpack, wooden bat, no crown.

This script removes the white background (flood fill from the
edges, so white teeth/eyes survive), slices the 16 cells, scales
every frame by one global factor into 128 px frames aligned to
the feet, and derives the death squash+cubes from the idle frame
like the normal zombie. Bat/throw get the idle frame prepended /
appended so entering and leaving the attack never pops; frame
durations in zombie.gd sum to the windup clocks.
"""
import os
import random
from collections import deque

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "sprites", "zombie")
SOURCE = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                      "boss_sheet_source.jpg")
F = 128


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
        if r > 238 and g > 238 and b > 238:
            px[x, y] = (255, 255, 255, 0)
            queue.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    # Enclosed near-white pockets (between arm and torso) too.
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a and r > 242 and g > 242 and b > 242:
                px[x, y] = (255, 255, 255, 0)
    return img


def slice_grid(img):
    w, h = img.size
    cells = []
    for row in range(4):
        cells.append([img.crop((col * w // 4, row * h // 4,
                                 (col + 1) * w // 4, (row + 1) * h // 4))
                      for col in range(4)])
    return cells


def normalize(cells):
    """One global scale for all frames, feet aligned to y=124."""
    boxes = [[c.getchannel("A").getbbox() for c in row] for row in cells]
    max_w = max(b[2] - b[0] for row in boxes for b in row)
    max_h = max(b[3] - b[1] for row in boxes for b in row)
    scale = min(124 / max_w, 124 / max_h)
    rows = []
    for row, row_boxes in zip(cells, boxes):
        frames = []
        for cell, bbox in zip(row, row_boxes):
            body = cell.crop(bbox)
            nw = max(1, round(body.width * scale))
            nh = max(1, round(body.height * scale))
            body = body.resize((nw, nh), Image.LANCZOS)
            frame = Image.new("RGBA", (F, F), (0, 0, 0, 0))
            frame.alpha_composite(body, ((F - nw) // 2, 124 - nh))
            frames.append(frame)
        rows.append(frames)
    return rows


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


def sheet(frames, name):
    out = Image.new("RGBA", (F * len(frames), F), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.alpha_composite(f, (i * F, 0))
    path = os.path.join(OUT, name)
    out.save(path, optimize=True)
    print("saved", path, out.size)


def main():
    img = remove_background(Image.open(SOURCE))
    idle, walk, bat_row, throw_row = normalize(slice_grid(img))
    # Bat: idle entry, windup x2, swing, follow-through.
    bat = [idle[0], bat_row[0], bat_row[1], bat_row[2], bat_row[3]]
    # Throw: reach, grab, raise, throw, idle recover.
    throw = throw_row + [idle[0]]
    death = [
        idle[0],
        cubes(squash(idle[0], 0.85, 1.04), 5, seed=1),
        cubes(squash(idle[0], 0.62, 1.10), 9, seed=2),
        cubes(squash(idle[0], 0.38, 1.18), 13, seed=3),
        cubes(Image.new("RGBA", (F, F), (0, 0, 0, 0)), 16, seed=4,
              alpha=170, spread=1.25),
    ]
    sets = [("idle", idle), ("walk", walk), ("bat", bat),
            ("throw", throw), ("death", death)]
    for name, frames in sets:
        sheet(frames, f"boss_{name}.png")
    # Preview with the normal zombie for style comparison.
    walk_sheet = Image.open(os.path.join(OUT, "zombie_walk.png")) \
        .convert("RGBA")
    zombie = [walk_sheet.crop((i * 64, 0, i * 64 + 64, 64)).resize(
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
