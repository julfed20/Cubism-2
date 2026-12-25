#!/usr/bin/env python3
"""Compose ROOTRING promo art (icon, avatar, banners) from the game's
own menu sprites/background/logo -- no generated stand-in art.
Usage: python3 tools/compose_promo.py <out_dir>
Writes icon masters + winter/warm banner sets into <out_dir>."""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/rootring-promo-out"
os.makedirs(OUT, exist_ok=True)

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def load(rel):
    return Image.open(os.path.join(REPO, rel)).convert("RGBA")


def cover(img, w, h):
    scale = max(w / img.width, h / img.height)
    img = img.resize((round(img.width * scale), round(img.height * scale)),
                     Image.LANCZOS)
    x = (img.width - w) // 2
    y = (img.height - h) // 2
    return img.crop((x, y, x + w, y + h))


def place(base, sprite, cx, bottom, height):
    scale = height / sprite.height
    sprite = sprite.resize((round(sprite.width * scale), round(height)),
                           Image.LANCZOS)
    base.alpha_composite(sprite, (round(cx - sprite.width / 2),
                                  round(bottom - sprite.height)))
    return sprite


def tagline(base, text, cx, cy, size, fill):
    font = ImageFont.truetype(FONT, size)
    draw = ImageDraw.Draw(base)
    box = draw.textbbox((0, 0), text, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    pad_x, pad_y = size * 0.9, size * 0.42
    draw.rounded_rectangle(
        [cx - tw / 2 - pad_x, cy - th / 2 - pad_y,
         cx + tw / 2 + pad_x, cy + th / 2 + pad_y],
        radius=(th + 2 * pad_y) / 2, fill=fill)
    draw.text((cx - tw / 2 - box[0], cy - th / 2 - box[1]), text,
              font=font, fill=(255, 255, 255, 255))


def banner(w, h, season):
    bg = cover(load(f"sprites/ui/menu_bg_{season}.jpg"), w, h)
    hero = load("sprites/ui/menu_hero_winter.png" if season == "winter"
                else "sprites/ui/menu_hero.png")
    boss = load("sprites/ui/menu_boss_winter.png" if season == "winter"
                else "sprites/ui/menu_boss.png")
    logo = load("sprites/ui/rootring_logo.png")
    square = w <= h * 1.1
    # Characters flank the logo, feet on the bottom edge.
    place(bg, hero, w * (0.17 if not square else 0.20), h * 1.01,
          h * (0.78 if not square else 0.44))
    place(bg, boss, w * (0.84 if not square else 0.80), h * 1.01,
          h * (0.86 if not square else 0.48))
    logo_w = w * (0.62 if square else 0.44)
    logo_h = logo.height * logo_w / logo.width
    logo = logo.resize((round(logo_w), round(logo_h)), Image.LANCZOS)
    logo_y = h * (0.03 if square else 0.02)
    bg.alpha_composite(logo, (round(w / 2 - logo_w / 2), round(logo_y)))
    if season == "winter":
        tagline(bg, "NEW YEAR  •  KORYAGI IN SNOW", w / 2,
                logo_y + logo_h + h * 0.045, max(20, round(h * 0.042)),
                (178, 34, 34, 235))
    else:
        tagline(bg, "ARENA SURVIVAL  •  KORYAGI", w / 2,
                logo_y + logo_h + h * 0.045, max(20, round(h * 0.042)),
                (46, 110, 52, 235))
    return bg.convert("RGB")


def icon_master(size=1024):
    """Evergreen icon: warm forest, hero left, koryaga boss right,
    both huge so the pair reads at 32 px. No text."""
    bg = cover(load("sprites/ui/menu_bg_warm.jpg"), size, size)
    hero = load("sprites/ui/menu_hero.png")
    boss = load("sprites/ui/menu_boss.png")
    place(bg, boss, size * 0.72, size * 1.02, size * 0.92)
    place(bg, hero, size * 0.27, size * 1.02, size * 0.94)
    return bg


def main():
    master = icon_master(1024)
    master.convert("RGB").save(os.path.join(OUT, "avatar-1024x1024.png"))
    master.resize((512, 512), Image.LANCZOS).convert("RGB").save(
        os.path.join(OUT, "icon.png"))
    master.resize((192, 192), Image.LANCZOS).convert("RGB").save(
        os.path.join(OUT, "icon_192.png"))
    # Adaptive icon: background = blurred forest, foreground =
    # characters inside the central safe zone on transparency.
    bg = cover(load("sprites/ui/menu_bg_warm.jpg"), 432, 432)
    bg = bg.filter(ImageFilter.GaussianBlur(6))
    bg.convert("RGB").save(os.path.join(OUT, "icon_adaptive_background.png"))
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    place(fg, load("sprites/ui/menu_boss.png"), 432 * 0.70, 432 * 0.94,
          432 * 0.66)
    place(fg, load("sprites/ui/menu_hero.png"), 432 * 0.30, 432 * 0.94,
          432 * 0.68)
    fg.save(os.path.join(OUT, "icon_adaptive_foreground.png"))

    for season in ("winter", "warm"):
        for name, (w, h) in {
            "1920x1080": (1920, 1080),
            "itch-1260x1000": (1260, 1000),
            "itch-630x500": (630, 500),
            "square-1080x1080": (1080, 1080),
        }.items():
            img = banner(w, h, season)
            img.save(os.path.join(OUT, f"rootring-{season}-{name}.jpg"),
                     quality=92)
            print("wrote", season, name)
    print("icon + avatar written to", OUT)


if __name__ == "__main__":
    main()
