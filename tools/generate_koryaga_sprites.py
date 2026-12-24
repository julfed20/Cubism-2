#!/usr/bin/env python3
"""ROOTRING koryaga (forest stump/root creature) sprite generator.

Replaces the old square green zombie / boss sheets with bark-and-root
forest creatures: stump head with a dark hollow and two amber eye
lights, branch antlers, long branch arms with twig fingers, root legs,
moss and red mushrooms.  No clothes, no crown, no blood, nothing that
reads as a blocky green zombie or a chibi lawn zombie.

Warm sheets are clean.  Winter sheets keep the New Year event inside
the rebrand: snow/frost on antlers, shoulders and mushroom caps plus
a Ded Moroz hat painted into every frame, following the head geometry
of that exact pose (per-variant tilt/size/pompom, big hat for the
boss).  Winter characters are scaled a touch smaller inside the same
frame so the hat never clips the frame edge.  Removing the winter
layer after the event restores the warm forest look with the same
koryagi.

Every output keeps the exact size / frame layout of the file it
replaces (asserted against the existing file before writing).

Usage:
    python3 tools/generate_koryaga_sprites.py [--contact-sheet PATH]
"""
import argparse
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ---------------------------------------------------------------- palette
BARK = (141, 94, 54)
BARK_LIGHT = (176, 124, 72)
BARK_DARK = (102, 64, 34)
BARK_DEEP = (66, 40, 20)
BARK_BACK = (112, 72, 40)       # far-side limbs, a step darker
OUTLINE = (34, 20, 9)
MOSS = (104, 148, 58)
MOSS_LIGHT = (146, 190, 82)
MOSS_DARK = (70, 106, 40)
LICHEN = (158, 176, 132)
LICHEN_LIGHT = (196, 210, 168)
CAP_RED = (201, 59, 46)
CAP_LIGHT = (232, 96, 76)
STEM = (232, 216, 184)
HOLLOW = (18, 10, 4)
EYE = (255, 181, 46)
EYE_CORE = (255, 236, 170)
SNOW = (246, 250, 255)
SNOW_SHADOW = (190, 212, 240)
HAT_RED = (198, 47, 54)
HAT_DARK = (150, 30, 38)
FUR = (255, 246, 234)
GOLD = (242, 184, 64)
GOLD_LIGHT = (255, 220, 130)
ROCK = (128, 126, 122)
ROCK_DARK = (92, 90, 88)
ACID = (150, 220, 80)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# ---------------------------------------------------------------- canvas
class Canvas:
    """Supersampled drawing surface; coordinates are in final pixels."""

    def __init__(self, w, h, ss=6):
        self.w, self.h, self.ss = w, h, ss
        self.img = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img, "RGBA")

    def pt(self, p):
        return (p[0] * self.ss, p[1] * self.ss)

    def poly(self, pts, fill):
        self.d.polygon([self.pt(p) for p in pts], fill=fill + (255,))

    def ellipse(self, cx, cy, rx, ry, fill, alpha=255):
        self.d.ellipse([self.pt((cx - rx, cy - ry)), self.pt((cx + rx, cy + ry))],
                       fill=fill + (alpha,))

    def capsule(self, p1, p2, w, fill, alpha=255):
        self.d.line([self.pt(p1), self.pt(p2)], fill=fill + (alpha,),
                    width=max(1, int(round(w * self.ss))))
        r = w / 2.0
        self.ellipse(p1[0], p1[1], r, r, fill, alpha)
        self.ellipse(p2[0], p2[1], r, r, fill, alpha)

    def limb(self, p1, p2, w1, w2, fill):
        """Tapered limb segment p1 -> p2."""
        dx, dy = p2[0] - p1[0], p2[1] - p1[1]
        ln = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / ln, dx / ln
        pts = [(p1[0] + nx * w1 / 2, p1[1] + ny * w1 / 2),
               (p2[0] + nx * w2 / 2, p2[1] + ny * w2 / 2),
               (p2[0] - nx * w2 / 2, p2[1] - ny * w2 / 2),
               (p1[0] - nx * w1 / 2, p1[1] - ny * w1 / 2)]
        self.poly(pts, fill)
        self.ellipse(p1[0], p1[1], w1 / 2, w1 / 2, fill)
        self.ellipse(p2[0], p2[1], w2 / 2, w2 / 2, fill)

    def arc(self, cx, cy, r, a0, a1, w, fill, alpha=255):
        self.d.arc([self.pt((cx - r, cy - r)), self.pt((cx + r, cy + r))],
                   a0, a1, fill=fill + (alpha,),
                   width=max(1, int(round(w * self.ss))))

    def finish(self, outline_px=0.85):
        """Dark silhouette outline, then downscale to final size."""
        if outline_px > 0:
            alpha = self.img.getchannel("A")
            r = max(1, int(round(outline_px * self.ss)))
            grown = alpha.filter(ImageFilter.MaxFilter(2 * r + 1))
            sil = Image.new("RGBA", self.img.size, OUTLINE + (255,))
            sil.putalpha(grown)
            sil.alpha_composite(self.img)
            self.img = sil
        img = self.img.resize((self.w, self.h), Image.LANCZOS)
        # Drop the near-invisible LANCZOS halo (alpha < 16): it is
        # invisible in game but counts in the used-rect, so it made
        # frames "bleed" to the edge (zombie_animation_test).
        alpha = img.getchannel("A").point(lambda v: 0 if v < 16 else v)
        img.putalpha(alpha)
        return img


def bark_texture(cv, seed=7, density=1.0):
    """Vertical bark grain clipped to whatever is already drawn."""
    mask = cv.img.getchannel("A")
    layer = Image.new("RGBA", cv.img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    ss = cv.ss
    n = int(cv.w * cv.h * 0.55 * density)
    for _ in range(n):
        x = rng.uniform(0, cv.w)
        y = rng.uniform(0, cv.h)
        ln = rng.uniform(2.5, 7.0)
        drift = rng.uniform(-0.8, 0.8)
        dark = rng.random() < 0.62
        col = BARK_DEEP if dark else BARK_LIGHT
        a = rng.randint(46, 110) if dark else rng.randint(36, 84)
        wdt = max(1, int(round(rng.uniform(0.35, 0.8) * ss)))
        pts = [(x * ss, y * ss),
               ((x + drift * 0.5) * ss, (y + ln * 0.55) * ss),
               ((x + drift) * ss, (y + ln) * ss)]
        d.line(pts, fill=col + (a,), width=wdt)
    # a few deep cracks
    for _ in range(int(14 * density)):
        x = rng.uniform(0, cv.w)
        y = rng.uniform(0, cv.h * 0.8)
        ln = rng.uniform(5, 11)
        pts = [((x + math.sin(t * 2.4 + x) * 0.7) * ss, (y + ln * t) * ss)
               for t in (0, 0.33, 0.66, 1.0)]
        d.line(pts, fill=BARK_DEEP + (150,),
               width=max(1, int(round(0.55 * ss))))
    layer.putalpha(Image.composite(layer.getchannel("A"),
                                   Image.new("L", cv.img.size, 0), mask))
    cv.img.alpha_composite(layer)
    cv.d = ImageDraw.Draw(cv.img, "RGBA")


def moss_patch(cv, cx, cy, r, seed=3, strands=0, strand_len=5.0):
    rng = random.Random(seed * 131 + int(cx * 10) + int(cy * 10))
    for _ in range(int(r * 7)):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(0, r)
        x, y = cx + math.cos(a) * rr * 1.25, cy + math.sin(a) * rr * 0.62
        col = (MOSS_LIGHT, MOSS, MOSS, MOSS_DARK)[rng.randrange(4)]
        rad = rng.uniform(0.55, 1.25) * (r / 3.2)
        cv.ellipse(x, y, rad, rad * 0.75, col)
    for i in range(strands):
        x = cx + (i - (strands - 1) / 2.0) * (r * 1.7 / max(1, strands - 1)) \
            if strands > 1 else cx
        ln = strand_len * rng.uniform(0.7, 1.25)
        cv.capsule((x, cy + r * 0.3),
                   (x + rng.uniform(-0.8, 0.8), cy + r * 0.3 + ln),
                   0.85, MOSS_DARK if i % 2 else MOSS)


def mushroom(cv, x, y, s=1.0, tilt=0.0):
    """Red-cap mushroom; (x, y) is the base of the stem. Returns cap top."""
    top_x = x + tilt * 2.2 * s
    cv.capsule((x, y), (top_x, y - 2.6 * s), 1.5 * s, STEM)
    cap_y = y - 2.9 * s
    cv.ellipse(top_x, cap_y, 2.7 * s, 1.85 * s, CAP_RED)
    cv.ellipse(top_x - 0.7 * s, cap_y - 0.65 * s, 1.7 * s, 1.05 * s, CAP_LIGHT)
    cv.ellipse(top_x, cap_y + 0.85 * s, 2.35 * s, 0.8 * s, mix(CAP_RED, HOLLOW, 0.35))
    for dx, dy, r in ((-1.3, -0.7, 0.42), (0.5, -1.05, 0.5), (1.5, -0.35, 0.36)):
        cv.ellipse(top_x + dx * s, cap_y + dy * s, r * s, r * s * 0.8, FUR)
    return (top_x, cap_y - 1.7 * s)


def branch(cv, p, angle_deg, length, w, depth, fill, tips):
    """Recursive twig/antler. angle: 0 = up, positive = clockwise."""
    a = math.radians(angle_deg)
    end = (p[0] + math.sin(a) * length, p[1] - math.cos(a) * length)
    mid = (p[0] + math.sin(a) * length * 0.55 + math.cos(a) * length * 0.07,
           p[1] - math.cos(a) * length * 0.55 + math.sin(a) * length * 0.07)
    cv.limb(p, mid, w, w * 0.78, fill)
    cv.limb(mid, end, w * 0.78, max(0.55, w * 0.42), fill)
    tips.append(mid)
    if depth <= 0:
        tips.append(end)
        return end
    branch(cv, mid, angle_deg - 34, length * 0.52, w * 0.6, depth - 1, fill, tips)
    branch(cv, end, angle_deg + 26, length * 0.55, w * 0.58, depth - 1, fill, tips)
    branch(cv, end, angle_deg - 12, length * 0.62, w * 0.55, depth - 1, fill, tips)
    return end


# ---------------------------------------------------------------- character
# Proportions per variant, in design units (zombie frame = 64, boss = 128).
PROPS = {
    "zombie": dict(design=64, head_hw=10.5, head_top=7.0, head_bot=30.5,
                   shoulder_y=29.0, shoulder_hw=9.5, waist_y=44.0, waist_hw=6.8,
                   hip_y=43.0, hip_hw=5.0, ground=61.0, arm_w=5.4, leg_w=6.0,
                   antler=6.4, hollow=(5.4, 6.8), eye_r=1.5, beard=False,
                   belly=0.0),
    "runner": dict(design=64, head_hw=9.6, head_top=7.5, head_bot=29.5,
                   shoulder_y=28.0, shoulder_hw=8.2, waist_y=41.5, waist_hw=5.6,
                   hip_y=40.5, hip_hw=4.4, ground=61.0, arm_w=4.6, leg_w=5.2,
                   antler=7.0, hollow=(4.9, 6.2), eye_r=1.4, beard=False,
                   belly=-0.6),
    "spitter": dict(design=64, head_hw=11.0, head_top=6.0, head_bot=31.0,
                    shoulder_y=29.5, shoulder_hw=9.8, waist_y=44.5, waist_hw=7.6,
                    hip_y=43.5, hip_hw=5.2, ground=61.0, arm_w=5.2, leg_w=6.0,
                    antler=6.2, hollow=(6.4, 7.6), eye_r=1.5, beard=False,
                    belly=1.4),
    "boss": dict(design=128, head_hw=21.0, head_top=17.5, head_bot=61.0,
                 shoulder_y=57.0, shoulder_hw=25.0, waist_y=88.0, waist_hw=18.0,
                 hip_y=86.0, hip_hw=13.0, ground=123.0, arm_w=13.0, leg_w=15.0,
                 antler=11.5, hollow=(10.5, 13.5), eye_r=3.0, beard=True,
                 belly=2.0),
}

# Pose joint offsets are in zombie units (64-frame); scaled by k for boss.
DEFAULT_POSE = dict(
    bob=0.0, lean=0.0, breath=0.0, eye=1.0, head_dx=0.0, head_dy=0.0,
    arm_l=((-6.0, 8.0), (-8.5, 17.0)),   # (elbow, wrist) rel. shoulder
    arm_r=((7.0, 8.0), (9.5, 16.5)),
    leg_l=((-2.0, 8.0), (-4.0, 17.5)),   # (knee, foot) rel. hip
    leg_r=((2.5, 8.0), (5.0, 17.5)),
    finger_dir_l=(-0.25, 1.0), finger_dir_r=(0.3, 1.0),
    bat=None,          # (angle_deg from vertical, clockwise) in right hand
    rock=False,        # rock chunk in right hand
    rock_fly=None,     # (x, y) design-space flying rock (boss units)
    glob=None,         # (x, y) acid glob (zombie units rel. hollow)
    slash=0.0,         # slash arc strength 0..1 on the right
    squash=1.0,        # vertical squash of torso/head (death sink)
    crack=0.0,
    hat=None,          # winter override: ("ground", x, y, tilt) in design units
)


def _fingers(cv, wrist, direction, k, fill, spread=0.62, length=6.4):
    base = math.atan2(direction[1], direction[0])
    for i, off in enumerate((-spread, -spread * 0.35, spread * 0.35, spread)):
        a = base + off
        ln = length * k * (1.0 - 0.13 * abs(i - 1.5))
        mid = (wrist[0] + math.cos(a) * ln * 0.55,
               wrist[1] + math.sin(a) * ln * 0.55)
        a2 = a + (0.34 if off >= 0 else -0.34)  # claw curl
        end = (mid[0] + math.cos(a2) * ln * 0.5,
               mid[1] + math.sin(a2) * ln * 0.5)
        cv.limb(wrist, mid, 1.9 * k, 1.35 * k, fill)
        cv.limb(mid, end, 1.35 * k, 0.7 * k, fill)


def _toes(cv, ankle, k, fill, forward=1.0):
    for dx, dy in ((-3.4, 1.6), (-0.6, 2.4), (2.6 * forward, 2.0),
                   (4.6 * forward, 0.9)):
        end = (ankle[0] + dx * k, ankle[1] + dy * k)
        mid = (ankle[0] + dx * k * 0.55, ankle[1] + dy * k * 0.4)
        cv.limb(ankle, mid, 2.5 * k, 1.8 * k, fill)
        cv.limb(mid, end, 1.8 * k, 0.9 * k, fill)


def render_character(w, h, variant, pose_in, winter=False):
    """Returns (RGBA image at w x h, landmarks dict for the winter layer)."""
    P = PROPS[variant]
    pose = dict(DEFAULT_POSE)
    pose.update(pose_in)
    design = P["design"]
    k = design / 64.0                       # joint-offset scale
    u = h / design                          # design -> frame pixels
    # Antlers/hat need headroom and root toes + outline + AA halo need
    # footroom: the whole character (alpha > 0) must stay >= 1px inside
    # the frame on every side, horns/hat at y >= 2 and feet ending at
    # end.y 61-63 in 64px frames (zombie_animation_test).  Winter is a
    # touch smaller again so the Ded Moroz hat never clips the top.
    if w < h:                               # narrow menu frame
        u *= 0.75 if winter else 0.81
    else:
        u *= 0.84 if winter else 0.87
    ss = 6 if max(w, h) <= 96 else (4 if max(w, h) <= 160 else 2)
    cv = Canvas(w, h, ss=ss)
    cx = w / 2.0 - (10 * u if variant == "boss" else 0.0)
    # Boss pad is proportionally larger: the trunk-bat tip hangs
    # below the root toes.
    ground = h - (design - P["ground"]) * u - (6.0 if design == 128 else 3.0) * u

    def X(dx):   # design-space x offset from centre -> frame x
        return cx + dx * u

    def Y(dy):   # design-space y -> frame y (anchored at the ground)
        return ground - (P["ground"] - dy) * u

    def S(v):    # design length -> frame length
        return v * u

    bob = pose["bob"] * k
    lean = pose["lean"] * k
    squash = pose["squash"]
    # vertical positions with bob + squash applied to the upper body
    def UY(dy):
        base = P["ground"] - (P["ground"] - dy) * squash
        return Y(base + bob * squash)

    head_cx = X(lean + pose["head_dx"] * k)
    head_top = UY(P["head_top"] + pose["head_dy"] * k)
    head_bot = UY(P["head_bot"] + pose["head_dy"] * k)
    sh_y = UY(P["shoulder_y"])
    waist_y = UY(P["waist_y"])
    hip_y = Y(P["hip_y"] + bob * 0.35)
    sh_l = (X(-P["shoulder_hw"] + lean * 0.8), sh_y)
    sh_r = (X(P["shoulder_hw"] + lean * 0.8), sh_y)
    hip_l = (X(-P["hip_hw"]), hip_y)
    hip_r = (X(P["hip_hw"]), hip_y)

    def joint(origin, off):
        return (origin[0] + off[0] * k * u, origin[1] + off[1] * k * u)

    elb_l, wri_l = joint(sh_l, pose["arm_l"][0]), joint(sh_l, pose["arm_l"][1])
    elb_r, wri_r = joint(sh_r, pose["arm_r"][0]), joint(sh_r, pose["arm_r"][1])
    knee_l, foot_l = joint(hip_l, pose["leg_l"][0]), joint(hip_l, pose["leg_l"][1])
    knee_r, foot_r = joint(hip_r, pose["leg_r"][0]), joint(hip_r, pose["leg_r"][1])
    # feet never sink below the ground line
    foot_l = (foot_l[0], min(foot_l[1], ground - S(2.6)))
    foot_r = (foot_r[0], min(foot_r[1], ground - S(2.6)))

    antler_tips = []
    # --- antlers (behind the stump head) ---
    sweep = 16 if variant == "runner" else 0
    for side in (-1, 1):
        base = (head_cx + side * S(P["head_hw"] * 0.72),
                head_top + S(3.2 * k))
        branch(cv, base, side * (38 + sweep), S(P["antler"]),
               S(3.1 * k), 2, BARK_DARK, antler_tips)
        branch(cv, (head_cx + side * S(P["head_hw"] * 0.3),
                    head_top + S(1.2 * k)),
               side * (14 + sweep), S(P["antler"] * 0.62),
               S(2.3 * k), 1, BARK_DARK, antler_tips)

    # --- far arm + far leg ---
    cv.limb(sh_l, elb_l, S(P["arm_w"]), S(P["arm_w"] * 0.78), BARK_BACK)
    cv.limb(elb_l, wri_l, S(P["arm_w"] * 0.78), S(P["arm_w"] * 0.55), BARK_BACK)
    _fingers(cv, wri_l, pose["finger_dir_l"], k * u, BARK_BACK)
    cv.limb(hip_l, knee_l, S(P["leg_w"]), S(P["leg_w"] * 0.74), BARK_BACK)
    cv.limb(knee_l, foot_l, S(P["leg_w"] * 0.74), S(P["leg_w"] * 0.52), BARK_BACK)
    _toes(cv, foot_l, k * u * 1.22, BARK_BACK, forward=0.7)

    # --- torso ---
    bw = P["shoulder_hw"] + pose["breath"] * k
    ww = P["waist_hw"] + P["belly"]
    torso = [
        (X(-bw + lean * 0.8), sh_y - S(1.5 * k)),
        (X(-bw * 0.92 + lean * 0.5), (sh_y + waist_y) / 2),
        (X(-ww), waist_y),
        (X(-ww * 0.55), waist_y + S(3.4 * k)),
        (X(ww * 0.55), waist_y + S(3.4 * k)),
        (X(ww), waist_y),
        (X(bw * 0.92 + lean * 0.5), (sh_y + waist_y) / 2),
        (X(bw + lean * 0.8), sh_y - S(1.5 * k)),
        (X(lean * 0.8), sh_y - S(4.2 * k)),
    ]
    cv.poly(torso, BARK)
    # chest shading + rim light
    cv.poly([(X(-bw * 0.92 + lean * 0.5), (sh_y + waist_y) / 2),
             (X(-ww), waist_y), (X(-ww * 0.4), waist_y),
             (X(-bw * 0.45 + lean * 0.5), (sh_y + waist_y) / 2)], BARK_DARK)
    cv.capsule((X(bw * 0.8 + lean * 0.6), sh_y),
               (X(ww * 0.82), waist_y - S(1 * k)), S(1.5 * k), BARK_LIGHT)

    # --- near leg ---
    leg_col = mix(BARK, BARK_DARK, 0.32)
    cv.limb(hip_r, knee_r, S(P["leg_w"]), S(P["leg_w"] * 0.76), leg_col)
    cv.limb(knee_r, foot_r, S(P["leg_w"] * 0.76), S(P["leg_w"] * 0.54), leg_col)
    _toes(cv, foot_r, k * u * 1.22, leg_col)

    # --- near arm ---
    cv.limb(sh_r, elb_r, S(P["arm_w"]), S(P["arm_w"] * 0.8), BARK)
    cv.limb(elb_r, wri_r, S(P["arm_w"] * 0.8), S(P["arm_w"] * 0.56), BARK)
    _fingers(cv, wri_r, pose["finger_dir_r"], k * u, BARK)

    # --- stump head ---
    hw = S(P["head_hw"])
    jag = [(-1.0, 0.30), (-0.92, 0.06), (-0.66, 0.20), (-0.44, 0.0),
           (-0.2, 0.16), (0.02, 0.02), (0.26, 0.18), (0.52, 0.04),
           (0.76, 0.16), (0.94, 0.08), (1.0, 0.34), (0.96, 0.72),
           (0.8, 0.94), (0.55, 1.0), (0.3, 0.93), (0.05, 1.02),
           (-0.22, 0.93), (-0.48, 1.0), (-0.74, 0.95), (-0.94, 0.74)]
    hh = head_bot - head_top
    cv.poly([(head_cx + fx * hw, head_top + fy * hh) for fx, fy in jag], BARK)
    # side shading + top rim
    cv.poly([(head_cx - hw * 0.94, head_top + hh * 0.3),
             (head_cx - hw * 0.55, head_top + hh * 0.22),
             (head_cx - hw * 0.5, head_bot - hh * 0.06),
             (head_cx - hw * 0.78, head_bot - hh * 0.04)], BARK_DARK)
    cv.capsule((head_cx + hw * 0.86, head_top + hh * 0.3),
               (head_cx + hw * 0.72, head_bot - hh * 0.1), S(1.6 * k), BARK_LIGHT)

    # --- bat / rock in front of the body, fingers redrawn over the grip ---
    bat_tip = None
    if pose["bat"] is not None:
        ang = math.radians(pose["bat"])
        ln = S(38)
        bat_tip = (wri_r[0] + math.sin(ang) * ln, wri_r[1] + math.cos(ang) * ln)
        grip = (wri_r[0] - math.sin(ang) * S(7), wri_r[1] - math.cos(ang) * S(7))
        cv.limb(grip, bat_tip, S(9.5), S(13.5), mix(BARK, BARK_DARK, 0.35))
        cv.ellipse(bat_tip[0], bat_tip[1], S(6.4), S(6.4), mix(BARK_LIGHT, STEM, 0.45))
        for rr in (4.6, 3.0, 1.5):
            cv.arc(bat_tip[0], bat_tip[1], S(rr), 0, 360, S(0.8), BARK_DARK)
        knot = (wri_r[0] + math.sin(ang) * S(20), wri_r[1] + math.cos(ang) * S(20))
        cv.ellipse(knot[0], knot[1], S(3.4), S(2.6), BARK_DEEP)
    if pose["rock"]:
        _rock(cv, wri_r[0] + S(5), wri_r[1] - S(7), S(13.5))
    if pose["rock_fly"]:
        _rock(cv, X(pose["rock_fly"][0]), Y(pose["rock_fly"][1]), S(12.5))

    if pose["bat"] is not None or pose["rock"]:
        _fingers(cv, wri_r, pose["finger_dir_r"], k * u, BARK)

    bark_texture(cv, seed=11 if variant != "boss" else 23,
                 density=0.38 if design == 64 else 0.55)

    # cracks (death / damage)
    if pose["crack"] > 0:
        rng = random.Random(5)
        for i in range(int(3 + pose["crack"] * 5)):
            x0 = head_cx + rng.uniform(-0.7, 0.7) * hw
            y0 = head_top + rng.uniform(0.1, 0.5) * hh
            pts = [(x0 + rng.uniform(-1, 1) * S(k) * t, y0 + t * hh * 0.16)
                   for t in range(4)]
            for a, b in zip(pts, pts[1:]):
                cv.capsule(a, b, S(0.7 * k), BARK_DEEP)

    # --- beard of lichen (boss) / moss skirt ---
    beard_tips = []
    if P["beard"]:
        rng = random.Random(9)
        for i in range(17):
            fx = -0.78 + 1.56 * i / 16.0
            x0 = head_cx + fx * hw
            y0 = head_bot - hh * (0.16 - abs(fx) * 0.05)
            ln = S(rng.uniform(24, 38)) * (1.0 - abs(fx) * 0.35) * squash
            col = LICHEN if i % 2 else mix(LICHEN, MOSS, 0.45)
            cv.capsule((x0, y0), (x0 + rng.uniform(-2, 2) * u, y0 + ln),
                       S(rng.uniform(3.2, 4.6)), col)
            cv.capsule((x0, y0), (x0 + rng.uniform(-1, 1) * u, y0 + ln * 0.55),
                       S(1.6), LICHEN_LIGHT)
            beard_tips.append((x0, y0 + ln))
    moss_patch(cv, X(-ww * 0.55), waist_y + S(2.6 * k), S(3.4 * k),
               seed=4, strands=5, strand_len=S(6.5 * k) * squash)
    moss_patch(cv, X(ww * 0.6), waist_y + S(2.2 * k), S(3.0 * k),
               seed=6, strands=4, strand_len=S(5.5 * k) * squash)
    moss_patch(cv, sh_l[0] + S(1 * k), sh_l[1] - S(1 * k), S(3.2 * k), seed=8)
    moss_patch(cv, head_cx - hw * 0.82, head_top + hh * 0.42, S(2.6 * k),
               seed=12, strands=3, strand_len=S(4.5 * k) * squash)
    moss_patch(cv, knee_r[0], knee_r[1], S(2.2 * k), seed=14)

    # --- mushrooms ---
    cap_tops = []
    ms = k * u
    cap_tops.append(mushroom(cv, sh_r[0] + S(2.5 * k), sh_r[1] - S(1.5 * k),
                             1.15 * ms, tilt=0.4))
    cap_tops.append(mushroom(cv, sh_r[0] + S(6.5 * k), sh_r[1] + S(1.5 * k),
                             0.8 * ms, tilt=0.8))
    cap_tops.append(mushroom(cv, head_cx - hw * 0.98, head_top + hh * 0.3,
                             0.85 * ms, tilt=-0.7))
    if variant == "spitter":
        cap_tops.append(mushroom(cv, X(-ww - 1 * k), waist_y - S(2 * k),
                                 1.0 * ms, tilt=-0.5))
        cap_tops.append(mushroom(cv, sh_l[0] - S(2 * k), sh_l[1] - S(2 * k),
                                 0.9 * ms, tilt=-0.4))
    if variant == "boss":
        cap_tops.append(mushroom(cv, sh_l[0] + S(6), sh_l[1] - S(4), 1.5 * ms, tilt=-0.3))
        cap_tops.append(mushroom(cv, X(ww + 3), waist_y - S(6), 1.2 * ms, tilt=0.6))

    # --- hollow + amber eye lights ---
    hx, hy = head_cx + S(0.8 * k), head_top + hh * 0.52
    hrx, hry = S(P["hollow"][0]), S(P["hollow"][1]) * squash
    arch = [(hx + math.cos(math.radians(a)) * hrx,
             hy + math.sin(math.radians(a)) * hry)
            for a in range(180, 361, 15)]
    teeth = [(hx + hrx * f, hy + hry * (0.92 if i % 2 else 0.68))
             for i, f in enumerate((1.0, 0.66, 0.33, 0.0, -0.33, -0.66, -1.0))]
    cv.poly(arch + teeth, HOLLOW)
    if variant == "spitter":
        cv.ellipse(hx, hy + hry * 0.55, hrx * 0.72, hry * 0.34,
                   mix(ACID, HOLLOW, 0.55))
        for dx in (-0.4, 0.25):
            cv.capsule((hx + dx * hrx, hy + hry * 0.8),
                       (hx + dx * hrx, hy + hry * 1.25), S(0.9 * k), ACID)
    eye = pose["eye"]
    eye_centres = []
    for side in (-1, 1):
        ex = hx + side * hrx * 0.42
        ey = hy - hry * 0.08
        if eye > 0.35:
            eye_centres.append((ex, ey))
            cv.ellipse(ex, ey, S(P["eye_r"] * 2.1), S(P["eye_r"] * 2.1),
                       EYE, alpha=int(70 * eye))
            cv.ellipse(ex, ey, S(P["eye_r"]), S(P["eye_r"] * 1.15), EYE)
            cv.ellipse(ex, ey, S(P["eye_r"] * 0.45), S(P["eye_r"] * 0.5), EYE_CORE)
        elif eye > 0.03:  # blink: dim slit
            cv.capsule((ex - S(P["eye_r"]), ey), (ex + S(P["eye_r"]), ey),
                       S(0.8 * k), mix(EYE, HOLLOW, 0.45))
    if pose["glob"]:
        gx = hx + pose["glob"][0] * u
        gy = hy + pose["glob"][1] * u
        cv.ellipse(gx, gy, S(3.2 * k), S(2.7 * k), ACID)
        cv.ellipse(gx - S(1 * k), gy - S(1 * k), S(1.2 * k), S(0.9 * k),
                   mix(ACID, FUR, 0.6))
        cv.capsule((hx + hrx * 0.7, hy + hry * 0.4), (gx - S(2.4 * k), gy),
                   S(1.1 * k), mix(ACID, HOLLOW, 0.25))
    if pose["slash"] > 0:
        a = int(200 * pose["slash"])
        cv.arc(wri_r[0] - S(8.5 * k), wri_r[1] - S(4 * k), S(8 * k),
               -58, 52, S(1.7 * k), (255, 244, 214), alpha=a)
        cv.arc(wri_r[0] - S(8.5 * k), wri_r[1] - S(4 * k), S(9.5 * k),
               -48, 42, S(1.1 * k), (255, 244, 214), alpha=int(a * 0.55))

    landmarks = dict(
        head_cx=head_cx, head_top=head_top, head_bot=head_bot, head_hw=hw,
        antler_pts=antler_tips, shoulders=[sh_l, sh_r], cap_tops=cap_tops,
        beard_tips=beard_tips, k=k, u=u, ground=ground, cx=cx,
        hat=pose["hat"], design=design,
    )
    img = cv.finish(outline_px=0.85 if design == 64 else 1.15)
    # Amber eye lights at final size: the supersampled eye is only
    # ~2-3px across in a 64px frame, so LANCZOS blends every pixel
    # away from the exact EYE colour (the animation test checks the
    # bark + amber identity colours are present).  Stamp a small
    # exact-colour ember disc over the soft glow; large frames keep
    # the fully painted eye.
    if eye_centres and S(P["eye_r"]) < 3.2:
        d = ImageDraw.Draw(img)
        r = max(1.15, S(P["eye_r"]) * 0.9)
        for ex, ey in eye_centres:
            d.ellipse([ex - r, ey - r * 1.08, ex + r, ey + r * 1.08],
                      fill=EYE + (255,))
            d.ellipse([ex - r * 0.42, ey - r * 0.45,
                       ex + r * 0.42, ey + r * 0.45], fill=EYE_CORE + (255,))
    return img, landmarks


def _rock(cv, cx, cy, s):
    pts = [(cx - s * 0.55, cy + s * 0.3), (cx - s * 0.5, cy - s * 0.35),
           (cx - s * 0.1, cy - s * 0.62), (cx + s * 0.45, cy - s * 0.45),
           (cx + s * 0.6, cy + s * 0.05), (cx + s * 0.35, cy + s * 0.5),
           (cx - s * 0.15, cy + s * 0.58)]
    cv.poly(pts, ROCK)
    cv.poly([pts[1], pts[2], pts[3], (cx, cy - s * 0.05)], mix(ROCK, FUR, 0.28))
    cv.poly([(cx, cy - s * 0.05), pts[3], pts[4], pts[5]], ROCK_DARK)
    moss_patch(cv, cx - s * 0.2, cy - s * 0.45, s * 0.22, seed=21)


def render_pile(w, h, variant, stage, winter=False):
    """Death end-stages: collapsed stump, bark chips, mushrooms.

    stage 3 = fresh pile (eyes still faint), stage 4 = scattered chips
    with a sprouting mushroom, eyes gone.
    """
    P = PROPS[variant]
    design = P["design"]
    k = design / 64.0
    u = h / design * (0.84 if winter else 0.87)
    ss = 6 if max(w, h) <= 96 else (4 if max(w, h) <= 160 else 2)
    cv = Canvas(w, h, ss=ss)
    cx = w / 2.0 - (10 * u if variant == "boss" else 0.0)
    # Boss pad is proportionally larger: the trunk-bat tip hangs
    # below the root toes.
    ground = h - (design - P["ground"]) * u - (9.0 if design == 128 else 6.0) * u
    rng = random.Random(31 if variant != "boss" else 47)

    def chip(x, y, s, ang):
        ca, sa = math.cos(ang), math.sin(ang)
        pts = []
        for fx, fy in ((-1, -0.32), (-0.4, -0.55), (0.7, -0.42), (1, 0.1),
                       (0.45, 0.5), (-0.6, 0.45)):
            pts.append((x + (fx * ca - fy * sa) * s, y + (fx * sa + fy * ca) * s))
        cv.poly(pts, (BARK, BARK_DARK, BARK_LIGHT)[rng.randrange(3)])

    spread = (19 if stage == 3 else 22) * k * (1.12 if variant == "boss" else 1.0)
    for _ in range(16 if stage == 3 else 27):
        x = cx + rng.uniform(-spread, spread) * u
        y = ground - rng.uniform(0, 3.2 * k) * u
        chip(x, y, rng.uniform(2.2, 4.6) * k * u * (1.15 if variant == "boss" else 1.0), rng.uniform(0, math.pi))
    cap_tops = []
    if stage == 3:
        # fallen stump head on its side, hollow facing the viewer
        hx, hy = cx - 6 * k * u, ground - 9.5 * k * u
        hw, hh = P["head_hw"] * u * 1.12, (P["head_bot"] - P["head_top"]) * u * 0.92
        pts = [(hx + fx * hw, hy + fy * hh) for fx, fy in
               ((-1, 0.25), (-0.7, -0.35), (-0.25, -0.55), (0.3, -0.5),
                (0.8, -0.3), (1, 0.2), (0.75, 0.55), (0.2, 0.68),
                (-0.4, 0.62), (-0.85, 0.5))]
        cv.poly(pts, BARK)
        # snapped antler stubs + one fallen branch arm
        tips = []
        branch(cv, (hx - hw * 0.7, hy - hh * 0.4), -52, 9 * k * u,
               2.6 * k * u, 1, BARK_DARK, tips)
        cv.limb((cx + 4 * k * u, ground - 6 * k * u),
                (cx + 15 * k * u, ground - 2.5 * k * u),
                4.6 * k * u, 3.0 * k * u, BARK)
        _fingers(cv, (cx + 15 * k * u, ground - 2.5 * k * u), (1, 0.25),
                 k * u, BARK)
        cv.limb((cx + 2 * k * u, ground - 8 * k * u),
                (cx + 11 * k * u, ground - 11 * k * u),
                5.4 * k * u, 3.6 * k * u, BARK_DARK)
        bark_texture(cv, seed=13, density=0.8)
        moss_patch(cv, hx - hw * 0.4, hy - hh * 0.45, 3.4 * k * u, seed=5)
        moss_patch(cv, cx + 8 * k * u, ground - 7 * k * u, 3.0 * k * u, seed=7)
        cap_tops.append(mushroom(cv, hx + hw * 0.55, hy - hh * 0.5, 1.1 * k * u, 0.4))
        cap_tops.append(mushroom(cv, cx + 13 * k * u, ground - 3 * k * u, 0.9 * k * u, 0.7))
        # hollow, eye lights fading
        hrx, hry = P["hollow"][0] * u * 0.9, P["hollow"][1] * u * 0.72
        cv.ellipse(hx + 1 * k * u, hy + hh * 0.08, hrx, hry, HOLLOW)
        for side in (-1, 1):
            ex = hx + 1 * k * u + side * hrx * 0.42
            cv.ellipse(ex, hy, P["eye_r"] * u * 0.8, P["eye_r"] * u * 0.8,
                       mix(EYE, HOLLOW, 0.45))
        head = (hx, hy - hh * 0.55, hw)
    else:
        bark_texture(cv, seed=17, density=0.7)
        moss_patch(cv, cx - 8 * k * u, ground - 2.5 * k * u, 3.2 * k * u, seed=3)
        moss_patch(cv, cx + 9 * k * u, ground - 2 * k * u, 2.6 * k * u, seed=9)
        # new mushroom sprouts from the remains
        cap_tops.append(mushroom(cv, cx - 3 * k * u, ground - 1 * k * u, 1.55 * k * u, -0.2))
        cap_tops.append(mushroom(cv, cx + 4.5 * k * u, ground - 1 * k * u, 0.85 * k * u, 0.5))
        head = (cx, ground - 6 * k * u, P["head_hw"] * u)
    landmarks = dict(head_cx=head[0], head_top=head[1], head_hw=head[2],
                     antler_pts=[], shoulders=[], cap_tops=cap_tops,
                     beard_tips=[], k=k, u=u, ground=ground, cx=cx,
                     hat=("ground", (13 if stage == 3 else 15) * k,
                          P["ground"] - 2.5 * k, 24 if stage == 3 else 38),
                     design=design, pile=True)
    return cv.finish(outline_px=0.85 if design == 64 else 1.15), landmarks


# ---------------------------------------------------------------- winter
# Ded Moroz hat per variant: (tilt deg, size factor, flop side, pompom r)
HAT_STYLES = {
    "zombie": (-9, 1.0, -1, 3.1),
    "runner": (13, 0.88, 1, 2.6),
    "spitter": (-15, 1.08, -1, 3.7),
    "boss": (-6, 1.12, -1, 3.4),
}


def _snow_blob(cv, x, y, r):
    cv.ellipse(x, y + r * 0.32, r, r * 0.55, SNOW_SHADOW)
    cv.ellipse(x, y, r, r * 0.62, SNOW)
    cv.ellipse(x - r * 0.3, y - r * 0.28, r * 0.55, r * 0.34, (255, 255, 255))


def _hat(cv, cx, top_y, head_hw, k, u, style, extra_tilt=0.0):
    """Ded Moroz hat seated on the stump head; drawn in frame pixels.

    (cx, top_y) is the head centre / top of the stump for this exact
    frame, so the hat rides the head through idle/walk/attack with no
    popping between states.
    """
    tilt, size, flop, pom_r = style
    tilt = math.radians(tilt + extra_tilt)
    s = k * u * size
    brim_w = head_hw * 1.62
    brim_y = top_y + 4.6 * s

    def rot(x, y):
        dx, dy = x - cx, y - brim_y
        return (cx + dx * math.cos(tilt) - dy * math.sin(tilt),
                brim_y + dx * math.sin(tilt) + dy * math.cos(tilt))

    # cone rising then flopping to one side
    cone = [(-brim_w * 0.46, 0), (-brim_w * 0.34, -6.5 * s),
            (-brim_w * 0.08, -10.5 * s), (brim_w * 0.2, -11.5 * s),
            (flop * brim_w * 0.52, -9.0 * s), (flop * brim_w * 0.62, -5.2 * s),
            (brim_w * 0.4, -3.4 * s), (brim_w * 0.46, 0)]
    cv.poly([rot(cx + dx, brim_y + dy) for dx, dy in cone], HAT_RED)
    shade = [(brim_w * 0.12, -11.2 * s), (flop * brim_w * 0.52, -9.0 * s),
             (flop * brim_w * 0.62, -5.2 * s), (brim_w * 0.4, -3.4 * s),
             (brim_w * 0.3, 0), (brim_w * 0.05, 0)]
    if flop < 0:
        shade = [(-dx, dy) for dx, dy in shade]
    cv.poly([rot(cx + dx, brim_y + dy) for dx, dy in shade], HAT_DARK)
    # snow dusting on the cone
    for dx, dy, r in ((-brim_w * 0.2, -8.6 * s, 2.2 * s),
                      (brim_w * 0.14, -10.8 * s, 1.8 * s)):
        p = rot(cx + dx, brim_y + dy)
        _snow_blob(cv, p[0], p[1], r)
    # fur brim: row of puffs following the head-top curve
    for i in range(9):
        f = -1.0 + 2.0 * i / 8.0
        p = rot(cx + f * brim_w * 0.5,
                brim_y + (abs(f) ** 1.6) * 1.7 * s)
        cv.ellipse(p[0], p[1], 2.35 * s, 2.0 * s, FUR)
        cv.ellipse(p[0] - 0.6 * s, p[1] - 0.7 * s, 1.3 * s, 1.0 * s,
                   (255, 255, 255))
    # pompom at the flopped tip
    p = rot(cx + flop * brim_w * 0.62, brim_y - 4.6 * s)
    cv.ellipse(p[0], p[1], pom_r * s, pom_r * s * 0.92, FUR)
    cv.ellipse(p[0] - pom_r * s * 0.3, p[1] - pom_r * s * 0.35,
               pom_r * s * 0.55, pom_r * s * 0.45, (255, 255, 255))
    cv.ellipse(p[0] + pom_r * s * 0.3, p[1] + pom_r * s * 0.42,
               pom_r * s * 0.38, pom_r * s * 0.3, SNOW_SHADOW)


def winter_overlay(w, h, variant, lm):
    """Snow/frost + Ded Moroz hat for one already-rendered frame."""
    ss = 6 if max(w, h) <= 96 else (4 if max(w, h) <= 160 else 2)
    cv = Canvas(w, h, ss=ss)
    k, u = lm["k"], lm["u"]
    rng = random.Random(41)
    # snow resting on antler branches
    for i, (x, y) in enumerate(lm["antler_pts"]):
        if i % 3 == 0:
            _snow_blob(cv, x, y - 0.8 * k * u, rng.uniform(1.05, 1.55) * k * u)
    for x, y in lm["shoulders"]:
        _snow_blob(cv, x, y - 2.6 * k * u, 2.45 * k * u)
    for x, y in lm["cap_tops"]:
        _snow_blob(cv, x, y + 0.4 * k * u, 1.6 * k * u)
    # frost on the boss beard tips / moss
    for i, (x, y) in enumerate(lm["beard_tips"]):
        if i % 3 == 0:
            cv.ellipse(x, y - 3.0 * u, 1.0 * u, 1.7 * u,
                       mix(SNOW, LICHEN, 0.5), alpha=130)
    if lm.get("pile"):
        for _ in range(10):
            x = lm["cx"] + rng.uniform(-19, 19) * k * u
            _snow_blob(cv, x, lm["ground"] - rng.uniform(1, 4.5) * k * u,
                       rng.uniform(1.8, 3.2) * k * u)
    hat = lm.get("hat")
    if hat and hat[0] == "ground":
        # hat knocked off into the remains
        gx = lm["cx"] + hat[1] * u  # hat[1] = design x offset from centre
        gy = lm["ground"] - (PROPS[variant]["ground"] - hat[2]) * u
        style = HAT_STYLES[variant]
        _hat(cv, gx, gy - 6.5 * k * u, lm["head_hw"] * 0.92, k, u,
             (style[0], style[1] * 0.82, style[2], style[3]),
             extra_tilt=hat[3])
        _snow_blob(cv, gx - 4 * k * u, gy - 1 * k * u, 3.0 * k * u)
    else:
        extra = hat[1] if hat and hat[0] == "tilt" else 0.0
        _hat(cv, lm["head_cx"], lm["head_top"], lm["head_hw"], k, u,
             HAT_STYLES[variant], extra_tilt=extra)
    return cv.finish(outline_px=0.7)


def apply_tint(img, tint):
    r, g, b, a = img.split()
    r = r.point(lambda v: min(255, int(v * tint[0])))
    g = g.point(lambda v: min(255, int(v * tint[1])))
    b = b.point(lambda v: min(255, int(v * tint[2])))
    return Image.merge("RGBA", (r, g, b, a))


# Winter runner/spitter sheets bake the body tint in (hat/snow stay true
# colour), matching scripts/zombie.gd RUNNER_TINT / SPITTER_TINT.
WINTER_TINTS = {"runner": (1.4, 0.72, 0.42), "spitter": (0.88, 1.20, 0.60)}


def frame_image(w, h, variant, pose, winter=False, pile_stage=None):
    if pile_stage is not None:
        img, lm = render_pile(w, h, variant, pile_stage, winter=winter)
    else:
        img, lm = render_character(w, h, variant, pose, winter=winter)
    if winter:
        if variant in WINTER_TINTS:
            img = apply_tint(img, WINTER_TINTS[variant])
        img.alpha_composite(winter_overlay(w, h, variant, lm))
    return img


# ---------------------------------------------------------------- poses
def walk_poses(n, variant):
    poses = []
    for i in range(n):
        p = i / n * math.tau
        s, c = math.sin(p), math.cos(p)
        lift_l = max(0.0, -c) * 3.4
        lift_r = max(0.0, c) * 3.4
        pose = dict(
            bob=-abs(c) * 0.9 + 0.45, lean=1.6,
            leg_l=((-2 + 3.4 * s, 8 - lift_l * 0.55), (-4 + 7.5 * s, 17.5 - lift_l)),
            leg_r=((2.5 - 3.4 * s, 8 - lift_r * 0.55), (5 - 7.5 * s, 17.5 - lift_r)),
            arm_l=((-6 - 2.2 * s, 8), (-8.5 - 4.2 * s, 17 - abs(c) * 0.8)),
            arm_r=((7 + 2.2 * s, 8), (9.5 + 4.2 * s, 16.5 - abs(s) * 0.8)),
            finger_dir_l=(-0.25 - 0.2 * s, 1.0),
            finger_dir_r=(0.3 + 0.2 * s, 1.0),
        )
        if variant == "boss":
            pose["arm_l"] = ((-5 - 1.5 * s, 8), (-7 - 2.5 * s, 17 - abs(c) * 0.8))
            # trunk bat carried low in the right hand, left arm swings
            pose["arm_r"] = ((6.0, 7.5), (9.0, 15.0))
            pose["finger_dir_r"] = (0.55, 0.85)
            pose["bat"] = 25 + 4 * s
            pose["lean"] = 1.1
        if variant == "runner":
            pose["lean"] = 3.2
            pose["bob"] -= 0.7
        poses.append(pose)
    return poses


def idle_poses(variant):
    poses = []
    for i, (bob, breath, eye) in enumerate(
            [(0.0, 0.0, 1.0), (-0.6, 0.45, 1.0), (-0.85, 0.65, 0.12),
             (-0.4, 0.3, 1.0)]):
        pose = dict(bob=bob, breath=breath, eye=eye, lean=0.7,
                    arm_l=((-6, 8), (-8.5, 17 + bob * 0.4)),
                    arm_r=((7, 8), (9.5, 16.5 + bob * 0.4)))
        if variant == "boss":
            pose["arm_r"] = ((6.0, 7.5), (9.0, 15.0))
            pose["finger_dir_r"] = (0.55, 0.85)
            pose["bat"] = 23 + i * 0.8
            pose["lean"] = 0.4
        poses.append(pose)
    return poses


def attack_poses(variant):
    if variant == "spitter":
        return [
            dict(lean=0.5),
            dict(lean=-1.6, bob=-0.8, head_dx=1.5,
                 arm_l=((-6, 6), (-9, 13)), arm_r=((8, 6), (12, 12))),
            dict(lean=3.4, bob=0.6, head_dx=3.0, glob=(13, 3),
                 arm_l=((-7, 7), (-11.5, 15)), arm_r=((8, 7), (12.5, 14))),
            dict(lean=2.6, bob=0.4, head_dx=2.2, glob=(24, 5),
                 arm_l=((-6.5, 8), (-10, 16)), arm_r=((7.5, 8), (11, 15.5))),
            dict(lean=1.0, bob=0.0, head_dx=0.8),
        ]
    if variant == "runner":
        return [
            dict(lean=2.2, bob=-0.4),
            dict(lean=0.6, bob=-1.2,
                 arm_l=((-5, 2), (-9, -5)), arm_r=((6, 1), (10, -7)),
                 finger_dir_l=(-0.5, -0.6), finger_dir_r=(0.5, -0.7)),
            dict(lean=5.2, bob=0.7, slash=1.0,
                 arm_l=((-4, 5), (-2, 12)), arm_r=((9, 3), (15, 8)),
                 finger_dir_r=(1.0, 0.35),
                 leg_l=((-4, 8), (-9, 17.5)), leg_r=((4, 8), (9, 17.5))),
            dict(lean=4.2, bob=0.5, slash=0.55,
                 arm_l=((-5, 6), (-6, 13)), arm_r=((8.5, 6), (13.5, 13)),
                 finger_dir_r=(0.9, 0.6),
                 leg_l=((-4, 8), (-9, 17.5)), leg_r=((4, 8), (9, 17.5))),
            dict(lean=2.6, bob=0.0),
        ]
    return [
        dict(lean=0.6),
        dict(lean=-1.8, bob=-0.7,
             arm_l=((-6.5, 7), (-10, 14)), arm_r=((6, -1), (10.5, -8.5)),
             finger_dir_r=(0.45, -0.8)),
        dict(lean=3.6, bob=0.6, slash=1.0,
             arm_l=((-6.5, 8), (-10.5, 15.5)), arm_r=((9, 2.5), (14.5, 7)),
             finger_dir_r=(0.9, 0.45),
             leg_l=((-3, 8), (-7, 17.5)), leg_r=((3.5, 8), (8, 17.5))),
        dict(lean=2.7, bob=0.45, slash=0.5,
             arm_l=((-6, 8), (-9.5, 16)), arm_r=((8.5, 6), (13.5, 13)),
             finger_dir_r=(0.9, 0.65),
             leg_l=((-3, 8), (-7, 17.5)), leg_r=((3.5, 8), (8, 17.5))),
        dict(lean=1.0, bob=0.0),
    ]


def boss_bat_poses():
    return [
        dict(lean=0.3, bat=14, arm_r=((6.0, 6), (9.0, 13)),
             finger_dir_r=(0.4, 0.9)),
        dict(lean=-0.8, bob=-0.7, bat=-115, arm_r=((7, -2), (11, -10)),
             finger_dir_r=(0.2, -1.0),
             arm_l=((-6, 6), (-9, 13))),
        dict(lean=-1.6, bob=-1.1, bat=-142, arm_r=((6, -4), (8.5, -11)),
             finger_dir_r=(-0.1, -1.0),
             arm_l=((-6.5, 5), (-9.5, 11)),
             leg_l=((-3, 8), (-8, 17.5)), leg_r=((3.5, 8), (8.5, 17.5))),
        dict(lean=2.2, bob=0.9, bat=30, slash=0.85,
             arm_r=((7.5, 4), (11.0, 9.5)), finger_dir_r=(1.0, 0.45),
             arm_l=((-6, 7), (-9.5, 14.5)),
             leg_l=((-3, 8), (-8, 17.5)), leg_r=((4, 8), (9.5, 17.5))),
        dict(lean=2.2, bob=0.6, bat=27,
             arm_r=((7.5, 6.5), (11.5, 13)), finger_dir_r=(0.9, 0.7),
             arm_l=((-6.5, 8), (-10.5, 15.5))),
    ]


def boss_throw_poses():
    return [
        dict(lean=0.3, rock=True, arm_r=((6.5, 7), (10.5, 14.5)),
             finger_dir_r=(0.5, 0.85)),
        dict(lean=-0.6, bob=-0.6, rock=True, arm_r=((7.5, 1), (12, -5)),
             finger_dir_r=(0.4, -0.9), arm_l=((-6, 6), (-9, 13))),
        dict(lean=-1.7, bob=-1.0, rock=True, arm_r=((5.5, -3), (8, -12)),
             finger_dir_r=(0.0, -1.0), arm_l=((-6.5, 5), (-9.5, 11)),
             leg_l=((-3, 8), (-8, 17.5)), leg_r=((3.5, 8), (8.5, 17.5))),
        dict(lean=3.0, bob=0.5, rock_fly=(46, 34),
             arm_r=((9.0, 0), (14.5, 2.5)), finger_dir_r=(1.0, 0.1),
             arm_l=((-6, 7), (-9.5, 14.5)),
             leg_l=((-3, 8), (-8, 17.5)), leg_r=((4, 8), (9.5, 17.5))),
        dict(lean=1.8, bob=0.3, rock_fly=(58, 42),
             arm_r=((8.5, 5), (13.5, 11)), finger_dir_r=(0.9, 0.55),
             arm_l=((-6.5, 8), (-10.5, 15.5))),
    ]


def death_poses(variant):
    """First three death frames are poses; last two are piles."""
    boss = variant == "boss"
    poses = [
        dict(lean=-2.6, bob=-0.6, eye=0.85, crack=0.35,
             arm_l=((-7, 2), (-12, -4)), arm_r=((8, 1), (13, -5)),
             finger_dir_l=(-0.7, -0.5), finger_dir_r=(0.7, -0.6),
             hat=("tilt", -14)),
        dict(lean=1.8, bob=2.6, squash=0.86, eye=0.5, crack=0.7,
             head_dy=2.2,
             arm_l=((-7, 9), (-12, 16)), arm_r=((8, 9), (13, 16)),
             leg_l=((-4.5, 6), (-7, 17.5)), leg_r=((4.5, 6), (8, 17.5)),
             hat=("tilt", 16)),
        dict(lean=3.4, bob=5.2, squash=0.62, eye=0.22, crack=1.0,
             head_dy=4.5, head_dx=2.0,
             arm_l=((-8, 10), (-14, 12.5)), arm_r=((9, 10), (15, 12)),
             finger_dir_l=(-0.85, 0.55), finger_dir_r=(0.85, 0.55),
             leg_l=((-5.5, 5), (-9, 17.5)), leg_r=((5.5, 5), (10, 17.5)),
             hat=("tilt", 30)),
    ]
    if boss:
        for pose in poses:
            el, wr = pose["arm_l"]
            pose["arm_l"] = ((el[0] * 0.8, el[1]), (wr[0] * 0.72, wr[1]))
        # bat swings up/back as he falls; pointing down it would
        # leave the frame (38-unit trunk from a low, squashed hand)
        for pose, bat, arm in zip(poses, (20, 150, 175),
                                  (((7, 5), (10.5, 12)), ((7.5, 8), (11, 15)),
                                   ((8, 9.5), (12, 15)))):
            pose.update(bat=bat, arm_r=arm, finger_dir_r=(0.9, 0.6))
    return poses


ANIMATIONS = {
    "zombie": dict(idle=idle_poses, walk=lambda v: walk_poses(6, v),
                   attack=attack_poses),
    "runner": dict(idle=idle_poses, walk=lambda v: walk_poses(6, v),
                   attack=attack_poses),
    "spitter": dict(idle=idle_poses, walk=lambda v: walk_poses(6, v),
                    attack=attack_poses),
    "boss": dict(idle=idle_poses, walk=lambda v: walk_poses(8, v),
                 bat=lambda v: boss_bat_poses(),
                 throw=lambda v: boss_throw_poses()),
}


def animation_frames(variant, anim, fw, fh, winter=False):
    if anim == "death":
        frames = [frame_image(fw, fh, variant, p, winter=winter)
                  for p in death_poses(variant)]
        frames.append(frame_image(fw, fh, variant, {}, winter=winter, pile_stage=3))
        frames.append(frame_image(fw, fh, variant, {}, winter=winter, pile_stage=4))
        return frames
    poses = ANIMATIONS[variant][anim](variant)
    frames = [frame_image(fw, fh, variant, p, winter=winter) for p in poses]
    if anim == "attack" and frames:
        # Entering the attack must not pop: frame 0 is idle frame 0,
        # pixel for pixel (zombie_animation_test), for every variant
        # and season.
        frames[0] = frame_image(fw, fh, variant, idle_poses(variant)[0],
                                winter=winter)
    return frames


def sheet(frames):
    w = sum(f.width for f in frames)
    h = max(f.height for f in frames)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = 0
    for f in frames:
        out.alpha_composite(f, (x, h - f.height))
        x += f.width
    return out


# ---------------------------------------------------------------- props
def render_shield(stage):
    """Stump-slice shield, 128x128. stage 0 intact, 1 cracked, 2 splintered."""
    cv = Canvas(128, 128, ss=4)
    cx = 64
    outline = [(24, 16), (44, 10), (84, 10), (104, 16), (108, 44),
               (100, 80), (82, 108), (64, 120), (46, 108), (28, 80),
               (20, 44)]
    if stage == 2:  # chunk bitten out of the upper right
        outline = [(24, 16), (44, 10), (78, 10), (84, 22), (94, 18),
                   (90, 34), (104, 40), (100, 80), (82, 108), (64, 120),
                   (46, 108), (28, 80), (20, 44)]
    cv.poly(outline, BARK_DEEP)                       # bark rim
    inner = [(cx + (x - cx) * 0.86, 64 + (y - 64) * 0.88) for x, y in outline]
    cv.poly(inner, mix(BARK_LIGHT, STEM, 0.42))       # cut wood face
    # growth rings
    for r in (38, 30, 22.5, 15.5, 9):
        cv.arc(cx, 58, r, 0, 360, 1.7, mix(BARK, BARK_DARK, 0.4))
    cv.ellipse(cx, 58, 4.2, 4.2, BARK_DARK)
    cv.ellipse(cx, 58, 2.0, 2.0, BARK_DEEP)
    # plank seams + grain
    for x in (40, 88):
        cv.capsule((x, 20), (x + (2 if x < cx else -2), 96), 1.6, BARK_DARK)
    bark_texture(cv, seed=29, density=0.35)
    # root lashing across the face
    cv.capsule((30, 34), (98, 88), 4.6, BARK_DARK)
    cv.capsule((98, 34), (30, 88), 4.6, mix(BARK_DARK, BARK, 0.4))
    cv.ellipse(cx, 61, 7.5, 7.5, BARK)
    cv.ellipse(cx, 61, 3.4, 3.4, BARK_DEEP)
    moss_patch(cv, 34, 16, 7, seed=6, strands=3, strand_len=9)
    moss_patch(cv, 92, 20, 5.5, seed=8)
    mushroom(cv, 100, 30, 1.5, tilt=0.7)
    mushroom(cv, 27, 44, 1.1, tilt=-0.8)
    if stage >= 1:
        rng = random.Random(3)
        cracks = [(64, 14, 0.2), (40, 60, -0.5)] if stage == 1 else \
            [(64, 12, 0.25), (38, 52, -0.6), (88, 66, 0.7), (58, 96, -0.2)]
        for x0, y0, drift in cracks:
            pts = [(x0 + drift * t * 6 + rng.uniform(-2.5, 2.5), y0 + t * 7.0)
                   for t in range(5 if stage == 1 else 6)]
            for a, b in zip(pts, pts[1:]):
                cv.capsule(a, b, 2.0, BARK_DEEP)
    if stage == 2:
        for x, y, ang in ((92, 30, 0.7), (46, 86, 2.2), (76, 92, 1.9)):
            cv.limb((x, y), (x + math.cos(ang) * 9, y + math.sin(ang) * 9),
                    3.6, 1.0, mix(BARK_LIGHT, STEM, 0.3))
    return cv.finish(outline_px=1.1)


def render_loot_sack():
    """Bark-and-leaf loot sack, 128x128 (no crown)."""
    cv = Canvas(128, 128, ss=4)
    body = [(64, 34), (86, 42), (102, 66), (100, 96), (82, 116),
            (46, 116), (28, 96), (26, 66), (42, 42)]
    cv.poly(body, mix(BARK, MOSS_DARK, 0.28))
    cv.poly([(42, 42), (58, 38), (52, 112), (40, 104), (28, 78)], BARK_DARK)
    bark_texture(cv, seed=37, density=0.4)
    # leaf patches sewn on
    for x, y, r, seed in ((44, 74, 11, 4), (84, 88, 9, 7), (66, 104, 8, 9)):
        moss_patch(cv, x, y, r, seed=seed)
    # tied neck: twig + vine wrap + leaves
    cv.poly([(52, 38), (58, 18), (66, 26), (72, 14), (78, 36), (70, 42),
             (58, 42)], mix(BARK, MOSS, 0.35))
    for i in range(3):
        cv.capsule((50, 36 + i * 4.5), (80, 33 + i * 4.5), 3.2, BARK_DEEP)
    cv.limb((72, 16), (85, 9), 4.6, 1.8, MOSS)
    cv.limb((58, 18), (47, 11), 4.4, 1.7, MOSS_DARK)
    mushroom(cv, 90, 52, 1.3, tilt=0.8)
    # gold coins spilling over the front
    for x, y, r in ((58, 82, 13), (82, 70, 10.5), (84, 96, 9), (44, 98, 8)):
        cv.ellipse(x, y, r, r, GOLD)
        cv.ellipse(x, y, r * 0.72, r * 0.72, GOLD_LIGHT)
        cv.arc(x, y, r * 0.5, 0, 360, 1.6, mix(GOLD, BARK_DEEP, 0.35))
    return cv.finish(outline_px=1.1)


# ---------------------------------------------------------------- outputs
def build_outputs():
    """relpath -> image. Sizes must match the files being replaced."""
    out = {}
    for variant, anims in (("zombie", ("walk", "idle", "attack", "death")),
                           ("boss", ("walk", "idle", "bat", "throw", "death"))):
        fw = fh = 64 if variant == "zombie" else 128
        for anim in anims:
            out["sprites/zombie/%s_%s.png" % (variant, anim)] = \
                sheet(animation_frames(variant, anim, fw, fh))
            out["sprites/winter/characters/%s_%s.png" % (variant, anim)] = \
                sheet(animation_frames(variant, anim, fw, fh, winter=True))
    for variant in ("runner", "spitter"):  # winter-only sheets (tint baked)
        for anim in ("walk", "idle", "attack", "death"):
            out["sprites/winter/characters/%s_%s.png" % (variant, anim)] = \
                sheet(animation_frames(variant, anim, 64, 64, winter=True))
    # menu character (warm + winter with hat)
    menu_pose = dict(lean=0.4, arm_l=((-6.5, 8), (-9.5, 16.5)),
                     arm_r=((7.5, 8), (10.5, 16)))
    out["sprites/entities/zombie/zombie.png"] = \
        frame_image(56, 80, "zombie", menu_pose)
    out["sprites/winter/characters/menu_zombie.png"] = \
        frame_image(56, 80, "zombie", menu_pose, winter=True)
    # legacy entity sheets, same sizes/layout
    out["sprites/entities/zombie/zombie_walk.png"] = \
        sheet(animation_frames("zombie", "walk", 60, 89))
    out["sprites/entities/zombie/zombie_idle.png"] = \
        sheet(animation_frames("zombie", "idle", 75, 80))
    attack = animation_frames("zombie", "attack", 70, 66)
    out["sprites/entities/zombie/zombie_attack.png"] = sheet(attack)
    singles = [(56, 66), (66, 66), (85, 66), (53, 66), (42, 66)]
    for i, ((sw, sh), pose) in enumerate(zip(singles, attack_poses("zombie")), 1):
        if i == 1:
            pose = idle_poses("zombie")[0]
        out["sprites/entities/zombie/zombie_attack%d.png" % i] = \
            frame_image(sw, sh, "zombie", pose)
    death = [frame_image(241, 246, "zombie", p) for p in death_poses("zombie")]
    death.append(frame_image(241, 246, "zombie", {}, pile_stage=3))
    death.append(frame_image(242, 246, "zombie", {}, pile_stage=4))
    out["sprites/entities/zombie/zombie_death.png"] = sheet(death)
    for i, pose in enumerate(death_poses("zombie"), 1):
        wdt = 63 if i != 3 else 64
        out["sprites/entities/zombie/zombie_death%d.png" % i] = \
            frame_image(wdt, 66 if i > 1 else 67, "zombie", pose)
    out["sprites/entities/zombie/zombie_death4.png"] = \
        frame_image(63, 66, "zombie", {}, pile_stage=3)
    out["sprites/entities/zombie/zombie_death5.png"] = \
        frame_image(63, 66, "zombie", {}, pile_stage=4)
    for stage in range(3):
        out["sprites/zombie/shield_%d.png" % stage] = render_shield(stage)
    out["sprites/zombie/loot_sack.png"] = render_loot_sack()
    return out


def contact_sheet(outputs, path):
    """Warm row next to winter row for every sheet, hats shown large."""
    from PIL import ImageDraw
    rows = []
    order = [
        ("sprites/zombie/zombie_walk.png", "sprites/winter/characters/zombie_walk.png"),
        ("sprites/zombie/zombie_idle.png", "sprites/winter/characters/zombie_idle.png"),
        ("sprites/zombie/zombie_attack.png", "sprites/winter/characters/zombie_attack.png"),
        ("sprites/zombie/zombie_death.png", "sprites/winter/characters/zombie_death.png"),
        (None, "sprites/winter/characters/runner_walk.png"),
        (None, "sprites/winter/characters/runner_attack.png"),
        (None, "sprites/winter/characters/spitter_walk.png"),
        (None, "sprites/winter/characters/spitter_attack.png"),
        ("sprites/zombie/boss_walk.png", "sprites/winter/characters/boss_walk.png"),
        ("sprites/zombie/boss_idle.png", "sprites/winter/characters/boss_idle.png"),
        ("sprites/zombie/boss_bat.png", "sprites/winter/characters/boss_bat.png"),
        ("sprites/zombie/boss_throw.png", "sprites/winter/characters/boss_throw.png"),
        ("sprites/zombie/boss_death.png", "sprites/winter/characters/boss_death.png"),
        ("sprites/entities/zombie/zombie.png",
         "sprites/winter/characters/menu_zombie.png"),
        ("sprites/zombie/shield_0.png", "sprites/zombie/shield_1.png"),
        ("sprites/zombie/shield_2.png", "sprites/zombie/loot_sack.png"),
        ("sprites/entities/zombie/zombie_walk.png",
         "sprites/entities/zombie/zombie_idle.png"),
        ("sprites/entities/zombie/zombie_attack.png",
         "sprites/entities/zombie/zombie_death.png"),
    ]
    W = 2240
    for warm, winter in order:
        cells = []
        for rel in (warm, winter):
            if rel is None:
                cells.append((rel, None))
                continue
            im = outputs[rel]
            scale = 3 if im.height <= 80 else (2 if im.height <= 130 else 1)
            if im.width * scale > W // 2 - 16:
                fit = (W // 2 - 16) / im.width
                cells.append((rel, im.resize(
                    (W // 2 - 16, int(im.height * fit)), Image.LANCZOS)))
            else:
                cells.append((rel, im.resize(
                    (im.width * scale, im.height * scale), Image.NEAREST)))
        rows.append(cells)
    H = sum(max(c[1].height if c[1] else 0 for c in row) + 26 for row in rows)
    img = Image.new("RGBA", (W, H), (74, 116, 66, 255))
    d = ImageDraw.Draw(img)
    y = 0
    for row in rows:
        rh = max(c[1].height if c[1] else 0 for c in row)
        for j, (rel, im) in enumerate(row):
            x = j * (W // 2) + 8
            d.text((x, y + 4), rel or "(winter only)", fill=(255, 255, 220, 255))
            if im:
                img.alpha_composite(im, (x, y + 22))
        y += rh + 26
    img.save(path)
    return img.size


# ---------------------------------------------------------------- checks
def _frame_bbox(img, index, fw, fh):
    """Alpha used-rect of one frame, as (x, y, end_x, end_y)."""
    return img.crop((index * fw, 0, (index + 1) * fw, fh)) \
        .getchannel("A").getbbox()


def validate_outputs(outputs):
    """Frame-margin / identity guards (zombie_animation_test rules).

    Every in-scope frame (64px zombie/runner/spitter, 128px boss,
    56x80 menu) must keep alpha >= 1px inside the frame on all sides;
    64px horns/hat stay at y >= 2 and idle/attack feet end at
    end.y 61-63; attack frame 0 equals idle frame 0 pixel for pixel;
    warm zombie idle/attack/death frame 0 keep exact bark + amber eye
    colours.  Returns a list of violation strings.
    """
    problems = []
    specs = []  # (relpath, frame_w, frame_h, anim)
    for anim in ("walk", "idle", "attack", "death"):
        specs.append(("sprites/zombie/zombie_%s.png" % anim, 64, 64, anim))
        specs.append(("sprites/winter/characters/zombie_%s.png" % anim,
                      64, 64, anim))
        for variant in ("runner", "spitter"):
            specs.append(("sprites/winter/characters/%s_%s.png"
                          % (variant, anim), 64, 64, anim))
    for anim in ("walk", "idle", "bat", "throw", "death"):
        specs.append(("sprites/zombie/boss_%s.png" % anim, 128, 128, anim))
        specs.append(("sprites/winter/characters/boss_%s.png" % anim,
                      128, 128, anim))
    specs.append(("sprites/entities/zombie/zombie.png", 56, 80, "menu"))
    specs.append(("sprites/winter/characters/menu_zombie.png", 56, 80, "menu"))
    for rel, fw, fh, anim in specs:
        img = outputs[rel]
        for i in range(img.width // fw):
            box = _frame_bbox(img, i, fw, fh)
            if box is None:
                problems.append("%s frame %d is empty" % (rel, i))
                continue
            x0, y0, x1, y1 = box
            if x0 < 1 or y0 < 1 or x1 > fw - 1 or y1 > fh - 1:
                problems.append("%s frame %d touches frame edge %s"
                                % (rel, i, box))
            if fw == 64 and y0 < 2:
                problems.append("%s frame %d horns/hat at y=%d (< 2)"
                                % (rel, i, y0))
            if fw == 64 and anim in ("idle", "attack") and not 61 <= y1 <= 63:
                problems.append("%s frame %d feet end.y=%d (want 61-63)"
                                % (rel, i, y1))
    pairs = [("sprites/zombie/zombie_idle.png",
              "sprites/zombie/zombie_attack.png"),
             ("sprites/winter/characters/zombie_idle.png",
              "sprites/winter/characters/zombie_attack.png"),
             ("sprites/winter/characters/runner_idle.png",
              "sprites/winter/characters/runner_attack.png"),
             ("sprites/winter/characters/spitter_idle.png",
              "sprites/winter/characters/spitter_attack.png")]
    for idle_rel, attack_rel in pairs:
        idle0 = outputs[idle_rel].crop((0, 0, 64, 64)).tobytes()
        attack0 = outputs[attack_rel].crop((0, 0, 64, 64)).tobytes()
        if idle0 != attack0:
            problems.append("%s frame 0 != %s frame 0 (attack pop)"
                            % (attack_rel, idle_rel))
    for anim in ("idle", "attack", "death"):
        rel = "sprites/zombie/zombie_%s.png" % anim
        frame0 = outputs[rel].crop((0, 0, 64, 64))
        pixels = list(frame0.getdata())
        for name, colour in (("bark", BARK), ("amber eye", EYE)):
            if not any(px[:3] == colour and px[3] > 230 for px in pixels):
                problems.append("%s frame 0 lost exact %s colour %s"
                                % (rel, name, colour))
    return problems


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--contact-sheet", default=None)
    args = ap.parse_args()
    outputs = build_outputs()
    problems = validate_outputs(outputs)
    if problems:
        for problem in problems:
            print("VALIDATION: " + problem)
        print("%d validation problem(s); nothing written" % len(problems))
        return 1
    print("validation ok: frame margins, attack frame 0, bark/amber")
    for rel, img in sorted(outputs.items()):
        path = os.path.join(REPO, rel)
        if os.path.exists(path):
            old = Image.open(path).size
            if old != img.size:
                print("SIZE MISMATCH %s: existing %s, generated %s"
                      % (rel, old, img.size))
                return 1
        img.save(path)
        print("%s %dx%d" % (rel, img.width, img.height))
    if args.contact_sheet:
        size = contact_sheet(outputs, args.contact_sheet)
        print("contact sheet %s %dx%d" % (args.contact_sheet, size[0], size[1]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
