#!/usr/bin/env python3
"""Usage: put the Creative Studio raw JPGs (plane_side_raw.jpg,
plane_top_raw.jpg) next to this script and run it; it writes
plane_side.png / plane_top.png for sprites/. Chroma-key the Creative Studio plane sprites (magenta/pink background),
erase the small baked propeller blades on the top view (the game animates
its own propeller part), crop, resize and save PNGs with alpha."""
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage


def key_out(im: Image.Image) -> Image.Image:
    a = np.asarray(im).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # Magenta/pink background: red and blue high, green far below both.
    # The plane (orange/white/teal/navy) never satisfies this.
    bg_like = (r > 130) & (b > 80) & (g < r - 55) & (g < b - 25)
    # Only background connected to the border is removed, so any similar
    # colour enclosed by the plane outline would survive.
    labels, _ = ndimage.label(bg_like)
    border = np.unique(np.concatenate([
        labels[0, :], labels[-1, :], labels[:, 0], labels[:, -1]]))
    bg = np.isin(labels, border[border != 0])
    # Soft edge: distance-based alpha near the key colour.
    dist = np.sqrt(((a - np.array([235, 40, 200])) ** 2).sum(axis=2))
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    edge = (~bg) & (dist < 150)
    alpha[edge] = np.clip((dist[edge] - 40) / 110 * 255, 0, 255).astype(np.uint8)
    out = np.dstack([np.asarray(im), alpha])
    img = Image.fromarray(out, "RGBA")
    # Erode 1px to kill the pink fringe, then feather slightly.
    a_ch = img.getchannel("A").filter(ImageFilter.MinFilter(3))
    a_ch = a_ch.filter(ImageFilter.GaussianBlur(0.7))
    img.putalpha(a_ch)
    # Despill: pull remaining pink cast toward neutral on semi pixels.
    arr = np.asarray(img).astype(np.int16)
    semi = (arr[..., 3] > 0) & (arr[..., 3] < 250)
    spill = semi & (arr[..., 0] > arr[..., 1] + 40) & (arr[..., 2] > arr[..., 1] + 25)
    arr[spill, 0] = arr[spill, 1] + 40
    arr[spill, 2] = arr[spill, 1] + 25
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def finish(img: Image.Image, max_w: int, path: str) -> None:
    bbox = img.getchannel("A").getbbox()
    img = img.crop(bbox)
    pad = 8
    canvas = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2), (0, 0, 0, 0))
    canvas.alpha_composite(img, (pad, pad))
    img = canvas
    if img.width > max_w:
        img = img.resize((max_w, round(img.height * max_w / img.width)), Image.LANCZOS)
    img.save(path, optimize=True)
    print(path, img.size)


# Side view (1280x720, pink textured background).
side = Image.open("plane_side_raw.jpg").convert("RGB")
finish(key_out(side), 1024, "plane_side.png")

# Top view (1024x1024, pure magenta). Erase the baked propeller blades:
# they sit right of the nose, above and below the fuselage band.
top = Image.open("plane_top_raw.jpg").convert("RGB")
px = top.load()
for y in range(top.height):
    for x in range(int(top.width * 0.795), top.width):
        # keep the spinner/fuselage band, magenta-out the blade zones
        if y < top.height * 0.455 or y > top.height * 0.565:
            px[x, y] = (249, 8, 243)
top_keyed = key_out(top)
# Erase the remaining baked blade stubs beside the spinner (measured on
# the 730x817 keyed sprite; the game draws its own animated propeller).
arr = np.asarray(top_keyed).copy()
arr[0:380, 665:706, 3] = 0
arr[438:, 665:706, 3] = 0
finish(Image.fromarray(arr, "RGBA"), 768, "plane_top.png")
