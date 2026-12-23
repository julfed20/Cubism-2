#!/usr/bin/env python3
"""Downscale oversized textures to ~2x their on-screen size.

2026-12-23 optimization sprint: several generated sheets were far
larger than anything the game displays (portal frame 443 px shown at
~76 world px, HUD icon cells 443 px shown at ~96 px, lobby background
a 2.8 MB PNG).  That costs download size, VRAM and texture-cache
bandwidth on phones for zero visible gain.  Sizes below keep roughly
2x headroom over the display size so the art stays crisp at combat
zoom 1.5 on a 2400x1080 phone.

Idempotent: a file already at or below its cap is left alone (except
the lobby PNG -> JPG conversion, which runs once).  Run from the repo
root, then re-import in Godot (headless --import) so .import files
and mipmaps refresh.
"""

import os
import sys

from PIL import Image

# path -> (max width, max height).  Aspect ratio is preserved; the
# sheets are exact grids, so the caps are exact grid multiples.
CAPS = {
    # 4x2 sheet, frame 256x256 (portal radius 38 world px).
    "sprites/effects/portal_animation.png": (1024, 512),
    # 4x2 sheet, cell 256x256 (action button icon ~96 px).
    "sprites/ui/mobile_controls_icons.png": (1024, 512),
    # 6-frame sheet, frame 181x362; player.gd slash scale doubled.
    "sprites/effects/melee_slash_sheet.png": (1086, 362),
    # Map card preview, displayed ~500x225.
    "sprites/maps/city_preview.png": (800, 360),
    # Mode cards, displayed ~500x220; lossless re-encode only.
    "sprites/modes/battle_royale.png": (512, 288),
    "sprites/modes/classic.png": (512, 288),
}

LOBBY_PNG = "sprites/lobby_bg.png"
LOBBY_JPG = "sprites/lobby_bg.jpg"
LOBBY_SIZE = (1600, 900)  # full-screen backdrop, no alpha needed


def shrink(path, cap):
    before = os.path.getsize(path)
    with Image.open(path) as im:
        if im.width <= cap[0] and im.height <= cap[1]:
            # Still re-encode losslessly; generated PNGs carry slack.
            im.save(path, optimize=True)
        else:
            im.resize(cap, Image.LANCZOS).save(path, optimize=True)
    after = os.path.getsize(path)
    print(f"{path}: {before // 1024} KB -> {after // 1024} KB")


def main():
    if not os.path.isdir("sprites"):
        sys.exit("run from the repo root")
    for path, cap in CAPS.items():
        shrink(path, cap)
    if os.path.exists(LOBBY_PNG):
        before = os.path.getsize(LOBBY_PNG)
        with Image.open(LOBBY_PNG) as im:
            im.convert("RGB").resize(LOBBY_SIZE, Image.LANCZOS).save(
                LOBBY_JPG, quality=86, optimize=True
            )
        os.remove(LOBBY_PNG)
        if os.path.exists(LOBBY_PNG + ".import"):
            os.remove(LOBBY_PNG + ".import")
        print(f"{LOBBY_PNG} -> {LOBBY_JPG}: {before // 1024} KB -> "
              f"{os.path.getsize(LOBBY_JPG) // 1024} KB")


if __name__ == "__main__":
    main()
