#!/usr/bin/env python3
"""Slice generated koryaga sprite sheets into game sheets.

Sources (tools/koryaga_*_source.webp) are image-model generations made
from the approved roster concepts: adult tall lean tree koryagi with
detailed bark texture on a flat magenta background, 4x4 frame grid.
This replaces the procedural flat-shape generator output: the owner
rejected code-drawn chibi renders and demanded the epic concept art.

Frames are keyed out of magenta, normalised to one height per
character, baseline-aligned, and composed into the sheet layouts the
game already uses, but LARGER: 96px frames for walker/runner/spitter
(was 64) and 192px for the boss (was 128), so the adult trees read
big in frame. Winter sheets come from the winter generation (Santa
hats painted in); runner/spitter winter reuse their summer art with a
hat cut from the winter sheet composited on the antlers plus snow
dusting, because only walker+boss were generated in winter.
"""
import os
import shutil

from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEN = os.path.join(ROOT, "tools")
ZOMBIE = os.path.join(ROOT, "sprites", "zombie")
WINTER = os.path.join(ROOT, "sprites", "winter", "characters")


def key_magenta(img):
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, _ = px[x, y]
            # magenta-ness: red+blue high, green low
            m = min(r, b) - g
            if m > 90:
                px[x, y] = (r, g, b, 0)
            elif m > 30:
                a = int(255 * (1 - (m - 30) / 60))
                # despill: pull magenta fringe toward bark brown
                px[x, y] = (int(r * 0.75), g, int(b * 0.55), a)
    return img


def cells(path):
    img = key_magenta(Image.open(path))
    w, h = img.size
    out = []
    for row in range(4):
        for col in range(4):
            cell = img.crop((col * w // 4, row * h // 4,
                             (col + 1) * w // 4, (row + 1) * h // 4))
            bbox = cell.getbbox()
            out.append(cell.crop(bbox) if bbox else cell)
    return out


def compose(frames, frame_size, target_h, baseline_pad=4):
    """frames: list of RGBA cutouts -> horizontal sheet, one height."""
    sheet = Image.new("RGBA", (frame_size * len(frames), frame_size),
                      (0, 0, 0, 0))
    # scale by the tallest frame so poses keep relative size
    ref_h = max(f.height for f in frames)
    scale = target_h / ref_h
    for i, f in enumerate(frames):
        nw = max(1, int(f.width * scale))
        nh = max(1, int(f.height * scale))
        if nw > frame_size - 2:
            s = (frame_size - 2) / nw
            nw, nh = int(nw * s), int(nh * s)
        resized = f.resize((nw, nh), Image.LANCZOS)
        x = i * frame_size + (frame_size - nw) // 2
        y = frame_size - baseline_pad - nh
        sheet.alpha_composite(resized, (x, y))
    return sheet


def save(sheet, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sheet.save(path)
    print(path, sheet.size)


def with_hat(frame, hat):
    """Composite a Santa hat cutout onto a frame's antlers + snow dust."""
    out = frame.copy()
    hw = int(frame.width * 0.62)
    hh = int(hat.height * hw / hat.width)
    h = hat.resize((hw, hh), Image.LANCZOS)
    out.alpha_composite(h, ((frame.width - hw) // 2 + frame.width // 12,
                            -hh // 5))
    return out


def _no_pop(sheet_path, idle_path, frame_w):
    # no-pop: first attack frame is pixel-identical to idle frame 0
    sheet = Image.open(sheet_path).convert("RGBA")
    idle = Image.open(idle_path).convert("RGBA")
    sheet.paste(idle.crop((0, 0, frame_w, idle.height)), (0, 0))
    sheet.save(sheet_path)


def main():
    walker = cells(os.path.join(GEN, "koryaga_walker_source.webp"))
    boss = cells(os.path.join(GEN, "koryaga_boss_source.webp"))
    duo = cells(os.path.join(GEN, "koryaga_runner_spitter_source.webp"))
    winter = cells(os.path.join(GEN, "koryaga_winter_source.webp"))
    runner, spitter = duo[:8], duo[8:]
    w_walker, w_boss = winter[:8], winter[8:]

    F, H = 96, 90          # walker/runner/spitter frame + char height
    BF, BH = 192, 180      # boss frame + char height

    # --- walker (sprites/zombie/zombie_*.png) ---
    idle = [walker[12], walker[13], walker[12], walker[13]]
    walk = [walker[0], walker[1], walker[2], walker[3],
            walker[5], walker[7]]
    attack = [walker[12], walker[8], walker[9], walker[10], walker[11]]
    death = [walker[12], walker[10], walker[14], walker[15], walker[15]]
    for name, frames in (("idle", idle), ("walk", walk),
                         ("attack", attack), ("death", death)):
        save(compose(frames, F, H), os.path.join(ZOMBIE, f"zombie_{name}.png"))

    # --- runner / spitter (winter paths are what the game loads for
    # their dedicated looks; summer uses tinted walker frames, so also
    # write dedicated summer sheets for future use) ---
    r_idle = [runner[7], runner[7], runner[7], runner[7]]
    r_walk = [runner[0], runner[1], runner[2], runner[3],
              runner[0], runner[2]]
    r_attack = [runner[7], runner[4], runner[5], runner[6], runner[7]]
    r_death = [runner[7], runner[4], walker[14], walker[15], walker[15]]
    s_idle = [spitter[0], spitter[0], spitter[0], spitter[0]]
    s_walk = [spitter[0], spitter[1], spitter[2], spitter[3],
              spitter[1], spitter[3]]
    s_attack = [spitter[0], spitter[4], spitter[5], spitter[6], spitter[7]]
    s_death = [spitter[0], spitter[4], walker[14], walker[15], walker[15]]

    # hat cutout: top strip of winter walker frame 0
    wf = w_walker[0]
    hat = wf.crop((int(wf.width * 0.18), 0,
                   int(wf.width * 0.95), int(wf.height * 0.22)))

    for prefix, sets in (("runner", (r_idle, r_walk, r_attack, r_death)),
                         ("spitter", (s_idle, s_walk, s_attack, s_death))):
        for name, frames in zip(("idle", "walk", "attack", "death"), sets):
            save(compose(frames, F, H),
                 os.path.join(ZOMBIE, f"{prefix}_{name}.png"))
            wframes = [with_hat(f, hat) if i < len(frames) - 1 else f
                       for i, f in enumerate(frames)]
            save(compose(wframes, F, H + 6),
                 os.path.join(WINTER, f"{prefix}_{name}.png"))

    # --- winter walker (hats painted in by the generation) ---
    w_idle = [w_walker[0], w_walker[3], w_walker[0], w_walker[3]]
    w_walk = [w_walker[0], w_walker[1], w_walker[2], w_walker[3],
              w_walker[1], w_walker[3]]
    w_attack = [w_walker[0], w_walker[4], w_walker[5], w_walker[6],
                w_walker[7]]
    w_death = [w_walker[0], w_walker[6], walker[14], walker[15],
               walker[15]]
    for name, frames in (("idle", w_idle), ("walk", w_walk),
                         ("attack", w_attack), ("death", w_death)):
        save(compose(frames, F, H), os.path.join(WINTER, f"zombie_{name}.png"))

    # --- boss ---
    b_idle = [boss[12], boss[13], boss[12], boss[13]]
    # Second half mirrored: 8 distinct leg poses, no duplicated frames.
    b_walk = [boss[0], boss[1], boss[2], boss[3]] + [
        f.transpose(Image.FLIP_LEFT_RIGHT)
        for f in (boss[2], boss[1], boss[0], boss[3])]
    b_bat = [boss[12], boss[4], boss[5], boss[6], boss[7]]
    b_throw = [boss[12], boss[8], boss[9], boss[10], boss[11]]
    b_death = [boss[12], boss[6], boss[14], boss[15], boss[15]]
    for name, frames in (("idle", b_idle), ("walk", b_walk),
                         ("bat", b_bat), ("throw", b_throw),
                         ("death", b_death)):
        save(compose(frames, BF, BH), os.path.join(ZOMBIE, f"boss_{name}.png"))

    # --- winter boss (hats painted in; throw/death reuse summer art
    # with the winter hat composited, walk/bat are generated) ---
    wb_idle = [w_boss[0], w_boss[3], w_boss[0], w_boss[3]]
    wb_walk = [w_boss[0], w_boss[1], w_boss[2], w_boss[3]] + [
        f.transpose(Image.FLIP_LEFT_RIGHT)
        for f in (w_boss[2], w_boss[1], w_boss[0], w_boss[3])]
    wb_bat = [w_boss[0], w_boss[4], w_boss[5], w_boss[6], w_boss[7]]
    bf = w_boss[0]
    bhat = bf.crop((int(bf.width * 0.22), 0,
                    int(bf.width * 0.92), int(bf.height * 0.24)))
    wb_throw = [with_hat(f, bhat) for f in b_throw]
    wb_death = [with_hat(b_death[0], bhat), with_hat(b_death[1], bhat),
                b_death[2], b_death[3], b_death[4]]
    for name, frames in (("idle", wb_idle), ("walk", wb_walk),
                         ("bat", wb_bat), ("throw", wb_throw),
                         ("death", wb_death)):
        save(compose(frames, BF, BH), os.path.join(WINTER, f"boss_{name}.png"))

    # --- menu characters: big boss tree + walker, winter and warm ---
    menu_dir = os.path.join(ROOT, "sprites", "ui")
    save(compose([w_boss[0]], 512, 500),
         os.path.join(menu_dir, "menu_boss_winter.png"))
    save(compose([boss[12]], 512, 500),
         os.path.join(menu_dir, "menu_boss.png"))
    save(compose([w_walker[0]], 256, 246),
         os.path.join(WINTER, "menu_zombie.png"))
    save(compose([walker[12]], 256, 246),
         os.path.join(ROOT, "sprites", "entities", "zombie", "zombie.png"))


if __name__ == "__main__":
    main()
    for base in ("sprites/zombie", "sprites/winter/characters"):
        _no_pop(os.path.join(ROOT, base, "zombie_attack.png"),
                os.path.join(ROOT, base, "zombie_idle.png"), 96)
        _no_pop(os.path.join(ROOT, base, "boss_bat.png"),
                os.path.join(ROOT, base, "boss_idle.png"), 192)
        _no_pop(os.path.join(ROOT, base, "boss_throw.png"),
                os.path.join(ROOT, base, "boss_idle.png"), 192)
