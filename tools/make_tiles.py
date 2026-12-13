"""Cuts seamless tiles out of a painted ground image (default: Barleyford's).

Each tile is a crop made seamless with the half-offset cross-fade trick: the crop
blended with a copy of itself rolled by half its size, weighted so the edges come
from the rolled copy (which wraps cleanly) and the middle from the original.
Strips (roads, the stream) are made seamless along one axis only.

Run: python3 tools/make_tiles.py [out_dir]
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/art_src/barleyford_ground.jpeg"

# name: (left, top, right, bottom in source pixels, axes to make seamless)
TILES = {
    "grass": ((556, 302, 788, 470), "xy"),
    "grass_dark": ((0, 0, 110, 110), "xy"),
    "dirt": ((596, 124, 696, 192), "xy"),
    "road_h": ((520, 238, 790, 302), "x"),
    "road_v": ((458, 296, 526, 424), "y"),
    "stream_v": ((1050, 300, 1106, 462), "y"),
    "field": ((912, 566, 1018, 600), "x"),
    "cobble": ((424, 532, 566, 568), "x"),
}


def weight(n: int) -> np.ndarray:
    # 0 at the edges, 1 in the middle.
    t = np.linspace(0, 1, n)
    return np.clip(np.minimum(t, 1 - t) * 4.0, 0, 1)


def seamless(a: np.ndarray, axes: str) -> np.ndarray:
    h, w = a.shape[:2]
    out = a.astype(float)
    if "x" in axes:
        rolled = np.roll(out, w // 2, axis=1)
        wx = weight(w)[None, :, None]
        out = out * wx + rolled * (1 - wx)
    if "y" in axes:
        rolled = np.roll(out, h // 2, axis=0)
        wy = weight(h)[:, None, None]
        out = out * wy + rolled * (1 - wy)
    return out.clip(0, 255).astype(np.uint8)


if __name__ == "__main__":
    out_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets/art_src/tiles"
    out_dir.mkdir(parents=True, exist_ok=True)
    src = np.asarray(Image.open(SRC).convert("RGB"))
    for name, ((l, t, r, b), axes) in TILES.items():
        tile = Image.fromarray(seamless(src[t:b, l:r], axes))
        tile.save(out_dir / f"{name}.png")
        print(name, tile.size)
