#!/usr/bin/env python3
"""Перекраска Cubism 2 в единую мультяшную палитру (2026-12-23).

Жалоба владельца: «графика кислотная, цвета не подходят друг к другу».
Диагноз по аудиту: трава — холодный изумруд #27ae60 (S=78%) с тёмными
штрихами и шахматкой; кнопки меню одновременно лайм/синий/фиолет/
янтарь/розовый; герой — оранжевый+циан на полной насыщенности; небо
насыщенно-синее; зима — белый снег с тёмно-зелёными штрихами и алым.

Что делает скрипт (воспроизводимо, без блюра, альфа и ступени шейдинга
сохраняются — трансформ попиксельный в HSL):
  1. Спрайты sprites/**/*.png (+ lobby jpg) по категориям: земля тише и
     теплее (изумруд -> тёплый лист, насыщенность больших поверхностей
     <= ~50%, светлота сжата к средней — шахматка и штрихи мягче),
     персонажи/предметы — умеренный кап насыщенности и сдвиг оттенков
     в одну семью (циан -> бирюза, маджента -> коралл, фиолет -> пыльный),
     город — тёплые серые, асфальт светлее/тротуар темнее, зима — снег
     не белый, тёмные зелёные штрихи подняты по светлоте.
  2. Цветовые литералы в коде (.gd/.tres/.tscn): тот же HSL-трансформ +
     явные замены радужных кнопок на палитру scripts/cartoon_palette.gd
     (Create Room фиолет -> бирюзово-синяя, Shop розовый -> коралл,
     Contracts янтарь -> золото, Play лайм -> лист).
  3. Константы генераторов tools/generate_*.py — явными заменами ниже,
     чтобы перегенерация не вернула кислоту.

Запуск из корня репозитория:  python3 tools/recolor_cartoon_palette.py
Скрипт рассчитан на исходный (кислотный) арт; повторный запуск почти
идемпотентен (трансформ сжимающий), но канонический путь — один раз
поверх оригиналов. Палитра-источник правды: scripts/cartoon_palette.gd.
"""
import colorsys
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def _lerp(a, b, t):
    return a + (b - a) * t


def harmonize_hue(h):
    """Сдвиг оттенка (градусы) в тёплую мультяшную семью.

    Кусочно-линейно с неподвижными точками в целевой зоне, чтобы
    повторный запуск не уводил цвета дальше.
    """
    # (вход, выход): изумруд/циан -> тёплый лист/бирюза, фиолет -> пыльный
    # перивинкль, маджента/розовый -> коралл, остальное почти на месте.
    points = [
        (0, 4), (20, 18), (40, 38), (60, 62), (80, 82), (100, 100),
        (120, 108), (145, 112), (160, 132), (172, 168), (195, 185),
        (215, 208), (240, 222), (265, 238), (290, 252), (315, 330),
        (340, 348), (360, 364),
    ]
    h %= 360
    for (x0, y0), (x1, y1) in zip(points, points[1:]):
        if x0 <= h <= x1:
            return (_lerp(y0, y1, (h - x0) / (x1 - x0))) % 360
    return h


def transform_rgb(r, g, b, sat_cap, sat_scale=1.0, light_mid=None,
                  light_compress=1.0, light_lift=0.0, warm_gray=0.0,
                  green_floor=None, snow_cap=None):
    """HSL-трансформ одного пикселя (0-255) -> (r, g, b)."""
    h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
    if s > 0.04:  # серые/чернила оттенок не трогаем
        h = harmonize_hue(h * 360) / 360
    s *= sat_scale
    if s > sat_cap:  # мягкий кап: акценты остаются ярче фона
        s = sat_cap + (s - sat_cap) * 0.22
    if light_mid is not None:
        l = light_mid + (l - light_mid) * light_compress
    l = min(1.0, max(0.0, l + light_lift * (1.0 - l)))
    hue_deg = h * 360
    if green_floor is not None and 70 <= hue_deg <= 175 and s > 0.12:
        l = max(l, green_floor)  # зимние штрихи травы не чернеют на снегу
    if snow_cap is not None and l > snow_cap and s < 0.35:
        l = snow_cap + (l - snow_cap) * 0.4  # снег не чисто белый
    rr, gg, bb = colorsys.hls_to_rgb(h, l, s)
    if warm_gray and s < 0.22:  # тёплые серые города/камня
        rr = min(1.0, rr * (1 + warm_gray))
        bb = bb * (1 - warm_gray * 0.9)
    return (round(rr * 255), round(gg * 255), round(bb * 255))


# Категории спрайтов: путь -> параметры transform_rgb.
def profile_for(path):
    p = path.replace(os.sep, "/")
    if "/winter/" in p and any(k in p for k in
                               ("tiles", "grass", "bush", "preview")):
        return dict(sat_cap=0.30, sat_scale=0.68, light_mid=0.62,
                    light_compress=0.86, green_floor=0.52, snow_cap=0.93)
    if "/winter/" in p:
        return dict(sat_cap=0.55, sat_scale=0.88, snow_cap=0.94)
    if "city_tiles" in p or "city_preview" in p:
        return dict(sat_cap=0.46, sat_scale=0.88, light_mid=0.46,
                    light_compress=0.80, warm_gray=0.05)
    if "bush" in p:  # куст темнее травы: контраст силуэта
        return dict(sat_cap=0.40, sat_scale=0.76, light_mid=0.32,
                    light_compress=0.90)
    if any(k in p for k in ("grass_tiles", "island_tiles", "tileset",
                            "island_preview")):
        return dict(sat_cap=0.38, sat_scale=0.72, light_mid=0.50,
                    light_compress=0.82, light_lift=0.05, warm_gray=0.03)
    if "/modes/" in p or p.endswith(".jpg"):
        return dict(sat_cap=0.52, sat_scale=0.85, warm_gray=0.02)
    if "/effects/" in p:
        return dict(sat_cap=0.68, sat_scale=0.92)
    # персонажи, броня, оружие, предметы, сундуки, самолёт, UI, иконки
    return dict(sat_cap=0.60, sat_scale=0.90)


def recolor_image(path):
    prof = profile_for(path)
    im = Image.open(path)
    has_alpha = im.mode in ("RGBA", "LA", "P")
    im = im.convert("RGBA" if has_alpha else "RGB")
    cache = {}
    out = []
    if has_alpha:
        for r, g, b, a in im.getdata():
            if a == 0:
                out.append((r, g, b, a))
                continue
            key = (r, g, b)
            if key not in cache:
                cache[key] = transform_rgb(r, g, b, **prof)
            nr, ng, nb = cache[key]
            out.append((nr, ng, nb, a))
    else:
        for r, g, b in im.getdata():
            key = (r, g, b)
            if key not in cache:
                cache[key] = transform_rgb(r, g, b, **prof)
            out.append(cache[key])
    im.putdata(out)
    if path.lower().endswith((".jpg", ".jpeg")):
        im.convert("RGB").save(path, quality=90)
    else:
        im.save(path)
    return len(cache)


# Явные замены: радуга кнопок и ключевые поверхности -> палитра.
# Применяются к .gd/.tres/.tscn до общего HSL-трансформа литералов;
# целевые цвета уже внутри капов, трансформ их почти не двигает.
CODE_REPLACEMENTS = [
    # Play: лайм -> лист
    ("60d458", "74c365"), ("299c43", "4ca85c"), ("17652e", "357a45"),
    # Find Match / базовая синяя: электрик -> спокойная синяя
    ("499fff", "6fa8d8"), ("2862ce", "4477ac"), ("193e91", "2f567e"),
    # Create Room: фиолет -> бирюзово-синяя
    ("ae79f5", "63b3a6"), ("7743cc", "3f8a7d"), ("49268f", "2c655c"),
    # Contracts: янтарь -> золото
    ("ffb547", "f2c063"), ("e57822", "de9a3c"), ("a34416", "a96f28"),
    # Shop: розовый -> коралл
    ("f875a3", "ee9a7e"), ("d83c70", "d96c52"), ("95244e", "a34a38"),
    # Тихая кнопка: сланец теплее/мягче
    ("7187a5", "8ca3b8"), ("465c7b", "5d748c"), ("293b55", "40556b"),
    # Гирлянда/акценты меню: неон -> палитра
    ("ff5454", "e0685c"), ("ffcd40", "f2c063"), ("54beff", "7fb6d9"),
    ("ff82c8", "ee9a7e"), ("8cff96", "8fce7a"), ("ffd440", "f2c063"),
    ("d82634", "c6504a"), ("2470c8", "4477ac"), ("1d9e6c", "4ca85c"),
    ("f58220", "e07b45"), ("ffd94d", "f6c453"), ("e8a91c", "de9a3c"),
    ("ffd455", "f2c063"), ("3d6db3", "4477ac"),
    # Небо/земля меню и дропа
    ("2865af", "4e8fc4"), ("8fd4ee", "b9dfef"), ("70b957", "79b657"),
    ("4c9440", "4f8a4c"), ("a9744a", "b08968"), ("7d5233", "8a6a4f"),
    ("10265c", "2c4470"), ("79bde0", "9fcbe8"), ("f4faff", "edf4f8"),
    ("b9d9f2", "c7dcec"), ("17684e", "40765f"), ("0f4d3a", "2f5c4a"),
    ("2e7fd9", "4e8fc4"), ("4aa3e8", "6fa8d8"), ("79c4f2", "9fcbe8"),
    ("a8dcf7", "c4e4f2"), ("3f9e4d", "5da354"), ("2c7a38", "417a44"),
    ("ff8c2e", "e07b45"), ("ffa04d", "ee9a5e"), ("ff5252", "de5b4d"),
    ("7df9ff", "a8d8ec"), ("22304a", "2a3247"),
    # HUD: циан/фиолет панелей и подписей -> инфо-синий/пыльный
    ("211450", "2e2a4a"), ("8e68e8", "9a86c8"), ("fff08a", "f6dd9a"),
    ("e8ddff", "d8d2ec"), ("0e7fb5", "3f7fae"), ("14a3d9", "5b9cc4"),
    ("06283d", "1d3448"), ("f29e0d", "de9a3c"), ("ffb62e", "f2c063"),
    ("5c3802", "6b4a1a"), ("1d3a52", "2c4258"), ("2a5578", "44688a"),
    ("7fd4ff", "a8d8ec"), ("0a1c2c", "16283a"),
]

# Константы генераторов: (файл, старая строка, новая строка).
GENERATOR_REPLACEMENTS = [
    ("tools/generate_grass_tiles.py",
     "BASES = [\n    (39, 174, 96), (41, 178, 100), (37, 170, 93), (40, 176, 98),\n    (36, 167, 91), (42, 180, 102), (38, 172, 95), (40, 175, 97),\n]",
     "BASES = [  # CartoonPalette GRASS family (warm leaf, S~45%)\n    (121, 182, 87), (124, 186, 90), (118, 178, 84), (122, 184, 88),\n    (116, 176, 82), (126, 188, 92), (120, 180, 86), (123, 185, 89),\n]"),
    ("tools/generate_grass_tiles.py",
     "DARK = [(24, 120, 66), (27, 132, 72), (21, 112, 60)]",
     "DARK = [(79, 138, 76), (86, 148, 80), (72, 128, 70)]"),
    ("tools/generate_grass_tiles.py",
     "MID = [(34, 153, 84), (39, 165, 92), (31, 145, 80)]",
     "MID = [(94, 156, 82), (102, 166, 88), (88, 148, 78)]"),
    ("tools/generate_grass_tiles.py",
     "LIGHT = [(72, 201, 128), (82, 208, 136), (64, 192, 120)]",
     "LIGHT = [(148, 204, 118), (158, 212, 126), (140, 196, 112)]"),
    ("tools/generate_grass_tiles.py",
     "PATCH_DARK = (24, 130, 70, 46)",
     "PATCH_DARK = (79, 138, 76, 46)"),
    ("tools/generate_grass_tiles.py",
     "PATCH_LIGHT = (110, 226, 158, 38)",
     "PATCH_LIGHT = (168, 220, 140, 38)"),
    ("tools/generate_nature_tiles.py",
     "GRASS = (39, 174, 96)", "GRASS = (121, 182, 87)"),
    ("tools/generate_nature_tiles.py",
     "GRASS_DARK = (27, 132, 72)", "GRASS_DARK = (86, 148, 80)"),
    ("tools/generate_nature_tiles.py",
     "GRASS_LIGHT = (82, 208, 136)", "GRASS_LIGHT = (158, 212, 126)"),
    ("tools/generate_city_tiles.py",
     "ASPHALT = (58, 62, 74)", "ASPHALT = (76, 82, 96)"),
    ("tools/generate_city_tiles.py",
     "ASPHALT_LIGHT = (66, 70, 84)", "ASPHALT_LIGHT = (86, 92, 106)"),
    ("tools/generate_city_tiles.py",
     "LINE = (245, 200, 80)", "LINE = (233, 180, 76)"),
    ("tools/generate_city_tiles.py",
     "ZEBRA = (232, 236, 240)", "ZEBRA = (243, 234, 210)"),
    ("tools/generate_city_tiles.py",
     "SIDEWALK = (168, 172, 180)", "SIDEWALK = (181, 175, 164)"),
    ("tools/generate_city_tiles.py",
     "SIDEWALK_DARK = (148, 152, 162)", "SIDEWALK_DARK = (160, 154, 144)"),
    ("tools/generate_hero_sheet.py",
     "TEAL = (14, 157, 180, 255)", "TEAL = (62, 142, 138, 255)"),
    ("tools/generate_hero_sheet.py",
     "TEAL_DARK = (9, 110, 134, 255)", "TEAL_DARK = (44, 104, 102, 255)"),
    ("tools/generate_hero_sheet.py",
     "TEAL_LIGHT = (64, 196, 214, 255)", "TEAL_LIGHT = (110, 184, 176, 255)"),
    ("tools/generate_hero_sheet.py",
     "ORANGE = (240, 125, 24, 255)", "ORANGE = (224, 123, 69, 255)"),
    ("tools/generate_hero_sheet.py",
     "ORANGE_DARK = (200, 90, 12, 255)", "ORANGE_DARK = (186, 96, 52, 255)"),
    ("tools/generate_hero_sheet.py",
     "PANTS = (48, 104, 190, 255)", "PANTS = (62, 95, 143, 255)"),
    ("tools/generate_hero_sheet.py",
     "PANTS_DARK = (34, 76, 148, 255)", "PANTS_DARK = (44, 70, 112, 255)"),
    ("tools/generate_winter_character_sprites.py",
     "RED_DARK = (122, 18, 32, 255)", "RED_DARK = (140, 52, 50, 255)"),
    ("tools/generate_winter_character_sprites.py",
     "RED = (190, 28, 44, 255)", "RED = (198, 80, 74, 255)"),
    ("tools/generate_winter_character_sprites.py",
     "RED_LIGHT = (232, 64, 72, 255)", "RED_LIGHT = (222, 110, 100, 255)"),
    ("tools/generate_winter_character_sprites.py",
     "RED_PALE = (248, 112, 104, 255)", "RED_PALE = (240, 150, 138, 255)"),
    ("tools/generate_armor_sprites.py",
     "YELLOW = (255, 201, 40, 255)", "YELLOW = (233, 180, 76, 255)"),
    ("tools/generate_armor_sprites.py",
     "YELLOW_DARK = (224, 148, 16, 255)", "YELLOW_DARK = (196, 138, 52, 255)"),
]

# Кнопки главного меню заданы float-тройками в MainMenu.tscn.
FLOAT_REPLACEMENTS = [
    # subtitle ribbon orange -> coral accent
    ("Color(0.91, 0.486, 0.125, 1)", "Color(0.851, 0.424, 0.322, 1)"),
    # Play lime -> leaf
    ("Color(0.161, 0.612, 0.263, 1)", "Color(0.298, 0.659, 0.361, 1)"),
    ("Color(0.376, 0.831, 0.345, 1)", "Color(0.455, 0.765, 0.396, 1)"),
    ("Color(0.09, 0.396, 0.18, 1)", "Color(0.208, 0.478, 0.271, 1)"),
    ("Color(0.45, 0.95, 0.4, 1)", "Color(0.561, 0.812, 0.478, 1)"),
    # Find Match electric blue -> calm blue
    ("Color(0.157, 0.384, 0.808, 1)", "Color(0.267, 0.467, 0.675, 1)"),
    ("Color(0.286, 0.624, 1, 1)", "Color(0.435, 0.659, 0.847, 1)"),
    ("Color(0.098, 0.243, 0.569, 1)", "Color(0.184, 0.337, 0.494, 1)"),
    ("Color(0.3, 0.65, 1, 1)", "Color(0.498, 0.714, 0.851, 1)"),
    # Create Room violet -> teal-blue
    ("Color(0.467, 0.263, 0.8, 1)", "Color(0.247, 0.541, 0.49, 1)"),
    ("Color(0.682, 0.475, 0.961, 1)", "Color(0.388, 0.702, 0.651, 1)"),
    ("Color(0.286, 0.149, 0.561, 1)", "Color(0.173, 0.396, 0.361, 1)"),
    ("Color(0.7, 0.5, 1, 1)", "Color(0.498, 0.812, 0.749, 1)"),
    # Contracts amber -> gold
    ("Color(0.898, 0.471, 0.133, 1)", "Color(0.871, 0.604, 0.235, 1)"),
    ("Color(1, 0.71, 0.278, 1)", "Color(0.949, 0.753, 0.388, 1)"),
    ("Color(0.639, 0.263, 0.086, 1)", "Color(0.663, 0.435, 0.157, 1)"),
    ("Color(1, 0.72, 0.3, 1)", "Color(0.949, 0.753, 0.388, 1)"),
    # Shop pink -> coral
    ("Color(0.847, 0.235, 0.439, 1)", "Color(0.851, 0.424, 0.322, 1)"),
    ("Color(0.973, 0.459, 0.639, 1)", "Color(0.933, 0.604, 0.494, 1)"),
    ("Color(0.584, 0.141, 0.306, 1)", "Color(0.639, 0.29, 0.22, 1)"),
    ("Color(1, 0.45, 0.68, 1)", "Color(0.933, 0.604, 0.494, 1)"),
    # Settings slate -> softer slate
    ("Color(0.275, 0.361, 0.482, 1)", "Color(0.365, 0.455, 0.549, 1)"),
    # HP-бар: лайм -> спокойный зелёный палитры
    ("Color(0.45, 0.85, 0.25, 1.0)", "Color(0.384, 0.725, 0.435, 1.0)"),
    ("Color(0.45, 0.85, 0.25)", "Color(0.384, 0.725, 0.435)"),
    ("Color(0.443, 0.529, 0.647, 1)", "Color(0.549, 0.639, 0.722, 1)"),
    ("Color(0.161, 0.231, 0.333, 1)", "Color(0.251, 0.333, 0.42, 1)"),
]

HEX_RE = re.compile(r'Color\("(#?)([0-9a-fA-F]{6})"\)')
FLOAT_RE = re.compile(
    r'Color\(\s*([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)\s*,'
    r'\s*([0-9]*\.?[0-9]+)(\s*,\s*[^)]+)?\)')


def _fmt(v):
    s = f"{v:.3f}".rstrip("0").rstrip(".")
    return s if s else "0"


def recolor_code_text(text):
    for old, new in FLOAT_REPLACEMENTS:
        text = text.replace(old, new)
    for old, new in CODE_REPLACEMENTS:
        text = re.sub(r'(?i)(?<![0-9a-f])' + old + r'(?![0-9a-f])',
                      new, text)
    # Оставшиеся hex-литералы Color("...") — общим трансформом.
    def hex_sub(m):
        hx = m.group(2)
        r, g, b = (int(hx[i:i + 2], 16) for i in (0, 2, 4))
        nr, ng, nb = transform_rgb(r, g, b, sat_cap=0.62, sat_scale=0.92)
        return 'Color("%s%02x%02x%02x")' % (m.group(1), nr, ng, nb)
    text = HEX_RE.sub(hex_sub, text)

    # Float-литералы Color(r, g, b[, a]): пропускаем modulate-множители
    # (>1) и почти-серые/чернила; альфу и выражения не трогаем.
    def float_sub(m):
        r, g, b = (float(m.group(i)) for i in (1, 2, 3))
        if max(r, g, b) > 1.0:
            return m.group(0)
        nr, ng, nb = transform_rgb(round(r * 255), round(g * 255),
                                   round(b * 255), sat_cap=0.62,
                                   sat_scale=0.92)
        alpha = m.group(4) or ""
        return "Color(%s, %s, %s%s)" % (
            _fmt(nr / 255), _fmt(ng / 255), _fmt(nb / 255), alpha)
    return FLOAT_RE.sub(float_sub, text)


def main():
    changed = 0
    for base, _dirs, files in os.walk(os.path.join(ROOT, "sprites")):
        for name in sorted(files):
            if name.lower().endswith((".png", ".jpg", ".jpeg")):
                path = os.path.join(base, name)
                n = recolor_image(path)
                changed += 1
                print("sprite", os.path.relpath(path, ROOT), n, "colors")
    for icon in ("icon.png", "icon_192.png", "icon_adaptive_foreground.png",
                 "icon_adaptive_background.png"):
        path = os.path.join(ROOT, icon)
        if os.path.exists(path):
            recolor_image(path)
            changed += 1
            print("sprite", icon)
    for sub in ("scripts", "autoloads", "scenes"):
        for base, _dirs, files in os.walk(os.path.join(ROOT, sub)):
            for name in sorted(files):
                if not name.endswith((".gd", ".tres", ".tscn")):
                    continue
                if name == "cartoon_palette.gd":
                    continue  # источник правды не перекрашиваем
                path = os.path.join(base, name)
                with open(path, encoding="utf-8") as fh:
                    old = fh.read()
                new = recolor_code_text(old)
                if new != old:
                    with open(path, "w", encoding="utf-8") as fh:
                        fh.write(new)
                    changed += 1
                    print("code", os.path.relpath(path, ROOT))
    for rel, old, new in GENERATOR_REPLACEMENTS:
        path = os.path.join(ROOT, rel)
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
        if old in text:
            with open(path, "w", encoding="utf-8") as fh:
                fh.write(text.replace(old, new))
            changed += 1
            print("generator", rel)
        elif new not in text:
            print("WARN generator pattern not found:", rel, old[:50],
                  file=sys.stderr)
    print("done, files touched:", changed)


if __name__ == "__main__":
    main()
