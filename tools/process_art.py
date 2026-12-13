"""Turns generated source art (assets/art_src/) into game-ready textures (assets/world/).

Objects: the flat light background is flood-filled away from the edges, the image is
cropped to the object, and it is resized so it is exactly `width_units * PX` pixels wide
(the game draws art at 4 px per world unit, Sprite scale 0.25).
Ground: resized to `width_units * PX` pixels wide.

Run: python3 tools/process_art.py
"""
from collections import deque
from pathlib import Path
from PIL import Image, ImageFilter

PX = 4
ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "assets/art_src", ROOT / "assets/world"

# name: (source file, width in world units)
OBJECTS = {"tavern": ("tavern.jpeg", 150), "cottage": ("cottage.jpeg", 112),
           "porter_house": ("porter_house.jpeg", 170), "smithy": ("smithy.jpeg", 140),
           "tavern_interior": ("tavern_interior.jpeg", 320)}
GROUND = {"barleyford_ground": ("barleyford_ground.jpeg", 1008)}


def cut_out(im: Image.Image, tol: int = 34) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    bg = px[2, 2][:3]
    seen = bytearray(w * h)
    q = deque((x, y) for x in range(w) for y in (0, h - 1))
    q.extend((x, y) for y in range(h) for x in (0, w - 1))
    while q:
        x, y = q.popleft()
        i = y * w + x
        if seen[i]:
            continue
        seen[i] = 1
        r, g, b, _ = px[x, y]
        if max(abs(r - bg[0]), abs(g - bg[1]), abs(b - bg[2])) > tol:
            continue
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx]:
                q.append((nx, ny))
    # Soften the cut edge by one pixel so it doesn't fringe.
    a = im.getchannel("A").filter(ImageFilter.MinFilter(3))
    im.putalpha(a)
    return im.crop(im.getbbox())


def fit(im: Image.Image, width_units: float) -> Image.Image:
    w = round(width_units * PX)
    return im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for name, (src, wu) in OBJECTS.items():
        im = fit(cut_out(Image.open(SRC / src)), wu)
        im.save(OUT / f"{name}.png")
        print(name, im.size)
    for name, (src, wu) in GROUND.items():
        im = fit(Image.open(SRC / src).convert("RGB"), wu)
        im.save(OUT / f"{name}.png")
        print(name, im.size)
