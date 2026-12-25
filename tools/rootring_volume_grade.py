#!/usr/bin/env python3
"""ROOTRING volume + palette grade for tile atlases and sprite edges.

Owner order 2026-12-25: the graphics read flat and noisy.  Floors must
be calm and quiet (no root/mushroom speckle, no visible repeat, clean
snow without green flecks), obstacles must read as raised 3D objects
(light from top-left, lighter top, warm dark lower/right faces, a
contact shadow on the ground, a light rim inside the silhouette), the
palette warm and harmonious without acid saturation, and the black
collision outline is REMOVED everywhere (this reverses the old
outline = collision rule; see tools/bake_obstacle_outlines.py, now
deprecated).  Runtime perimeter shading lives in
scripts/solid_outline.gd (another worker); this script only regrades
the atlas/sprite PNGs.  Layout, tile size and silhouettes never change.

Tile classes (50 px tiles; tileset.png has 1 px separation):
  * obstacle-object tiles: the lists formerly baked with a black ring
    (kept here as the obstacle inventory) -- silhouette is measured
    from the tile, ground part gets the calm-floor grade, object part
    gets volume shading + contact shadow;
  * full-solid tiles: physics tiles from tilemaps/tileset.tres that
    are not obstacle-objects (walls, roofs, water, shores) -- calm
    grade plus a top-light vertical gradient and warm lower/right
    faces, no per-tile black grid;
  * floor tiles: everything else -- toroidal (seamless) smoothing,
    local-contrast and saturation reduction; pure grass tiles are
    flattened to soft warm patches (roots/mushrooms dissolve), pure
    snow tiles to a clean blue-shadowed snow ramp.

Sprites (characters/items/weapons/objects/bush/chest/...): only
near-black pixels at the transparency edge are recoloured to a warm
dark shade of their neighbour; dark interior detail (eyes, hollows)
is untouched.

Idempotent via a PNG text marker: a graded file is skipped unless
--force is given (regenerating an atlas drops the marker, so a fresh
atlas is graded again).  --check writes nothing and fails if a baked
black ring or sprite edge-black is still present.

Usage: python3 tools/rootring_volume_grade.py [--check] [--force]
"""
import collections
import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
TILE = 50
MARKER_KEY = "rootring_volume_grade"
MARKER_VALUE = "v1-2026-12-25"

# Obstacle-object inventory (formerly the black-ring bake list).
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

# atlas -> (obstacle tiles, summer counterpart for silhouette, stride)
ATLASES = {
    "sprites/island_tiles.png": (ISLAND, "sprites/winter/island_tiles.png", TILE),
    "sprites/winter/island_tiles.png": (ISLAND, "sprites/island_tiles.png", TILE),
    "sprites/city_tiles.png": (CITY, "sprites/winter/city_tiles.png", TILE),
    "sprites/winter/city_tiles.png": (CITY, "sprites/city_tiles.png", TILE),
    "sprites/desert_tiles.png": (DESERT, None, TILE),
    "sprites/grass_tiles.png": ([], None, TILE),
    "sprites/winter/grass_tiles.png": ([], None, TILE),
    "sprites/tileset.png": ([], None, TILE + 1),
    "sprites/winter/tileset.png": ([], None, TILE + 1),
}
ELLIPSE_OVERRIDES = {
    ("sprites/city_tiles.png", 0, 5): (25, 24, 20, 21),
    ("sprites/winter/city_tiles.png", 0, 5): (25, 24, 20, 21),
}
SPRITE_GLOBS = [
    "sprites/entities/**/*.png", "sprites/zombie/*.png",
    "sprites/winter/characters/*.png", "sprites/armor/*.png",
    "sprites/items/*.png", "sprites/weapons/*.png",
    "sprites/objects/*.png", "sprites/hero_sheet.png",
    "sprites/player.png", "sprites/parachute_hero.png",
    "sprites/bush.png", "sprites/loot.png",
    "sprites/winter/bush.png", "sprites/winter/christmas_tree.png",
    "sprites/winter/snowman.png", "sprites/winter/gift.png",
]


# ---------------------------------------------------------------- util
def load(path):
    im = Image.open(path)
    marker = im.text.get(MARKER_KEY) if hasattr(im, "text") else None
    return im.convert("RGBA"), marker


def save(im, path):
    info = PngImagePlugin.PngInfo()
    info.add_text(MARKER_KEY, MARKER_VALUE)
    im.save(path, pnginfo=info)


def lum(rgb):
    return rgb @ np.array([0.299, 0.587, 0.114])


def warm_grade(rgb, sat_cap=0.68, sat_pull=0.35):
    """Warm sunny grade, acid saturation pulled back."""
    out = rgb * np.array([1.045, 1.0, 0.93])
    mx, mn = out.max(-1), out.min(-1)
    sat = np.where(mx > 1, (mx - mn) / np.maximum(mx, 1), 0)
    over = np.clip((sat - sat_cap) / max(1 - sat_cap, 1e-6), 0, 1)
    grey = lum(out)[..., None]
    out = out * (1 - (over * sat_pull)[..., None]) + grey * (over * sat_pull)[..., None]
    return np.clip(out, 0, 255)


def desaturate(rgb, amount):
    grey = lum(rgb)[..., None]
    return rgb * (1 - amount) + grey * amount


def inpaint(rgb, hole, alpha):
    """Diffusion-fill hole pixels from known neighbours (per tile)."""
    out = rgb.copy()
    known = (~hole) & (alpha > 200)
    if not known.any() or not hole.any():
        return out
    work = out.copy()
    work[~known] = 0
    weight = known.astype(float)
    for _ in range(60):
        if weight[hole].min() > 0.98:
            break
        num = ndimage.uniform_filter(work * weight[..., None],
                                     size=(3, 3, 1), mode="nearest")
        den = ndimage.uniform_filter(weight, size=3, mode="nearest")
        filled = np.clip(num / np.maximum(den, 1e-6)[..., None], 0, 255)
        upd = hole & (den > 0.05)
        work[upd] = filled[upd]
        weight[upd] = np.maximum(weight[upd], np.minimum(den[upd] * 1.6, 1))
    out[hole] = work[hole]
    return np.nan_to_num(out)


def lift_blacks(rgb):
    """Near-black -> hue-preserving warm dark shade (no pure black)."""
    l = np.maximum(lum(rgb), 6)
    factor = np.clip(54 / l, 1, 3.4)
    lifted = rgb * factor[..., None] + np.array([14, 8, 4.0])
    t = np.clip((54 - l) / 54, 0, 1)[..., None]
    return rgb * (1 - t) + np.clip(lifted, 0, 255) * t


def toroidal_blur(rgb, sigma):
    return ndimage.gaussian_filter(rgb, sigma=(sigma, sigma, 0), mode="wrap")


def reflect_blur(rgb, sigma):
    return ndimage.gaussian_filter(rgb, sigma=(sigma, sigma, 0), mode="nearest")


# ------------------------------------------------------------- floors
def calm_floor(rgb, alpha, winter, wrap=True):
    """Quiet floor: soft patches, low local contrast, warm palette."""
    blur = toroidal_blur if wrap else reflect_blur
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    opaque = alpha > 200
    if opaque.sum() < 100:
        return rgb
    green = (g > r + 8) & (g > b + 8) & opaque
    bright = (lum(rgb) > 185) & opaque
    green_frac = green.sum() / opaque.sum()
    bright_frac = bright.sum() / opaque.sum()

    if winter and bright_frac > 0.22:
        # Clean snow: luminance drives a white -> blue-shadow ramp;
        # green/brown flecks dissolve into the soft field.
        field = blur(rgb, 3.2)
        l = np.clip(lum(field) / 255, 0, 1)
        l = np.clip(0.76 + (l - l[opaque].mean()) * 0.62, 0, 1)
        shadow = np.array([170, 196, 231.0])
        lit = np.array([242, 247, 252.0])
        snow = shadow[None, None] + (lit - shadow)[None, None] * l[..., None]
        # Keep genuine non-snow structure (paths, ice edges) faintly.
        keep = np.clip((np.abs(rgb - field).max(-1) - 72) / 110, 0, 0.28)
        out = snow * (1 - keep[..., None]) + desaturate(rgb, 0.25) * keep[..., None]
        return np.clip(out * np.array([1.0, 1.0, 1.02]), 0, 255)  # snow stays cool

    if green_frac > 0.55:
        # Pure grass: roots/mushrooms/speckle dissolve into soft
        # warm patches; only gentle luminance variation survives.
        field = blur(rgb, 3.6)
        l = lum(field)
        mean = l[opaque].mean()
        centre = mean * 0.35 + 124 * 0.65  # variants stop checkerboarding
        l = centre + (l - mean) * 0.55
        t = np.clip((l - 62) / 120, 0, 1)  # shadow sage -> sunlit leaf
        dark = np.array([86, 128, 70.0])
        mid = np.array([122, 168, 92.0])
        lit = np.array([168, 204, 118.0])
        out = np.where((t < 0.5)[..., None],
                       dark + (mid - dark) * (t * 2)[..., None],
                       mid + (lit - mid) * ((t - 0.5) * 2)[..., None])
        detail = (rgb - blur(rgb, 1.1)) * 0.30
        out = out + detail
        return warm_grade(desaturate(out, 0.10))

    # Mixed/structured floor (sand, asphalt, planks, shore, water):
    # edge-preserving calm -- speckle melts, markings/edges survive.
    soft = blur(rgb, 1.7)
    diff = np.abs(rgb - soft).max(-1)
    w = np.exp(-((diff / 42) ** 2)) * 0.82
    out = rgb * (1 - w[..., None]) + soft * w[..., None]
    big = blur(out, 4.5)
    out = out * 0.78 + big * 0.22
    out = desaturate(out, 0.16)
    # Slightly darker/quieter than characters.
    out = out * 0.965
    return warm_grade(out)


# ---------------------------------------------------------- obstacles
def silhouette(tile_rgb, tile_alpha):
    """Object mask from border background palette (as the old bake)."""
    border = np.concatenate([tile_rgb[0], tile_rgb[-1],
                             tile_rgb[:, 0], tile_rgb[:, -1]])
    border_a = np.concatenate([tile_alpha[0], tile_alpha[-1],
                               tile_alpha[:, 0], tile_alpha[:, -1]])
    border = border[border_a > 200]
    if len(border) == 0:
        return tile_alpha > 128
    keys = [tuple(c) for c in border.astype(int)]
    refs = np.array([c for c, _ in collections.Counter(keys).most_common(10)], float)
    dist = np.min(np.linalg.norm(tile_rgb[:, :, None, :] - refs[None, None], axis=3), axis=2)
    mask = (dist > 18) & (tile_rgb.max(-1) >= 18) & (tile_alpha > 128)
    # Drop speckles, fill holes, close canopy gaps.
    lab, n = ndimage.label(mask)
    if n:
        sizes = ndimage.sum(mask, lab, range(1, n + 1))
        small = np.isin(lab, np.where(sizes < 40)[0] + 1)
        mask = mask & ~small
    mask = ndimage.binary_fill_holes(mask)
    mask = ndimage.binary_closing(mask, structure=np.ones((5, 5)))
    mask = ndimage.binary_fill_holes(mask)
    return mask


def mask_from_ring(tile_rgb, tile_alpha):
    """Object mask from the baked black ring itself: the ring is a
    closed loop around the object, so its filled interior (ring
    included, later recoloured as the warm edge shade) is exactly
    the silhouette -- far more reliable than colour distance for
    green canopy on green grass.  None when no ring is present."""
    black = (tile_rgb.max(-1) < 22) & (tile_alpha > 200)
    if black.sum() < 40:
        return None
    barrier = ndimage.binary_closing(black, structure=np.ones((3, 3)))
    filled = ndimage.binary_fill_holes(barrier)
    if (filled & ~barrier).sum() < 80 and filled.sum() < 200:
        return None
    lab, n = ndimage.label(filled)
    if n > 1:
        sizes = ndimage.sum(filled, lab, range(1, n + 1))
        filled = lab == (np.argmax(sizes) + 1)
    return filled


def volume_object(rgb, alpha, mask, winter, body_rgb=None):
    """Raised-object shading + contact shadow; silhouette unchanged."""
    out = rgb.copy()
    out_alpha = alpha.copy()
    if mask.sum() < 30:
        return calm_floor(rgb, alpha, winter, wrap=False), out_alpha

    # Ground around the object: calm floor first.
    ground = calm_floor(rgb, alpha, winter, wrap=False)
    out[~mask] = ground[~mask]

    # Contact shadow: mask shifted down-right, feathered, warm dark.
    shifted = np.zeros_like(mask, float)
    shifted[3:, 2:] = mask[:-3, :-2]
    shifted[2:, 1:] = np.maximum(shifted[2:, 1:], mask[:-2, :-1] * 0.65)
    shadow = ndimage.gaussian_filter(shifted, 1.9)
    shadow = np.clip(shadow, 0, 1) * (~mask)
    tint = np.array([0.52, 0.46, 0.42])  # warm brown-grey multiply
    factor = 1 - shadow[..., None] * (1 - tint[None, None]) * 0.74
    opaque_ground = (~mask) & (alpha > 200)
    out[opaque_ground] = out[opaque_ground] * factor[opaque_ground]
    # Shadow also lands on transparent ground as soft dark alpha.
    clear = (~mask) & (alpha <= 200) & (shadow > 0.04)
    out[clear] = np.array([52, 40, 30.0])
    out_alpha[clear] = np.maximum(alpha[clear], shadow[clear] * 55)

    # Remaining dark contour just inside the silhouette (winter
    # redraws) becomes a warm shade of the interior, not black.
    dist_in0 = ndimage.distance_transform_edt(mask)
    src = rgb if body_rgb is None else body_rgb
    edge_dark = mask & (dist_in0 <= 2.6) & (lum(src) < 66) & \
        ((src.max(-1) - src.min(-1)) < 42)
    if edge_dark.any():
        donor = mask & ~edge_dark & (lum(src) >= 66)
        if donor.any():
            _, idx = ndimage.distance_transform_edt(~donor, return_indices=True)
            nearest = src[idx[0], idx[1]]
            src = src.copy()
            src[edge_dark] = np.clip(
                nearest[edge_dark] * np.array([0.58, 0.48, 0.40])
                + np.array([14, 8, 4.0]), 0, 255)
    # Object body: warm grade, saturation kept (pops over quiet floor).
    body = warm_grade(src, sat_cap=0.78, sat_pull=0.22)
    body = lift_blacks(body)
    # Object must separate from the quiet floor even where its
    # texture matches the ground (canopy on grass): richer, deeper,
    # higher local contrast than the floor grade.
    grey = lum(body)[..., None]
    body = np.clip((grey + (body - grey) * 1.24) * 0.93, 0, 255)
    if body_rgb is not None:
        # Near-black source art (summer pine): recolour by luminance
        # onto a deep foliage ramp so it reads as a dark tree, not
        # a black blob; texture variation is preserved.
        l = np.clip(lum(body) / 150, 0, 1)[..., None]
        foliage = np.array([30, 56, 36.0]) + \
            (np.array([104, 146, 86.0]) - np.array([30, 56, 36.0])) * l
        body = body * 0.35 + foliage * 0.65
    # Vertical light: top of the object lit, base in warm shade.
    ys = np.where(mask.any(1))[0]
    top, bot = ys.min(), ys.max()
    grad = np.linspace(1.13, 0.80, TILE)[:, None, None]
    if bot > top:
        t = np.clip((np.arange(TILE) - top) / max(bot - top, 1), 0, 1)
        grad = (1.13 - 0.33 * t)[:, None, None]
    body = body * grad
    # Faces: rim inside silhouette. Top/left rim catches light,
    # bottom/right rim is the dark side face of the raised object.
    dist_in = ndimage.distance_transform_edt(mask)
    outside = ~mask
    near_top = np.zeros_like(mask); near_top[1:] = outside[:-1]
    near_left = np.zeros_like(mask); near_left[:, 1:] = outside[:, :-1]
    near_bot = np.zeros_like(mask); near_bot[:-1] = outside[1:]
    near_right = np.zeros_like(mask); near_right[:, :-1] = outside[:, 1:]
    rim = mask & (dist_in <= 2.6)
    lit_rim = rim & (near_top | near_left) & ~(near_bot | near_right)
    dark_face = mask & (dist_in <= 4.2) & (near_bot | near_right)
    # Side face strength fades with distance from the edge.
    face_t = np.clip(1 - (dist_in - 1) / 3.4, 0, 1) * dark_face
    body = body * (1 - face_t[..., None] * 0.34) \
        + np.array([64, 42, 26.0]) * (face_t[..., None] * 0.16)
    body[lit_rim] = body[lit_rim] * 0.62 + np.array([255, 240, 205.0]) * 0.38
    out[mask] = np.clip(body[mask], 0, 255)
    return out, out_alpha


def full_solid(rgb, alpha, winter):
    """Wall/roof/water tile: calm + top light, warm lower/right face."""
    out = calm_floor(rgb, alpha, winter, wrap=True)
    # calm_floor may flatten a green roof to grass patches; restore
    # some structure contrast for solids.
    out = out * 0.82 + lift_blacks(warm_grade(rgb)) * 0.18
    grad = np.linspace(1.06, 0.90, TILE)[:, None, None]
    out = out * grad
    out[-3:] *= np.array([0.87, 0.82, 0.79])   # lower face
    out[:, -3:] *= np.array([0.92, 0.89, 0.87])  # right face
    out[:2] = out[:2] * 0.84 + np.array([255, 240, 205.0]) * 0.16  # top rim
    out[:, :2] = out[:, :2] * 0.88 + np.array([255, 240, 205.0]) * 0.12
    return np.clip(out, 0, 255)


# ------------------------------------------------------------ atlases
def physics_tiles():
    """atlas path -> set of physics (solid) tile coords, from the tres."""
    tres = (ROOT / "tilemaps/tileset.tres").read_text()
    ext = {i: p.replace("res://", "")
           for p, i in re.findall(r'path="([^"]+)" id="([^"]+)"', tres)}
    result = {}
    parts = re.split(r'\[sub_resource type="TileSetAtlasSource" id="[^"]+"\]', tres)
    for body in parts[1:]:
        m = re.search(r'texture = ExtResource\("([^"]+)"\)', body)
        if not m or m.group(1) not in ext:
            continue
        phys = {(int(a), int(b)) for a, b in
                re.findall(r'^(\d+):(\d+)/0/physics', body, re.M)}
        result[ext[m.group(1)]] = phys
    return result


def grade_atlas(rel, obstacles, ref_rel, stride, solids, force, check):
    path = ROOT / rel
    im, marker = load(path)
    arr = np.nan_to_num(np.array(im).astype(float))
    rgb, alpha = arr[..., :3], arr[..., 3]
    winter = "/winter/" in rel
    ring = (np.abs(rgb - np.array([8, 8, 10.0])).max(-1) < 14) & (alpha > 200)
    if check:
        print(f"{rel}: baked-ring px={int(ring.sum())} marker={marker}")
        return int(ring.sum())
    if marker == MARKER_VALUE and not force:
        print(f"{rel}: already graded, skipped")
        return 0
    ref = None
    if ref_rel:
        ref = np.array(load(ROOT / ref_rel)[0]).astype(float)
    cols = (im.width + stride - TILE) // stride
    rows = (im.height + stride - TILE) // stride
    obstacle_set = set(obstacles)
    out_rgb, out_alpha = rgb.copy(), alpha.copy()
    stats = collections.Counter()
    for ty in range(rows):
        for tx in range(cols):
            x0, y0 = tx * stride, ty * stride
            tile = rgb[y0:y0 + TILE, x0:x0 + TILE]
            talpha = alpha[y0:y0 + TILE, x0:x0 + TILE]
            if (talpha > 200).sum() < 40:
                continue
            if (tile.max(-1) < 30).mean() > 0.9:
                stats["blank-black skipped"] += 1
                continue
            if (tx, ty) in obstacle_set:
                # Inpaint every near-black pixel (baked ring + dark
                # line art) from neighbours, then measure the
                # silhouette on the cleaned tile: green canopy on
                # green grass still separates by texture distance
                # once the ring is gone.
                hole = ((np.abs(tile - np.array([8, 8, 10.0])).max(-1) < 16)
                        | (tile.max(-1) < 18)) & (talpha > 40)
                clean = inpaint(tile, hole, talpha) if hole.any() else tile.copy()
                if (talpha > 200).mean() > 0.8:
                    talpha = talpha.copy()
                    talpha[hole] = 255  # semi-transparent ring -> ground
                ellipse = ELLIPSE_OVERRIDES.get((rel, tx, ty))
                if ellipse:
                    cx, cy, rx, ry = ellipse
                    yy, xx = np.mgrid[0:TILE, 0:TILE]
                    mask = ((xx - cx) / (rx - 5)) ** 2 + \
                        ((yy - cy) / (ry - 6)) ** 2 <= 1
                else:
                    mask = silhouette(clean, talpha)
                    if ref is not None:
                        rtile = ref[y0:y0 + TILE, x0:x0 + TILE]
                        ralpha = ref[y0:y0 + TILE, x0:x0 + TILE, 3]
                        rhole = (rtile[..., :3].max(-1) < 18) & (ralpha > 40)
                        rclean = inpaint(rtile[..., :3], rhole, ralpha)
                        mask = ndimage.binary_closing(
                            mask | silhouette(rclean, ralpha),
                            structure=np.ones((5, 5)))
                        mask = ndimage.binary_fill_holes(mask)
                    if mask.sum() < 700 and (tile.max(-1) < 22).mean() > 0.25:
                        # Near-black object (summer pine): silhouette
                        # is the black mass itself, closed and filled.
                        black = (tile.max(-1) < 22) & (talpha > 40)
                        blob = ndimage.binary_fill_holes(
                            ndimage.binary_closing(
                                black, structure=np.ones((9, 9))))
                        lab, n = ndimage.label(blob)
                        if n > 1:
                            sizes = ndimage.sum(blob, lab, range(1, n + 1))
                            blob = lab == (np.argmax(sizes) + 1)
                        mask = ndimage.binary_erosion(blob, iterations=3)
                    elif mask.sum() < 200:
                        ring_mask = mask_from_ring(tile, talpha)
                        if ring_mask is not None:
                            mask = ring_mask
                # Dark objects (near-black pine): body from the
                # original with blacks lifted, not from the inpaint
                # (which would fill it with ground colour).
                dark_frac = (hole & mask).sum() / max(mask.sum(), 1)
                body_rgb = tile if dark_frac > 0.35 else None
                # Dark desaturated contour band just outside the
                # silhouette (winter redraws) -> ground inpaint.
                band = ndimage.binary_dilation(mask, iterations=6) & ~mask
                dark_band = band & (lum(clean) < 78) & \
                    ((clean.max(-1) - clean.min(-1)) < 34) & (talpha > 40)
                if dark_band.any():
                    clean = inpaint(clean, dark_band, talpha)
                    if (talpha > 200).mean() > 0.8:
                        talpha = talpha.copy()
                        talpha[dark_band] = 255
                graded, galpha = volume_object(clean, talpha, mask, winter,
                                               body_rgb=body_rgb)
                stats["obstacle"] += 1
            elif (tx, ty) in solids:
                hole = (np.abs(tile - np.array([8, 8, 10.0])).max(-1) < 16) \
                    & (talpha > 200)
                clean = inpaint(tile, hole, talpha) if hole.any() else tile.copy()
                graded = full_solid(clean, talpha, winter)
                galpha = talpha
                stats["full-solid"] += 1
            else:
                hole = (np.abs(tile - np.array([8, 8, 10.0])).max(-1) < 16) \
                    & (talpha > 200)
                clean = inpaint(tile, hole, talpha) if hole.any() else tile.copy()
                graded = calm_floor(clean, talpha, winter, wrap=True)
                graded = lift_blacks(graded)
                galpha = talpha
                stats["floor"] += 1
            graded = lift_blacks(np.clip(graded, 0, 255))
            out_rgb[y0:y0 + TILE, x0:x0 + TILE] = np.clip(graded, 0, 255)
            out_alpha[y0:y0 + TILE, x0:x0 + TILE] = np.clip(galpha, 0, 255)
    result = np.dstack([out_rgb, out_alpha]).astype(np.uint8)
    save(Image.fromarray(result, "RGBA"), path)
    print(f"{rel}: {dict(stats)} ring removed={int(ring.sum())}px")
    return 0


# ------------------------------------------------------------ sprites
def grade_sprite(path, force, check):
    im, marker = load(path)
    arr = np.nan_to_num(np.array(im).astype(float))
    rgb, alpha = arr[..., :3], arr[..., 3]
    opaque = alpha >= 128
    near_clear = ndimage.binary_dilation(~opaque, iterations=2) & opaque
    if check:
        # Black contour = near-black AND desaturated; the warm dark
        # shade we recolour to (R clearly above B) is not a contour.
        edge_black = near_clear & (rgb.max(-1) < 48) & \
            ((rgb.max(-1) - rgb.min(-1)) < 14)
    else:
        edge_black = near_clear & (rgb.max(-1) < 52)
    if check:
        if edge_black.any():
            print(f"{path.relative_to(ROOT)}: edge-black px={int(edge_black.sum())}")
        return int(edge_black.sum())
    if marker == MARKER_VALUE and not force:
        return 0
    if not edge_black.any():
        # Still stamp the marker so --check is meaningful.
        save(im, path)
        return 0
    # Warm dark shade of the nearest non-black opaque neighbour.
    donor = opaque & (rgb.max(-1) >= 52)
    _, idx = ndimage.distance_transform_edt(~donor, return_indices=True)
    nearest = rgb[idx[0], idx[1]]
    warm_dark = np.clip(nearest * np.array([0.62, 0.48, 0.34])
                        + np.array([38, 18, 6.0]), 0, 255)
    rgb[edge_black] = warm_dark[edge_black]
    save(Image.fromarray(np.dstack([rgb, alpha]).astype(np.uint8), "RGBA"), path)
    print(f"{path.relative_to(ROOT)}: edge-black recoloured={int(edge_black.sum())}px")
    return int(edge_black.sum())


def main():
    check = "--check" in sys.argv
    force = "--force" in sys.argv
    solids_by_atlas = physics_tiles()
    bad = 0
    for rel, (obstacles, ref_rel, stride) in ATLASES.items():
        base = rel.replace("winter/", "")
        solids = solids_by_atlas.get(base, set()) - set(obstacles)
        bad += grade_atlas(rel, obstacles, ref_rel, stride, solids, force, check)
    seen = set()
    for pattern in SPRITE_GLOBS:
        for path in sorted(ROOT.glob(pattern)):
            if path in seen:
                continue
            seen.add(path)
            bad += grade_sprite(path, force, check)
    if check:
        print("CHECK FAILED: black contour remains" if bad else "CHECK OK")
        return 1 if bad else 0
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
