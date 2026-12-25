"""Slice generated ROOTRING sheets (flat white bg) into game sprites.

White is removed by flood-fill from the cell borders, so white details
inside an object (mushroom spots, medkit cross) survive.  Each cell is
trimmed to its content bbox and fitted into the target canvas.
"""
from collections import deque
from PIL import Image


def remove_white_bg(im: Image.Image, tol: int = 28) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    seen = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if seen[y][x]:
            continue
        r, g, b, a = px[x, y]
        if a == 0 or (r > 255 - tol and g > 255 - tol and b > 255 - tol):
            seen[y][x] = True
            px[x, y] = (r, g, b, 0)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx]:
                    q.append((nx, ny))
    return im


def cell(sheet: Image.Image, cols: int, rows: int, col: int, row: int) -> Image.Image:
    cw, ch = sheet.size[0] // cols, sheet.size[1] // rows
    return sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))


def fit(im: Image.Image, size: tuple, pad: int = 2, anchor_bottom: bool = False) -> Image.Image:
    im = remove_white_bg(im)
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    tw, th = size
    scale = min((tw - pad * 2) / im.size[0], (th - pad * 2) / im.size[1])
    nw, nh = max(1, round(im.size[0] * scale)), max(1, round(im.size[1] * scale))
    im = im.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    y = th - nh - pad if anchor_bottom else (th - nh) // 2
    canvas.alpha_composite(im, ((tw - nw) // 2, y))
    return canvas


def save(im: Image.Image, path: str) -> None:
    im.save(path)
    print(path, im.size)


def remove_border_bg(im: Image.Image, tol: int = 42) -> Image.Image:
    """Flood-remove the flat background colour sampled at the corners."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    bg = px[2, 2][:3]
    seen = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if seen[y][x]:
            continue
        r, g, b, a = px[x, y]
        if a == 0 or (abs(r - bg[0]) < tol and abs(g - bg[1]) < tol
                      and abs(b - bg[2]) < tol):
            seen[y][x] = True
            px[x, y] = (r, g, b, 0)
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx]:
                    q.append((nx, ny))
    return im
