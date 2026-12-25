#!/usr/bin/env python3
"""Compose layered ROOTRING menu art (owner: menu must be ALIVE, not a
static photo, and match the approved mockup composition).

Layers written to sprites/ui/:
  menu_bg_winter.jpg / menu_bg_warm.jpg  painted empty clearings
      (generated in the mockup style: fir + garland + gifts winter,
      mushroom ring warm; no characters/logo/buttons baked in)
  menu_logo.png          root-ring ROOTRING logo cut from the approved
                         mockup (sky-colour flood alpha)
  menu_hero_winter.png   hero with shotgun, Santa hat + scarf (alpha)
  menu_hero.png          hero with shotgun (alpha)
Boss layers come from tools/slice_koryaga_studio.py
(menu_boss_winter.png / menu_boss.png).  Sources live in tools/ so the
art is reproducible.
"""
import os
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
UI = os.path.join(ROOT, "sprites", "ui")


def key_magenta(img):
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    alpha = np.clip((np.minimum(r, b) - g - 30) * -4 + 255, 0, 255)
    alpha = np.where((r > 150) & (b > 150) & (g < 120), 0, alpha)
    out = np.dstack([a, alpha]).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    bbox = im.getbbox()
    return im.crop(bbox) if bbox else im


def sky_alpha(img):
    """Transparent where sky-coloured (bright blue/white) and connected
    to the border — keeps the wooden logo ring and letters intact."""
    rgb = np.asarray(img.convert("RGB")).astype(np.int16)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    sky = ((b > r + 25) & (b > 140)) | ((r > 205) & (g > 205) & (b > 205))
    h, w = sky.shape
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if sky[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if sky[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and sky[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    alpha = Image.fromarray(np.where(bg, 0, 255).astype(np.uint8))
    alpha = alpha.filter(ImageFilter.GaussianBlur(1.0))
    out = img.convert("RGBA")
    out.putalpha(alpha)
    bbox = out.getbbox()
    return out.crop(bbox) if bbox else out


def save(img, name, quality=None):
    path = os.path.join(UI, name)
    if quality:
        img.convert("RGB").save(path, quality=quality)
    else:
        img.save(path)
    print(path, img.size)


def main():
    mockup = Image.open(os.path.join(TOOLS, "menu_mockup_source.png"))
    save(sky_alpha(mockup.crop((880, 0, 1540, 490))), "menu_logo.png")

    heroes = Image.open(os.path.join(TOOLS, "menu_hero_source.webp"))
    half = heroes.width // 2
    save(key_magenta(heroes.crop((0, 0, half, heroes.height))),
         "menu_hero_winter.png")
    save(key_magenta(heroes.crop((half, 0, heroes.width, heroes.height))),
         "menu_hero.png")

    for src, dst in (("menu_bg_winter_source.webp", "menu_bg_winter.jpg"),
                     ("menu_bg_warm_source.webp", "menu_bg_warm.jpg")):
        bg = Image.open(os.path.join(TOOLS, src))
        save(bg.resize((1920, round(1920 * bg.height / bg.width)),
                       Image.LANCZOS), dst, 88)


if __name__ == "__main__":
    main()
