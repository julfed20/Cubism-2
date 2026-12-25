#!/usr/bin/env python3
"""ROOTRING isometric 3D obstacles (owner 2026-12-25).

The owner rejected the extruded pixel tiles (7b69f91): "ты должен
был сделать изометрический 3D ... 3Dшными, а не 2Dшными
пиксельными картинками".  Obstacle objects are now generated
isometric 3D-render sprites (tools/iso_sources/*.webp, magenta
background, grid sheets) sliced into transparent atlases
(sprites/iso/*.png, 128 px frames, base anchored at frame bottom)
and drawn by scripts/iso_obstacles.gd as y-sorted sprites over
the tilemap.  The atlas object tiles themselves become plain
floor (collision polygons in the TileSet are untouched, so
gameplay/navigation do not change); the iso sprite is the object.

Frame order in each iso atlas = sheet order = the order of the
tile lists below (city has extra decor frames, see
scripts/iso_obstacles.gd for the tile -> frame mapping).

    python3 tools/rootring_iso_obstacles.py           # slice + floor
    python3 tools/rootring_iso_obstacles.py --check   # verify only
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rootring_volume_grade as vg

ROOT = Path(__file__).resolve().parent.parent
FRAME = 128
COLS = 6
BASE_Y = 122          # object base inside the frame
MAX_W, MAX_H = 92, 112

# source sheet -> (grid cols, grid rows, output atlas)
SHEETS = {
    "tools/iso_sources/island.webp": (6, 4, "sprites/iso/island.png"),
    "tools/iso_sources/island_winter.webp":
        (6, 4, "sprites/winter/iso/island.png"),
    "tools/iso_sources/city.webp": (6, 6, "sprites/iso/city.png"),
    "tools/iso_sources/city_winter.webp":
        (6, 6, "sprites/winter/iso/city.png"),
    "tools/iso_sources/desert.webp": (4, 3, "sprites/iso/desert.png"),
}

# Atlas object tiles that become floor (iso sprite replaces them).
# City decor tiles (flower bed/tires/bench/soccer goal) included:
# they get iso sprites too, walkable or not.  Value: (tiles, plain
# floor sample tile copied over each object tile -- inpainting the
# object tile itself left ghost silhouettes, seen in game).
CITY_DECOR = [(1, 10), (3, 10), (4, 10), (5, 10)]
FLOOR_TILES = {
    "sprites/island_tiles.png": (vg.ISLAND, (4, 3)),
    "sprites/winter/island_tiles.png": (vg.ISLAND, (4, 3)),
    "sprites/city_tiles.png": (vg.CITY + CITY_DECOR, (8, 8)),
    "sprites/winter/city_tiles.png": (vg.CITY + CITY_DECOR, (8, 8)),
    "sprites/desert_tiles.png": (vg.DESERT, (1, 3)),
}


def key_magenta(img: Image.Image) -> Image.Image:
    """Magenta screen -> alpha.  The generated background is a
    pink-magenta (about 250,8,190) with a darker magenta contact
    shadow under each object, so key by magenta dominance and
    flood-fill from the borders: enclosed purple/red object detail
    (flowers, car paint) is never reached by the flood."""
    from scipy import ndimage
    arr = np.array(img.convert("RGB")).astype(np.float32)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    dominance = np.minimum(r, b) - g
    candidate = dominance > 32
    labels, _ = ndimage.label(candidate)
    border = np.unique(np.concatenate(
        [labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    bg = np.isin(labels, border[border > 0])
    # Feather: alpha ramps with dominance near the flood edge.
    alpha = np.where(bg, np.clip(1.0 - (dominance - 18.0) / 55.0,
                                 0, 1), 1.0)
    # Enclosed background holes the flood cannot reach (between
    # fence rails, under a soccer net, inside an arch): dominance
    # this high is never object paint -- pink flowers sit near 30,
    # purple near 70, the screen near 180.
    alpha = np.minimum(alpha, np.clip(
        1.0 - (dominance - 85.0) / 45.0, 0, 1))
    alpha = ndimage.gaussian_filter(alpha, 0.7)
    spill = np.minimum(r, b) - g
    fringe = (alpha < 0.98) & (spill > 0)
    for ch in (0, 2):
        arr[..., ch] = np.where(
            fringe, arr[..., ch] - spill * 0.8, arr[..., ch])
    out = np.dstack([np.clip(arr, 0, 255), alpha * 255])
    return Image.fromarray(out.astype(np.uint8), "RGBA")


def clean_cell(cell: Image.Image) -> Image.Image:
    """Drop slivers of neighbouring objects that cross the grid
    line: keep the largest component plus sizable interior parts
    (mushroom caps, signpost boards), drop small border-touching
    fragments."""
    from scipy import ndimage
    arr = np.array(cell)
    mask = arr[..., 3] > 24
    labels, count = ndimage.label(mask)
    if count <= 1:
        return cell
    sizes = ndimage.sum(mask, labels, range(1, count + 1))
    largest = sizes.max()
    h, w = mask.shape
    keep = np.zeros_like(mask)
    for i, size in enumerate(sizes, start=1):
        comp = labels == i
        touches = (comp[0].any() or comp[-1].any()
                   or comp[:, 0].any() or comp[:, -1].any())
        if size >= 0.03 * largest and not (
                touches and size < 0.25 * largest):
            keep |= comp
    arr[..., 3] = np.where(keep, arr[..., 3], 0)
    return Image.fromarray(arr, "RGBA")


def slice_sheet(path: Path, cols: int, rows: int) -> Image.Image:
    sheet = key_magenta(Image.open(path))
    cw, ch = sheet.width // cols, sheet.height // rows
    atlas_rows = (cols * rows + COLS - 1) // COLS
    atlas = Image.new("RGBA", (COLS * FRAME, atlas_rows * FRAME),
                      (0, 0, 0, 0))
    for idx in range(cols * rows):
        cx, cy = idx % cols, idx // cols
        cell = clean_cell(sheet.crop((cx * cw, cy * ch,
                                      (cx + 1) * cw, (cy + 1) * ch)))
        bbox = cell.getchannel("A").point(
            lambda a: 255 if a > 24 else 0).getbbox()
        if bbox is None:
            continue
        obj = cell.crop(bbox)
        scale = min(MAX_W / obj.width, MAX_H / obj.height)
        obj = obj.resize((max(1, round(obj.width * scale)),
                          max(1, round(obj.height * scale))),
                         Image.LANCZOS)
        frame = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
        # Soft contact shadow ellipse under the base.
        shadow = Image.new("RGBA", (FRAME, FRAME), (0, 0, 0, 0))
        sw = min(obj.width * 0.92, 88)
        ImageDraw.Draw(shadow).ellipse(
            [FRAME / 2 - sw / 2, BASE_Y - 7, FRAME / 2 + sw / 2,
             BASE_Y + 5], fill=(24, 18, 10, 110))
        frame.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(3)))
        frame.alpha_composite(
            obj, ((FRAME - obj.width) // 2, BASE_Y - obj.height))
        atlas.alpha_composite(
            frame, ((idx % COLS) * FRAME, (idx // COLS) * FRAME))
    return atlas


def floor_atlas(path: Path, tiles, sample) -> int:
    """Object tiles -> plain floor sample, nothing else moves.
    Idempotent via a PNG text marker."""
    from PIL import PngImagePlugin
    img = Image.open(path).convert("RGBA")
    if img.info.get("rootring_iso_floor") == "v2":
        return 0
    arr = np.array(img).astype(float)
    sx, sy = sample
    floor = arr[sy * 50:(sy + 1) * 50, sx * 50:(sx + 1) * 50].copy()
    changed = 0
    for tx, ty in tiles:
        # Flip variants so a row of objects does not repeat one motif.
        variant = floor
        if (tx + ty) % 2:
            variant = np.flip(variant, axis=1)
        if (tx * 3 + ty) % 3 == 0:
            variant = np.flip(variant, axis=0)
        arr[ty * 50:(ty + 1) * 50, tx * 50:(tx + 1) * 50] = variant
        changed += 1
    meta = PngImagePlugin.PngInfo()
    meta.add_text("rootring_iso_floor", "v2")
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(
        path, pnginfo=meta)
    return changed


def main() -> int:
    if "--check" in sys.argv:
        ok = True
        for _, (_, _, out) in SHEETS.items():
            p = ROOT / out
            if not p.exists():
                print("MISSING", out)
                ok = False
                continue
            a = np.array(Image.open(p).convert("RGBA"))
            magenta = ((a[..., 0] > 200) & (a[..., 1] < 80)
                       & (a[..., 2] > 200) & (a[..., 3] > 200)).sum()
            print(out, Image.open(p).size, "magenta px", int(magenta))
            # A few hundred px are legitimate pink flowers; a keying
            # failure leaves whole magenta cell backgrounds.
            ok = ok and magenta < 600
        print("ISO CHECK", "OK" if ok else "FAIL")
        return 0 if ok else 1
    for src, (cols, rows, out) in SHEETS.items():
        atlas = slice_sheet(ROOT / src, cols, rows)
        (ROOT / out).parent.mkdir(parents=True, exist_ok=True)
        atlas.save(ROOT / out, optimize=True)
        print(out, atlas.size)
    for path, (tiles, sample) in FLOOR_TILES.items():
        print(path, "floored", floor_atlas(ROOT / path, tiles, sample))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
