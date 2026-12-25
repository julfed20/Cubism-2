#!/usr/bin/env python3
"""DEPRECATED / DISABLED 2026-12-25 -- do NOT run.

Owner order 2026-12-25 reversed the old rule: the black collision
outline is REMOVED everywhere.  Obstacles now read as raised 3D
objects (light, side faces, contact shadow) via
tools/rootring_volume_grade.py, and runtime perimeter shading lives
in scripts/solid_outline.gd.  Baking the black ring back would undo
that order, so main() refuses to run.  The code below is kept only
as history / obstacle-tile inventory reference.

--- historical description ---
Bake a black silhouette outline into obstacle tiles of the atlases.

Owner rule: a black outline means "this object has collision", and the
outline must follow the visible texture of the obstacle itself — not
its hitbox and not a rectangle/octagon drawn around it at runtime
(playtests 2026-12-23 22:47 and 23:05). So the outline lives in the
atlas PNGs: for every obstacle tile below, the object's silhouette is
measured from the tile image (background = the common border colours,
small texture speckles dropped, holes filled) and a 2 px near-black
ring is painted around the silhouette.

Full-surface solid tiles (roofs, walls, shopfronts, water, shores)
are NOT baked: a per-tile border would grid a whole building. Those
keep the runtime perimeter outline in scripts/solid_outline.gd, which
traces the outer edge of the merged solid shape. Baked tiles are
listed in solid_outline.gd BAKED_OUTLINE_TILES so the runtime layer
does not draw a second contour around them — keep the two lists in
sync.

Convergent: the painted ring colour is near-black and near-black
pixels are excluded from the silhouette mask; baking repeats until
a pass paints nothing, and re-running afterwards is a no-op.
Re-run after regenerating any atlas with the
generate_*_tiles.py tools.

Usage: python3 tools/bake_obstacle_outlines.py [--check]
  --check  report tiles whose outline is missing, write nothing.
"""
import collections
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
TILE = 50
OUTLINE = (8, 8, 10, 255)
THRESHOLD = 26.0        # colour distance from background palette
MIN_COMPONENT = 40      # px; drops grass/snow/pavement speckles
CLOSE_RADIUS = 2        # morphological closing, bridges canopy gaps
RING_RADIUS = 2         # outline thickness in atlas px

ISLAND = ([(x, 2) for x in range(9)]
          + [(7, 3), (8, 3), (8, 4)]
          + [(0, 5), (1, 5), (2, 5), (3, 5), (5, 5), (6, 5), (7, 5),
             (8, 5)]
          + [(5, 6), (6, 6), (8, 6)])
CITY = ([(x, 5) for x in range(9)]
        + [(4, 8), (7, 8), (0, 10), (2, 10), (6, 10), (7, 10), (8, 10)]
        + [(x, 11) for x in range(9)]
        + [(0, 12), (1, 12), (2, 12), (3, 12), (4, 12), (5, 12),
           (7, 12), (8, 12)])
DESERT = [(3, 1), (4, 1), (5, 1), (6, 1), (7, 1), (8, 1),
          (1, 2), (3, 2), (4, 2), (5, 2), (6, 2), (8, 3)]

# atlas -> (obstacle tiles, summer counterpart for the silhouette)
# Winter redraws some objects snow-white on snow (tent, logs,
# mushroom stem), where their own silhouette vanishes into the
# background; the summer tile of the same object supplies the shape.
ATLASES = {
    "sprites/island_tiles.png": (ISLAND, None),
    "sprites/winter/island_tiles.png": (ISLAND, "sprites/island_tiles.png"),
    "sprites/city_tiles.png": (CITY, None),
    "sprites/winter/city_tiles.png": (CITY, "sprites/city_tiles.png"),
    "sprites/desert_tiles.png": (DESERT, None),
}


def silhouette(tile: Image.Image) -> list[list[bool]]:
    px = tile.load()
    border = []
    for i in range(TILE):
        border += [px[i, 0], px[i, TILE - 1], px[0, i], px[TILE - 1, i]]
    refs = [c for c, _ in collections.Counter(border).most_common(6)]
    mask = [[False] * TILE for _ in range(TILE)]
    for y in range(TILE):
        for x in range(TILE):
            c = px[x, y]
            if max(c[:3]) < 18:      # outline/shadow/tires: not object
                continue
            dist = min(math.dist(c[:3], r[:3]) for r in refs)
            mask[y][x] = dist > THRESHOLD
    _drop_small_components(mask)
    _fill_holes(mask)
    return _close(mask, CLOSE_RADIUS)


def _drop_small_components(mask: list[list[bool]]) -> None:
    seen = [[False] * TILE for _ in range(TILE)]
    for y in range(TILE):
        for x in range(TILE):
            if not mask[y][x] or seen[y][x]:
                continue
            comp, stack = [], [(x, y)]
            seen[y][x] = True
            while stack:
                cx, cy = stack.pop()
                comp.append((cx, cy))
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if (0 <= nx < TILE and 0 <= ny < TILE
                            and mask[ny][nx] and not seen[ny][nx]):
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if len(comp) < MIN_COMPONENT:
                for cx, cy in comp:
                    mask[cy][cx] = False


def _fill_holes(mask: list[list[bool]]) -> None:
    bg = [[False] * TILE for _ in range(TILE)]
    stack = []
    for i in range(TILE):
        stack += [(i, 0), (i, TILE - 1), (0, i), (TILE - 1, i)]
    while stack:
        cx, cy = stack.pop()
        if bg[cy][cx] or mask[cy][cx]:
            continue
        bg[cy][cx] = True
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < TILE and 0 <= ny < TILE:
                stack.append((nx, ny))
    for y in range(TILE):
        for x in range(TILE):
            if not bg[y][x]:
                mask[y][x] = True


def _dilate(mask: list[list[bool]], r: int) -> list[list[bool]]:
    out = [[False] * TILE for _ in range(TILE)]
    for y in range(TILE):
        for x in range(TILE):
            if mask[y][x]:
                for dy in range(-r, r + 1):
                    for dx in range(-r, r + 1):
                        if (dx * dx + dy * dy <= r * r + 1
                                and 0 <= x + dx < TILE
                                and 0 <= y + dy < TILE):
                            out[y + dy][x + dx] = True
    return out


def _close(mask: list[list[bool]], r: int) -> list[list[bool]]:
    dilated = _dilate(mask, r)
    out = [[False] * TILE for _ in range(TILE)]
    for y in range(TILE):
        for x in range(TILE):
            out[y][x] = all(
                dilated[y + dy][x + dx]
                for dy in range(-r, r + 1) for dx in range(-r, r + 1)
                if dx * dx + dy * dy <= r * r + 1
                and 0 <= x + dx < TILE and 0 <= y + dy < TILE)
    return out


# Green canopy on green grass (city park tree): the measured
# silhouette fragments, so its outline is an ellipse over the canopy.
ELLIPSE_OVERRIDES = {
    ("sprites/city_tiles.png", 0, 5): (25, 24, 20, 21),
    ("sprites/winter/city_tiles.png", 0, 5): (25, 24, 20, 21),
}


def bake_tile(tile: Image.Image,
              reference: Image.Image | None = None,
              ellipse: tuple[int, int, int, int] | None = None,
              ) -> tuple[Image.Image, int]:
    if ellipse is not None:
        cx, cy, rx, ry = ellipse
        mask = [[((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0
                 for x in range(TILE)] for y in range(TILE)]
        ring = _dilate(mask, RING_RADIUS)
        out = tile.copy()
        px = out.load()
        painted = 0
        for y in range(TILE):
            for x in range(TILE):
                if ring[y][x] and not mask[y][x] and px[x, y] != OUTLINE:
                    px[x, y] = OUTLINE
                    painted += 1
        return out, painted
    mask = silhouette(tile)
    if reference is not None:
        ref_mask = silhouette(reference)
        mask = _close([[mask[y][x] or ref_mask[y][x]
                        for x in range(TILE)] for y in range(TILE)],
                      CLOSE_RADIUS)
    ring = _dilate(mask, RING_RADIUS)
    out = tile.copy()
    px = out.load()
    painted = 0
    for y in range(TILE):
        for x in range(TILE):
            if ring[y][x] and not mask[y][x] and px[x, y] != OUTLINE:
                px[x, y] = OUTLINE
                painted += 1
    return out, painted


def main() -> int:
    print("DEPRECATED: black obstacle outlines were removed by owner "
          "order 2026-12-25; use tools/rootring_volume_grade.py "
          "instead. Refusing to bake the contour back.")
    return 2
    check_only = "--check" in sys.argv
    missing = 0
    for rel_path, (tiles, reference_path) in ATLASES.items():
        path = ROOT / rel_path
        img = Image.open(path).convert("RGBA")
        reference = (Image.open(ROOT / reference_path).convert("RGBA")
                     if reference_path else None)
        total = 0
        for _pass in range(4 if not check_only else 1):
            painted_this_pass = 0
            for x, y in tiles:
                box = (x * TILE, y * TILE, x * TILE + TILE, y * TILE + TILE)
                baked, painted = bake_tile(
                    img.crop(box),
                    reference.crop(box) if reference else None,
                    ELLIPSE_OVERRIDES.get((rel_path, x, y)))
                total += painted
                painted_this_pass += painted
                if painted:
                    missing += 1
                    if not check_only:
                        img.paste(baked, box[:2])
            if not painted_this_pass:
                break
        print(f"{rel_path}: {len(tiles)} obstacle tiles, "
              f"{total} outline px {'missing' if check_only else 'painted'}")
        if not check_only and total:
            img.save(path)
    if check_only and missing:
        print(f"CHECK FAILED: {missing} tiles lack their baked outline")
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
