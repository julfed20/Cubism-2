#!/usr/bin/env python3
"""ROOTRING obstacle extrusion: real height, not a soft gradient.

Owner 2026-12-25 (after 8989704): "Давай еще объемнее" -- the volume
grade (gradient + rim + shadow) still read flat.  This pass gives
every obstacle-object tile (trees, rocks, fences, cars, crates,
cacti, columns, planters, machinery...) a true raised body inside
its unchanged 50 px tile:

  * the object's top surface is lifted and slightly compressed
    (0.92 x 0.72) so it sits at the top of the tile, lit;
  * below it a frontal/side face is extruded from the object's own
    silhouette (14 px tall, stepping down-right): the face texture
    is the object's material stretched down its columns (bark,
    stone, planks, brick, metal, foliage), darkened warm toward
    the ground, with vertical grain and faint strata -- never a
    flat colour band and never a black contour (owner order: no
    black outline anywhere);
  * a light ledge runs along the top edge of the face;
  * a soft contact shadow grounds the object on the floor;
  * the ground the object vacated is inpainted from the tile's own
    floor and colour-matched to it, so no square patch appears.

Layout, tile size, atlas coordinates and collision never change:
only pixels inside obstacle tiles move.  Full-solid tiles
(buildings, walls, roofs) get their height at runtime instead --
scripts/solid_outline.gd extrudes a textured face along the south
and east perimeter of the whole solid block, so a building is one
tall body, not a grid of per-tile bands.

Pipeline order (winter atlases are generated from summer):
    python3 tools/rootring_extrude_obstacles.py
    python3 tools/generate_winter_tiles.py --atlases-only
Winter then inherits the extruded faces and snow-caps the tops;
its classification rules are untouched.

Idempotent via a PNG text marker; --force re-extrudes (only safe on
a fresh, un-extruded atlas -- restore from git first).
--check verifies the marker and that no near-black contour pixels
were introduced into obstacle tiles.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import rootring_volume_grade as vg

ROOT = Path(__file__).resolve().parent.parent
TILE = 50
MARKER_KEY = "rootring_extrude"
MARKER_VALUE = "v1-2026-12-25"
HEIGHT = 14          # frontal face height, px of a 50 px tile
SCALE_X = 0.92       # top surface compression
SCALE_Y = 0.72

# Summer obstacle atlases only; winter is regenerated from these.
ATLASES = {
    "sprites/island_tiles.png": vg.ISLAND,
    "sprites/city_tiles.png": vg.CITY,
    "sprites/desert_tiles.png": vg.DESERT,
}


def _ground(rgb, alpha, mask):
    """Floor under the lifted object: diffusion inpaint from the
    tile's own ground, colour-matched to the border floor median
    (the inpaint alone drifts olive from the object's shadow)."""
    ground = vg.inpaint(rgb, mask, alpha)
    border = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    border_mask = np.concatenate([mask[0], mask[-1], mask[:, 0], mask[:, -1]])
    floor_px = border[~border_mask]
    if len(floor_px) >= 12:
        target = np.median(floor_px, axis=0)
        filled = ground[mask]
        if len(filled):
            shift = target - np.median(filled, axis=0)
            ground[mask] = np.clip(filled + shift * 0.85, 0, 255)
    # Floor texture detail, mirrored so no object motif repeats.
    detail = rgb - ndimage.gaussian_filter(rgb, sigma=(1.2, 1.2, 0),
                                           mode="nearest")
    ground = np.clip(ground + np.flip(detail, axis=0) * 0.45, 0, 255)
    ground[~mask] = rgb[~mask]
    return ground


def extrude_tile(tile, seed):
    rng = np.random.default_rng(seed)
    rgb, alpha = tile[..., :3].copy(), tile[..., 3].copy()
    mask = vg.silhouette(rgb, alpha)
    if mask.sum() < 80:
        return tile
    canvas = _ground(rgb, alpha, mask)

    # --- top surface: object lifted + compressed -------------------
    obj = np.zeros((TILE, TILE, 4), float)
    obj[..., :3] = rgb
    obj[..., 3] = np.where(mask, 255, 0)
    nw, nh = int(round(TILE * SCALE_X)), int(round(TILE * SCALE_Y))
    small = np.array(Image.fromarray(obj.astype(np.uint8), "RGBA")
                     .resize((nw, nh), Image.LANCZOS)).astype(float)
    top = np.zeros((TILE, TILE, 4), float)
    ox = (TILE - nw) // 2
    top[:nh, ox:ox + nw] = small
    tmask = top[..., 3] > 40

    # --- contact shadow on the ground ------------------------------
    shadow = np.zeros((TILE, TILE), float)
    dy, dx = HEIGHT + 4, 7
    shadow[dy:, dx:] = tmask[:-dy, :-dx]
    shadow = np.clip(ndimage.gaussian_filter(shadow, 2.2), 0, 1) * ~tmask
    tint = np.array([0.46, 0.41, 0.38])
    canvas = canvas * (1 - shadow[..., None] * (1 - tint) * 0.85)

    # --- frontal/side face: silhouette extruded down-right ---------
    # Material colour for bright source pixels (snow caps, pale
    # highlights): the face is the shaded body, never white streaks.
    body_px = rgb[mask]
    dark_body = body_px[vg.lum(body_px) < 150]
    material = (np.median(dark_body, axis=0) if len(dark_body) >= 20
                else np.median(body_px, axis=0))
    streak = 1 + ndimage.gaussian_filter1d(rng.normal(0, 1, TILE), 1.6) * 0.09
    grain = ndimage.gaussian_filter(rng.normal(0, 1, (TILE, TILE)),
                                    (0.5, 2.6))
    for i in range(HEIGHT, 0, -1):
        step_x = int(round(i * 0.30))
        layer = np.zeros((TILE, TILE, 4), float)
        if step_x:
            layer[i:, step_x:] = top[:-i, :TILE - step_x]
        else:
            layer[i:, :] = top[:-i, :]
        lm = layer[..., 3] > 40
        if not lm.any():
            continue
        src = layer[..., :3].copy()
        bright = vg.lum(src) > 175
        if bright.any():
            src[bright] = src[bright] * 0.30 + material * 0.70
        t = i / HEIGHT                     # 1 at the ground
        shade = 0.74 - 0.22 * t            # darker toward the base
        face = src * shade * np.array([1.03, 0.93, 0.83])
        if i % 5 == 0:
            face *= 0.93                   # faint strata / plank line
        face = face * streak[None, :, None]
        face = np.clip(face * (1 + grain[..., None] * 0.06), 0, 255)
        canvas[lm] = face[lm]

    # --- lit top surface + ledge highlight --------------------------
    top_rgb = np.clip(top[..., :3] * 1.07, 0, 255)
    eroded = ndimage.binary_erosion(tmask, iterations=1)
    edge = tmask & ~eroded
    below = np.zeros_like(tmask); below[:-1] = ~tmask[1:]
    right = np.zeros_like(tmask); right[:, :-1] = ~tmask[:, 1:]
    ledge = edge & (below | right)
    top_rgb[ledge] = top_rgb[ledge] * 0.72 + np.array([255, 242, 210.]) * 0.28
    a = (top[..., 3] / 255)[..., None]
    canvas = canvas * (1 - a) + top_rgb * a
    canvas = vg.lift_blacks(np.clip(canvas, 0, 255))
    return np.dstack([canvas, alpha])


def process(rel, obstacles, force, check):
    path = ROOT / rel
    im = Image.open(path)
    marker = im.text.get(MARKER_KEY) if hasattr(im, "text") else None
    arr = np.array(im.convert("RGBA")).astype(float)
    if check:
        black = 0
        for tx, ty in obstacles:
            tile = arr[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE]
            black += int(((tile[..., :3].max(-1) < 22)
                          & (tile[..., 3] > 200)).sum())
        print(f"{rel}: marker={marker} near-black obstacle px={black}")
        return 0 if marker == MARKER_VALUE and black == 0 else 1
    if marker == MARKER_VALUE and not force:
        print(f"{rel}: already extruded, skipped")
        return 0
    for n, (tx, ty) in enumerate(obstacles):
        tile = arr[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE]
        arr[ty * TILE:(ty + 1) * TILE, tx * TILE:(tx + 1) * TILE] = \
            extrude_tile(tile, seed=hash((rel, tx, ty)) & 0xFFFF)
    info = PngImagePlugin.PngInfo()
    info.add_text(MARKER_KEY, MARKER_VALUE)
    # Keep the volume-grade marker: floors are still graded.
    info.add_text(vg.MARKER_KEY, vg.MARKER_VALUE)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(path, pnginfo=info)
    print(f"{rel}: extruded {len(obstacles)} obstacle tiles "
          f"(face {HEIGHT}px)")
    return 0


def main():
    check = "--check" in sys.argv
    force = "--force" in sys.argv
    if not check:
        face_texture(False)
        face_texture(True)
    bad = 0
    for rel, obstacles in ATLASES.items():
        bad += process(rel, obstacles, force, check)
    if check:
        print("CHECK FAILED" if bad else "CHECK OK")
    return 1 if bad else 0



def face_texture(winter):
    """Textured wall-face strip for the runtime perimeter extrusion
    (scripts/solid_outline.gd): ROOTRING bark/root/stone strata with
    vertical grain, a lit ledge at the top and a shaded base.  The
    winter strip carries snow on the ledge and a cool grade.
    Tileable horizontally (toroidal noise)."""
    rng = np.random.default_rng(20261225)
    w, h = 256, 64
    # Warm bark-brown base with soft patch variation.
    base = np.array([134, 96, 62.0]) if not winter else np.array([116, 92, 70.0])
    # Noise elongated VERTICALLY (bark fibres run down the face);
    # horizontal elongation read as venetian blinds in game.
    patch = ndimage.gaussian_filter(rng.normal(0, 1, (h, w)),
                                    (6.0, 3.0), mode="wrap")
    grain = ndimage.gaussian_filter(rng.normal(0, 1, (h, w)),
                                    (3.0, 0.6), mode="wrap")
    img = np.ones((h, w, 3)) * base
    img *= (1 + patch[..., None] * 0.20 + grain[..., None] * 0.12)
    # Stone/root strata: broad wavy bands, seams kept faint so the
    # face reads as material, not venetian blinds (checked in game).
    yy = np.arange(h)[:, None] + patch * 4.0
    band = (yy % 24) / 24.0
    img *= (0.97 + 0.05 * band)[..., None]
    seam = np.exp(-((band - 0.97) ** 2) / 0.002)
    img *= (1 - seam[..., None] * 0.07)
    # Vertical root/plank columns break the horizontal rhythm.
    xx = np.arange(w)[None, :] + patch * 5.0
    column = (xx % 30) / 30.0
    img *= (0.88 + 0.20 * column)[..., None]
    cseam = np.exp(-((column - 0.98) ** 2) / 0.0015)
    img *= (1 - cseam[..., None] * 0.30)
    # Vertical cracks / root fibres.
    crack = ndimage.gaussian_filter(rng.normal(0, 1, (h, w)),
                                    (6.0, 0.5), mode="wrap")
    img *= (1 - np.clip(crack - 0.9, 0, 1)[..., None] * 0.38)
    # Moss / amber flecks (ROOTRING), sparse.
    fleck = rng.random((h, w))
    moss = (fleck > 0.996) & (np.arange(h)[:, None] > 8)
    img[moss] = np.array([96, 138, 72.0])
    amber = (fleck < 0.0015) & (np.arange(h)[:, None] > 10)
    img[amber] = np.array([216, 154, 62.0])
    # Vertical light: lit ledge on top, shaded base.
    grad = np.linspace(1.18, 0.62, h)[:, None, None]
    img = img * grad
    img[:3] = img[:3] * 0.55 + np.array([255, 240, 205.]) * 0.45
    if winter:
        # Snow settled on the ledge, cool blue shade below.
        snow = np.array([238, 245, 252.0])
        img[:5] = img[:5] * 0.25 + snow * 0.75
        img[5:9] = img[5:9] * 0.7 + snow * 0.3
        img *= np.array([0.94, 0.99, 1.10])
    out = np.dstack([np.clip(img, 0, 255), np.full((h, w), 255.0)])
    rel = "sprites/winter/obstacle_face.png" if winter \
        else "sprites/obstacle_face.png"
    Image.fromarray(out.astype(np.uint8), "RGBA").save(ROOT / rel)
    print(f"{rel}: wall face texture {w}x{h}")


if __name__ == "__main__":
    raise SystemExit(main())
