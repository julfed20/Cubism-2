#!/usr/bin/env python3
"""Generate winter character sprite sheets with Santa hats painted in.

The hats are part of every character texture/frame -- there is no loose
hat sprite attached at runtime.  Each frame gets a fitted cap that
follows that frame's head position and animation: the crown replaces
the top of the helmet/head, the fur brim wraps the forehead and casts
a shadow on the face, the floppy tip and pompom sway with the pose,
and the death animations squash the hat into the collapsing body and
finally into red/white cubes among the debris.

Outputs (sprites/winter/characters/):
  hero_sheet.png                         hero idle/walk/dash
  zombie_{idle,walk,attack,death}.png    normal zombie
  runner_{idle,walk,attack,death}.png    runner (body tint baked in,
                                         swept-back hat)
  spitter_{idle,walk,attack,death}.png   spitter (body tint baked in,
                                         acid-stained hat)
  boss_{idle,walk,bat,throw,death}.png   zombie boss (torn hat)
  player.png, menu_zombie.png            main-menu characters

Frame layouts and sizes are identical to the summer sheets, so the
game only swaps textures/SpriteFrames in December-January.  Run from
the repo root:

    python3 tools/generate_winter_character_sprites.py
"""
from __future__ import annotations

import math
import os
import random

from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "sprites", "winter", "characters")
SS = 4  # supersampling for smooth pixel-art edges

INK = (18, 28, 48, 255)
RED_DARK = (140, 52, 50, 255)
RED = (198, 80, 74, 255)
RED_LIGHT = (222, 110, 100, 255)
RED_PALE = (240, 150, 138, 255)
FUR_DARK = (168, 190, 214, 255)
FUR = (226, 238, 250, 255)
FUR_LIGHT = (252, 254, 255, 255)
GOLD = (255, 196, 48, 255)
GOLD_DARK = (176, 112, 16, 255)


def _s(points):
    return [(x * SS, y * SS) for x, y in points]


def _curve(points, samples=10):
    """Catmull-Rom spline through points, for fabric silhouettes."""
    pts = [points[0]] + list(points) + [points[-1]]
    out = []
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for j in range(samples):
            t = j / samples
            t2, t3 = t * t, t * t * t
            out.append(tuple(
                0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t
                       + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                       + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3)
                for k in (0, 1)))
    out.append(points[-1])
    return out


class Canvas:
    """Supersampled transparent overlay composited onto one frame."""

    def __init__(self, size):
        self.size = size
        self.img = Image.new("RGBA", (size[0] * SS, size[1] * SS),
                             (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img, "RGBA")

    def poly(self, points, fill, outline=None, width=1.4):
        pts = _s(points)
        self.d.polygon(pts, fill=fill)
        if outline is not None:
            self.d.line(pts + [pts[0]], fill=outline,
                        width=max(1, round(width * SS)), joint="curve")

    def line(self, points, fill, width=1.2):
        self.d.line(_s(points), fill=fill,
                    width=max(1, round(width * SS)), joint="curve")

    def ellipse(self, box, fill, outline=None, width=1.2):
        b = [v * SS for v in box]
        self.d.ellipse(b, fill=fill, outline=outline,
                       width=max(1, round(width * SS)))

    def circle(self, center, radius, fill, outline=None, width=1.2):
        cx, cy = center
        self.ellipse([cx - radius, cy - radius, cx + radius, cy + radius],
                     fill, outline, width)

    def paste_onto(self, frame):
        overlay = self.img.resize(self.size, Image.LANCZOS)
        frame.alpha_composite(overlay)
        return frame


def _fur_brim(c, cx, y, half, thick, tilt=0.0, seed=1, stain=None,
              corner=None):
    """Scalloped fur band wrapping the forehead, thicker at the sides
    where it turns around the head.  y is the band centre."""
    rng = random.Random(seed)
    left, right = cx - half, cx + half
    # Cube-head geometry: the brim wraps two planes of the head.  The
    # side plane (left of the head's vertical edge, `corner`) sits
    # higher and darker; the front plane runs level across the brow.
    # Without a corner it falls back to a plain arched band.
    side_y = y - thick * 0.38 if corner is not None else y
    # Side wraps first (darker, behind the front band).
    for sx, sy in ((left, side_y), (right, y)):
        c.ellipse([sx - thick * 0.38, sy - thick * 0.55,
                   sx + thick * 0.38, sy + thick * 0.85],
                  FUR_DARK, INK, 1.0)
    if corner is not None:
        top = [(left, side_y - thick * 0.34),
               ((left + corner) / 2, side_y - thick * 0.46),
               (corner, y - thick * 0.50),
               ((corner + right) / 2, y - thick * 0.54),
               (right, y - thick * 0.42)]
        bottom = [(right, y + thick * 0.30),
                  ((corner + right) / 2, y + thick * 0.46),
                  (corner, y + thick * 0.42),
                  ((left + corner) / 2, side_y + thick * 0.42),
                  (left, side_y + thick * 0.34)]
    else:
        top = _curve([(left, y - tilt - thick * 0.42),
                      (cx - half * 0.45, y - thick * 0.58),
                      (cx + half * 0.45, y - thick * 0.58),
                      (right, y + tilt - thick * 0.42)])
        bottom = _curve([(right, y + tilt + thick * 0.30),
                         (cx + half * 0.45, y + thick * 0.52),
                         (cx - half * 0.45, y + thick * 0.52),
                         (left, y - tilt + thick * 0.30)])
    c.poly(top + bottom, FUR, INK, 1.25)
    if corner is not None:
        # Shade the side-plane segment and mark the head's edge with
        # a fur tuft on the corner, like the cube edge below it.
        c.poly([(left, side_y - thick * 0.34), (corner, y - thick * 0.50),
                (corner, y + thick * 0.42),
                (left, side_y + thick * 0.34)], (150, 178, 205, 130))
        c.line([(corner, y - thick * 0.50), (corner, y + thick * 0.42)],
               FUR_DARK, 0.9)
    # Fur scallops along the lower edge, following the two planes.
    steps = max(5, int(half * 2 / (thick * 0.85)))
    for i in range(steps + 1):
        t = i / steps
        x = left + 2 * half * t
        if corner is not None and x < corner:
            u = (x - left) / max(1.0, corner - left)
            yy = side_y + (y - side_y) * u + thick * 0.36
        else:
            yy = y + thick * (0.34 + 0.08 * math.sin(t * math.pi)) \
                + tilt * (2 * t - 1)
        r = thick * (0.24 + 0.04 * rng.random())
        c.circle((x, yy), r, FUR_LIGHT if i % 2 else FUR)
    if corner is not None:
        c.circle((corner, y + thick * 0.08), thick * 0.34, FUR_LIGHT)
        c.line([(left + half * 0.10, side_y - thick * 0.28),
                (corner, y - thick * 0.42)], FUR_LIGHT, thick * 0.20)
        c.line([(corner, y - thick * 0.42),
                (right - half * 0.10, y - thick * 0.34)],
               FUR_LIGHT, thick * 0.20)
    else:
        c.line(_curve([(left + half * 0.12, y - thick * 0.34 - tilt * 0.8),
                       (cx, y - thick * 0.50),
                       (right - half * 0.12, y - thick * 0.34 + tilt * 0.8)]),
               FUR_LIGHT, thick * 0.22)
    # Short fur strokes.
    for _ in range(int(half * 1.1)):
        x = cx + rng.uniform(-half, half) * 0.94
        base_y = side_y if (corner is not None and x < corner) else y
        yy = base_y + rng.uniform(-0.25, 0.35) * thick
        c.line([(x, yy), (x + rng.uniform(-1, 1), yy + thick * 0.22)],
               FUR_DARK, 0.55)
    if stain is not None:  # acid drips eating into the fur (spitter)
        for dx, length in ((-0.55, 0.35), (0.18, 0.55), (0.68, 0.28)):
            x = cx + dx * half
            c.poly([(x - thick * 0.16, y + thick * 0.1),
                    (x + thick * 0.16, y + thick * 0.1),
                    (x + thick * 0.05, y + thick * (0.45 + length)),
                    (x, y + thick * (0.62 + length)),
                    (x - thick * 0.05, y + thick * (0.45 + length))],
                   stain)
            c.circle((x, y + thick * (0.55 + length)), thick * 0.13, stain)


def _pompom(c, center, radius, seed=2, tint_bottom=None):
    rng = random.Random(seed)
    cx, cy = center
    c.circle(center, radius, FUR, INK, 1.15)
    for _ in range(9):
        ang = rng.uniform(0, math.tau)
        dist = rng.uniform(0, radius * 0.55)
        x, y = cx + math.cos(ang) * dist, cy + math.sin(ang) * dist
        c.circle((x, y), radius * rng.uniform(0.30, 0.45),
                 FUR_LIGHT if rng.random() < 0.6 else FUR)
    c.arc_shadow(center, radius)
    if tint_bottom is not None:
        c.ellipse([cx - radius * 0.8, cy + radius * 0.25,
                   cx + radius * 0.8, cy + radius * 0.95], tint_bottom)


def _canvas_arc_shadow(self, center, radius):
    cx, cy = center
    self.d.arc([(cx - radius * 0.82) * SS, (cy - radius * 0.82) * SS,
                (cx + radius * 0.82) * SS, (cy + radius * 0.82) * SS],
               start=25, end=150, fill=FUR_DARK,
               width=max(1, round(radius * 0.16 * SS)))


Canvas.arc_shadow = _canvas_arc_shadow



def _plane_shade(c, corner, top_y, brim_y):
    """Shade the crown by the head's cube planes: darker side plane
    left of the head's vertical edge, lit front plane right of it.
    Masked by the crown's own alpha so nothing spills outside."""
    alpha = c.img.getchannel("A")
    for x0, x1, color, strength in (
            (0, corner, (64, 8, 22), 0.45),
            (corner, c.size[0], (255, 130, 118), 0.20)):
        region = Image.new("L", c.img.size, 0)
        ImageDraw.Draw(region).rectangle(
            [x0 * SS, max(0, top_y - 1) * SS, x1 * SS, brim_y * SS],
            fill=255)
        mask = ImageChops.multiply(alpha, region)
        layer = Image.new("RGBA", c.img.size, color + (255,))
        layer.putalpha(mask.point(lambda a: int(a * strength)))
        c.img.alpha_composite(layer)
    c.d = ImageDraw.Draw(c.img, "RGBA")


def draw_hat(frame, cx, brim_y, half, crown_h, tip_side=1, tip_drop=0.45,
             sway=0.0, squash=1.0, seed=1, style="normal", head=None):
    """Paint a fitted Santa hat into one frame.

    head=(left, right, corner) is the head's own geometry in frame
    pixels: the brim spans exactly the head width and wraps its two
    cube planes, split at the head's vertical edge `corner`.  Without
    head, cx/half describe the brim directly.  crown_h is how far the
    crown rises above the brim; the tip flops to tip_side and drops
    by tip_drop * crown_h.  squash < 1 flattens the hat for death
    frames.  style: hero|normal|runner|spitter|boss|menu.
    """
    corner = None
    if head is not None:
        head_left, head_right, corner = head
        cx = (head_left + head_right) / 2
        half = (head_right - head_left) / 2 + 0.8
    c = Canvas(frame.size)
    thick = max(3.0, half * 0.26) * (0.75 + 0.25 * squash)
    top_y = brim_y - crown_h * squash
    tip_x = cx + tip_side * (half + crown_h * (0.16 if style != "runner"
                                               else 0.34) + sway)
    tip_y = top_y + crown_h * tip_drop * squash + abs(sway) * 0.35
    pom_r = max(3.1, half * 0.25) * (0.8 + 0.2 * squash)

    # Contact shadow the brim casts on the forehead/face.
    c.poly(_curve([(cx - half * 0.96, brim_y + thick * 0.28),
                   (cx, brim_y + thick * 0.85),
                   (cx + half * 0.96, brim_y + thick * 0.28),
                   (cx + half * 0.80, brim_y + thick * 0.95),
                   (cx, brim_y + thick * 1.12),
                   (cx - half * 0.80, brim_y + thick * 0.95)]),
           (10, 18, 34, 58))

    # Crown silhouette: rises from the far side of the brim, folds over
    # and flops down to the pompom.  The near base tucks behind the fur.
    far_x = cx - tip_side * half * 0.98
    near_x = cx + tip_side * half * 0.98
    crown = _curve([
        (far_x, brim_y - thick * 0.10),
        (cx - tip_side * half * 0.80, top_y + crown_h * 0.42 * squash),
        (cx - tip_side * half * 0.34, top_y + crown_h * 0.08 * squash),
        (cx + tip_side * half * 0.16, top_y + crown_h * 0.14 * squash),
        (tip_x - tip_side * pom_r * 0.70, tip_y - pom_r * 0.72),
        (tip_x - tip_side * pom_r * 0.10, tip_y + pom_r * 0.30),
        (cx + tip_side * half * 0.66, brim_y - crown_h * 0.20 * squash),
        (near_x, brim_y - thick * 0.05),
        (cx, brim_y + thick * 0.22),
    ], samples=6)
    c.poly(crown, RED, INK, 1.35)
    if corner is not None:
        _plane_shade(c, corner, top_y, brim_y)
        # Seam along the head's vertical edge, continuing it upward.
        c.line(_curve([(corner + 1.6, top_y + crown_h * 0.16 * squash),
                       (corner + 0.6, (top_y + brim_y) / 2),
                       (corner, brim_y - thick * 0.30)]),
               (96, 12, 26, 255), 1.0)
        c.line(_curve([(corner + 2.6, top_y + crown_h * 0.18 * squash),
                       (corner + 1.6, (top_y + brim_y) / 2),
                       (corner + 1.0, brim_y - thick * 0.30)]),
               RED_PALE, 0.7)
    # Shaded far side of the crown (the head's side plane).
    shade = _curve([
        (far_x, brim_y - thick * 0.10),
        (cx - tip_side * half * 0.72, top_y + crown_h * 0.34 * squash),
        (cx - tip_side * half * 0.30, top_y + crown_h * 0.16 * squash),
        (cx - tip_side * half * 0.34, brim_y + thick * 0.10),
        (far_x + tip_side * half * 0.10, brim_y + thick * 0.16),
    ])
    c.poly(shade, RED_DARK)
    # Lit fold running from the crown top into the flop.
    fold = _curve([
        (cx - tip_side * half * 0.05, top_y + crown_h * 0.16 * squash),
        (cx + tip_side * half * 0.48, top_y + crown_h * 0.24 * squash),
        (tip_x - tip_side * pom_r * 0.95, tip_y - pom_r * 0.28),
        (tip_x - tip_side * pom_r * 1.25, tip_y + pom_r * 0.30),
        (cx + tip_side * half * 0.30, brim_y - thick * 0.28),
        (cx - tip_side * half * 0.28, brim_y - thick * 0.20),
    ])
    c.poly(fold, RED_LIGHT)
    c.line(_curve([
        (cx + tip_side * half * 0.10, top_y + crown_h * 0.30 * squash),
        (cx + tip_side * half * 0.52, brim_y - thick * 0.55),
    ]), RED_DARK, 0.9)
    c.line(_curve([
        (cx - tip_side * half * 0.48, top_y + crown_h * 0.42 * squash),
        (cx - tip_side * half * 0.42, brim_y - thick * 0.45),
    ]), (96, 12, 26, 255), 0.9)
    # Snow dusting along the top of the crown.
    rng = random.Random(seed * 31 + 7)
    for _ in range(int(half * 0.32)):
        t = rng.random()
        x = cx + (t - 0.5) * half * 1.25
        y = top_y + crown_h * squash * (0.10 + 0.16 * abs(t - 0.45)) \
            + rng.uniform(-0.6, 1.2)
        c.circle((x, y), rng.uniform(0.55, 1.05), (244, 250, 255, 190))

    if style == "runner":
        # Cream speed stripe swept along the flop.
        c.line(_curve([
            (cx + tip_side * half * 0.05, top_y + crown_h * 0.34 * squash),
            (cx + tip_side * half * 0.55, top_y + crown_h * 0.44 * squash),
            (tip_x - tip_side * pom_r * 0.95, tip_y - pom_r * 0.05),
        ]), (255, 226, 168, 255), thick * 0.22)
    elif style in ("boss", "menu"):
        # Stitched patch: this hat has survived a few winters.
        px = (corner - half * 0.18) if corner is not None \
            else cx + tip_side * half * 0.16
        py = top_y + crown_h * 0.48 * squash
        pw, ph = half * 0.22, crown_h * 0.19 * squash
        c.poly([(px - pw / 2, py - ph / 2), (px + pw / 2, py - ph / 2 - 1),
                (px + pw / 2, py + ph / 2), (px - pw / 2, py + ph / 2 + 1)],
               (43, 92, 78, 255), INK, 0.8)
        for i in range(4):
            sx = px - pw / 2 + pw * (i + 0.5) / 4
            c.line([(sx, py - ph / 2 - 0.8), (sx, py - ph / 2 + 1.2)],
                   (240, 230, 190, 255), 0.65)
            c.line([(sx, py + ph / 2 - 1.2), (sx, py + ph / 2 + 0.8)],
                   (240, 230, 190, 255), 0.65)
    if style == "spitter":
        # Acid spots burned into the crown.
        for dx, dy, r in ((-0.35, 0.42, 0.09), (0.30, 0.36, 0.07),
                          (0.62, 0.55, 0.06)):
            c.circle((cx + dx * half, top_y + dy * crown_h * squash),
                     half * r, (116, 214, 64, 235))
            c.circle((cx + dx * half, top_y + dy * crown_h * squash),
                     half * r * 0.5, (190, 255, 120, 235))

    _fur_brim(c, cx, brim_y, half, thick,
              tilt=sway * 0.10, seed=seed, corner=corner,
              stain=(116, 214, 64, 235) if style == "spitter" else None)
    _pompom(c, (tip_x, tip_y), pom_r, seed=seed + 3,
            tint_bottom=(150, 220, 110, 150) if style == "spitter" else None)

    if style == "hero":
        # The miner's lamp stays, mounted on the fur brim.
        lx, ly = cx, brim_y - thick * 0.05
        r = thick * 0.52
        c.circle((lx, ly), r, GOLD_DARK, INK, 1.0)
        c.circle((lx, ly), r * 0.72, GOLD)
        c.circle((lx - r * 0.25, ly - r * 0.28), r * 0.30,
                 (255, 246, 190, 255))
    return c.paste_onto(frame)


def clear_region(frame, box):
    """Erase original pixels (old helmet / head top) before the hat."""
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    px = frame.load()
    for y in range(max(0, y0), min(frame.height, y1)):
        for x in range(max(0, x0), min(frame.width, x1)):
            px[x, y] = (0, 0, 0, 0)
    return frame


def tint(frame, factors):
    px = frame.load()
    for y in range(frame.height):
        for x in range(frame.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (min(255, int(r * factors[0])),
                            min(255, int(g * factors[1])),
                            min(255, int(b * factors[2])), a)
    return frame


def head_anchor(frame, region, predicate):
    """Bbox of head-coloured pixels inside region (x0,y0,x1,y1)."""
    x0, y0, x1, y1 = region
    px = frame.load()
    xs, ys = [], []
    for y in range(y0, min(y1, frame.height)):
        for x in range(x0, min(x1, frame.width)):
            r, g, b, a = px[x, y]
            if a > 40 and predicate(r, g, b):
                xs.append(x)
                ys.append(y)
    if not xs:
        return None
    return min(xs), min(ys), max(xs), max(ys)


def frames_of(sheet, fw, fh):
    img = Image.open(os.path.join(ROOT, sheet)).convert("RGBA")
    out = []
    for y in range(img.height // fh):
        for x in range(img.width // fw):
            out.append(img.crop((x * fw, y * fh, (x + 1) * fw,
                                 (y + 1) * fh)))
    return out, img.size


def save_sheet(frames, size, fw, fh, name):
    sheet = Image.new("RGBA", size, (0, 0, 0, 0))
    cols = size[0] // fw
    for i, frame in enumerate(frames):
        sheet.alpha_composite(frame, ((i % cols) * fw, (i // cols) * fh))
    os.makedirs(OUT, exist_ok=True)
    sheet.save(os.path.join(OUT, name))
    print("wrote", os.path.relpath(os.path.join(OUT, name), ROOT), size)


# ---------------------------------------------------------------- hero
def hero_sheet():
    frames, size = frames_of("sprites/hero_sheet.png", 96, 96)
    # Idle 4 / walk 8 / dash 2; pompom sway follows the stride.
    sway = [0.0, 0.7, 1.2, 0.7,          # idle breathing
            -2.2, -1.0, 0.8, 2.2, 2.6, 1.2, -0.8, -2.4,  # walk cycle
            -3.4, -2.6]                  # dash: tip streams back
    used = 0
    for i, frame in enumerate(frames):
        if frame.getchannel("A").getbbox() is None:
            continue
        anchor = head_anchor(frame, (8, 0, 88, 28),
                             lambda r, g, b: b > 90 and g > 90 and r < 90)
        if anchor is None:
            continue
        x0, y0, x1, _ = anchor
        cx = (x0 + x1) / 2
        # The teal helmet is replaced by the hat; face starts ~y24.
        clear_region(frame, (cx - 34, 0, cx + 36, 25))
        # Hat spans the helmet's own width, split at its side edge.
        draw_hat(frame, cx, brim_y=20.0, half=21, crown_h=19,
                 tip_side=1, tip_drop=0.62, sway=sway[used],
                 seed=10 + i, style="hero",
                 head=(x0 + 5, x1 - 5, cx - 8))
        used += 1
    save_sheet(frames, size, 96, 96, "hero_sheet.png")


# -------------------------------------------------------------- zombie
ZOMBIE_SHEETS = [("idle", 4), ("walk", 6), ("attack", 5), ("death", 5)]
# Pompom sway per animation frame (tip trails behind the shambling).
ZOMBIE_SWAY = {
    "idle": [0.0, 0.5, 0.9, 0.5],
    "walk": [-1.6, -0.6, 0.7, 1.6, 0.8, -0.7],
    "attack": [-0.6, -1.8, 2.4, 1.8, 0.4],
    "death": [0.0, 1.2, 2.0, 0.0, 0.0],
}


def _zombie_death_cubes(frame, seed):
    """Last death frame: the hat is red/white cubes in the debris."""
    c = Canvas(frame.size)
    rng = random.Random(seed)
    cubes = [(16, 50, RED), (22, 54, FUR), (28, 49, RED_LIGHT),
             (34, 55, RED_DARK), (40, 51, FUR_DARK), (25, 58, RED),
             (37, 58, FUR)]
    for x, y, col in cubes:
        s = rng.uniform(2.6, 4.2)
        c.poly([(x, y - s), (x + s, y - s * 0.55), (x + s, y + s * 0.45),
                (x, y + s * 0.9)], col, INK, 0.7)
        c.poly([(x, y - s), (x + s * 0.55, y - s * 1.25),
                (x + s * 1.4, y - s * 0.8), (x + s, y - s * 0.55)],
               FUR_LIGHT if col != FUR else RED_PALE, INK, 0.6)
    return c.paste_onto(frame)


def zombie_sheets(style, tint_factors=None):
    prefix = {"normal": "zombie", "runner": "runner",
              "spitter": "spitter"}[style]
    for anim, count in ZOMBIE_SHEETS:
        frames, size = frames_of(f"sprites/zombie/zombie_{anim}.png",
                                 64, 64)
        for i, frame in enumerate(frames[:count]):
            # Anchor on the untinted art: the runner tint turns the
            # green head orange, so it no longer reads as head colour.
            anchor = head_anchor(
                frame, (8, 0, 42, 20),
                lambda r, g, b: g > r + 18 and g > b + 10)
            if tint_factors is not None:
                tint(frame, tint_factors)
            if anim == "death" and i == 4:
                _zombie_death_cubes(frame, seed=40 + len(style))
                continue
            if anim == "death":
                # Collapsing head positions by hand (arm pixels would
                # poison the colour anchor in the lower frames).
                cx, y0 = [27.0, 27.0, 28.0, 27.0][i], [2, 11, 25, 39][i]
            elif anchor is None:
                continue
            else:
                x0, y0, x1, _ = anchor
                cx = (x0 + x1) / 2 + 1.5
            if anim == "death":
                # Hat squashes with the collapsing head, then flattens
                # into the body instead of floating above the debris.
                squash = [1.0, 0.72, 0.45, 0.26][i]
                brim_y = y0 + [11, 10, 8, 6][i]
                clear_region(frame, (cx - 15, y0 - 2, cx + 15, brim_y - 2))
                spread = 11 + 3 * (1 - squash)
                draw_hat(frame, cx, brim_y=brim_y, half=spread,
                         crown_h=13 * squash + 2, tip_side=-1,
                         tip_drop=0.85, sway=ZOMBIE_SWAY[anim][i],
                         squash=squash, seed=20 + i, style=style,
                         head=(cx - spread, cx + spread, cx - 4))
                continue
            brim_y = y0 + 11.5
            clear_region(frame, (cx - 15, 0, cx + 15, brim_y - 3))
            # Brim spans the cube head exactly; corner is its edge.
            draw_hat(frame, cx, brim_y=brim_y, half=11, crown_h=12.5,
                     tip_side=-1,
                     tip_drop=0.55 if style != "runner" else 0.72,
                     sway=ZOMBIE_SWAY[anim][i], seed=20 + i, style=style,
                     head=(x0 - 0.5, x1 + 0.5, x0 + 7))
        save_sheet(frames, size, 64, 64, f"{prefix}_{anim}.png")


# ---------------------------------------------------------------- boss
BOSS_SHEETS = [("idle", 4), ("walk", 8), ("bat", 5), ("throw", 5),
               ("death", 5)]
BOSS_SWAY = {
    "idle": [0.0, 0.6, 1.0, 0.6],
    "walk": [-1.8, -1.2, -0.4, 0.6, 1.4, 1.9, 1.2, 0.2],
    "bat": [0.4, -2.6, -3.2, 2.8, 1.6],
    "throw": [0.2, -1.2, -2.8, 3.0, 0.8],
    "death": [0.0, 1.6, 2.4, 0.0, 0.0],
}
def _boss_head_geometry(frame):
    """Measure the cube head: (top, left, right) in frame pixels.

    The studio-regenerated boss head is a ~30 px cube whose centre
    sits right of the old anchor clamp (idle head x59-90), which
    left the hat shifted left with the cube's right corner poking
    out (owner 2026-12-24: "шапка кривая, адаптируй под геометрию
    головы").  The head is the first wide green run from the top:
    raised arms are narrower than the cube, so a >=22 px run is
    the head's flat top; left/right are the median run bounds over
    the next rows (side face darker, front face bright).
    """
    px = frame.load()

    def runs(y):
        out, start = [], None
        for x in range(35, 120):
            r, g, b, a = px[x, y]
            green = a > 40 and g > r + 5 and g > 65 and b < 140
            if green and start is None:
                start = x
            if not green and start is not None:
                out.append((start, x - 1))
                start = None
        if start is not None:
            out.append((start, 119))
        return out

    for y in range(0, 55):
        if any(r[1] - r[0] >= 21 for r in runs(y)):
            bounds = []
            for yy in range(y, y + 9):
                wide = [r for r in runs(yy) if r[1] - r[0] >= 18]
                if wide:
                    bounds.append(max(wide, key=lambda r: r[1] - r[0]))
            left = sorted(b[0] for b in bounds)[len(bounds) // 2]
            right = sorted(b[1] for b in bounds)[len(bounds) // 2]
            return y, left, right
    return None


def _restore_bat(frame, original):
    """Bat/stone pixels pass in front of the hat tip where they cross
    it: copy the warm-brown bat pixels of the original back on top."""
    px, opx = frame.load(), original.load()
    for y in range(0, 34):
        for x in range(frame.width):
            r, g, b, a = opx[x, y]
            if a > 40 and r > 105 and r > g + 22 and g > b + 8:
                px[x, y] = (r, g, b, a)
    return frame


def boss_sheets():
    for anim, count in BOSS_SHEETS:
        frames, size = frames_of(f"sprites/zombie/boss_{anim}.png",
                                 128, 128)
        for i, frame in enumerate(frames[:count]):
            original = frame.copy()
            if anim == "death" and i == 4:
                c = Canvas(frame.size)
                rng = random.Random(77)
                for x, y, col in [(38, 104, RED), (50, 110, FUR),
                                  (62, 102, RED_LIGHT), (74, 109, RED_DARK),
                                  (86, 104, FUR_DARK), (56, 116, RED)]:
                    s = rng.uniform(4.5, 7)
                    c.poly([(x, y - s), (x + s, y - s * 0.5),
                            (x + s, y + s * 0.5), (x, y + s)], col, INK, 0.8)
                c.paste_onto(frame)
                continue
            geometry = _boss_head_geometry(frame)
            if anim == "death" and i >= 2:
                # Head has collapsed into the squash.
                cx, y0 = 75.0, [0, 0, 49, 78][i]
                head_left, head_right = cx - 15, cx + 15
            elif geometry is None:
                continue
            else:
                y0, head_left, head_right = geometry
                cx = (head_left + head_right) / 2
            if anim == "death":
                squash = [1.0, 0.70, 0.44, 0.25][i]
                brim_y = y0 + [8.0, 8, 7, 5][i]
                clear_region(frame, (cx - 20, y0 - 2, cx + 20, brim_y - 3))
                spread = 13 + 4 * (1 - squash)
                draw_hat(frame, cx, brim_y=brim_y, half=spread,
                         crown_h=18 * squash + 3, tip_side=-1,
                         tip_drop=0.88, sway=BOSS_SWAY[anim][i],
                         squash=squash, seed=60 + i, style="boss",
                         head=(head_left, head_right,
                               head_left + 12))
            else:
                # Brim across the cube's flat top: spans the full
                # measured head width, corner at the side/front
                # edge (~12 px from the left), crown above the top.
                brim_y = y0 + 7.0
                clear_region(frame, (head_left - 6, 0,
                                     head_right + 6, brim_y - 4))
                draw_hat(frame, cx, brim_y=brim_y, half=15, crown_h=18,
                         tip_side=-1, tip_drop=0.55,
                         sway=BOSS_SWAY[anim][i], seed=60 + i, style="boss",
                         head=(head_left, head_right,
                               head_left + 12))
            _restore_bat(frame, original)
        save_sheet(frames, size, 128, 128, f"boss_{anim}.png")


# ---------------------------------------------------------------- menu
def menu_characters():
    hero = Image.open(os.path.join(ROOT, "sprites/player.png")) \
        .convert("RGBA")
    clear_region(hero, (9, 0, 43, 13))
    draw_hat(hero, 25, brim_y=10.8, half=11, crown_h=10,
             tip_side=1, tip_drop=0.62, sway=0.4, seed=5, style="hero",
             head=(14, 36, 21))
    os.makedirs(OUT, exist_ok=True)
    hero.save(os.path.join(OUT, "player.png"))
    print("wrote sprites/winter/characters/player.png", hero.size)

    zombie = Image.open(os.path.join(
        ROOT, "sprites/entities/zombie/zombie.png")).convert("RGBA")
    clear_region(zombie, (10, 0, 47, 14))
    draw_hat(zombie, 28, brim_y=14.5, half=14, crown_h=13.5,
             tip_side=-1, tip_drop=0.66, sway=0.6, seed=6, style="menu",
             head=(14, 42, 24))
    zombie.save(os.path.join(OUT, "menu_zombie.png"))
    print("wrote sprites/winter/characters/menu_zombie.png", zombie.size)


def main():
    hero_sheet()
    zombie_sheets("normal")
    zombie_sheets("runner", tint_factors=(1.4, 0.72, 0.42))
    zombie_sheets("spitter", tint_factors=(0.88, 1.20, 0.60))
    boss_sheets()
    menu_characters()


if __name__ == "__main__":
    main()
