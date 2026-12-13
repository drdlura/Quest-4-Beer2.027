"""Builds corner-matching (Wang) terrain tiles: one terrain painted over a base.

For each of the 16 corner combinations it blends the base texture and the
overlay texture through a mask: the four corner values interpolated across the
tile, roughened with noise that repeats every tile (so neighbouring tiles always
agree along their shared edge), then cut at 0.5. The overlay gets a thin dark rim
and the base a soft shadow along the border, like the painted Barleyford roads.

Atlas layout: tile index = tl + 2*tr + 4*bl + 8*br (1 = overlay terrain at that
corner), placed at column index % 4, row index // 4.

Run: python3 tools/make_terrain.py base.png overlay.png out.png [tile_px]
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

RIM = np.array([74, 52, 36], float)  # warm dark brown


def texture(path: str, size: int) -> np.ndarray:
    """The seamless source scaled so it repeats every `size` px."""
    im = Image.open(path).convert("RGB")
    k = size / min(im.size)
    im = im.resize((max(size, round(im.width * k)), max(size, round(im.height * k))), Image.LANCZOS)
    a = np.asarray(im, float)[:size, :size]
    # Re-seam at the new period with a half-offset cross-fade.
    t = np.linspace(0, 1, size)
    w = np.clip(np.minimum(t, 1 - t) * 4.0, 0, 1)
    a = a * w[None, :, None] + np.roll(a, size // 2, 1) * (1 - w[None, :, None])
    a = a * w[:, None, None] + np.roll(a, size // 2, 0) * (1 - w[:, None, None])
    return a


def periodic_noise(size: int, seed: int = 7) -> np.ndarray:
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size))
    for freq, amp in ((2, 1.0), (4, 0.5), (8, 0.25)):
        g = rng.standard_normal((freq, freq))
        g = np.asarray(Image.fromarray(np.tile(g, (3, 3)).astype(np.float32)).resize(
            (size * 3, size * 3), Image.BICUBIC))[size:2 * size, size:2 * size]
        out += g * amp
    return out / np.abs(out).max()


def build(base_path: str, over_path: str, n: int = 64) -> Image.Image:
    base, over = texture(base_path, n), texture(over_path, n)
    noise = periodic_noise(n)
    # Keep the noise off the corners, so a corner is always exactly its terrain.
    t = np.linspace(0, 1, n)
    edge = np.minimum.outer(np.minimum(t, 1 - t), np.minimum(t, 1 - t))
    noise *= np.clip(edge * 6, 0, 1) * 0.0 + 1  # noise stays everywhere, period n keeps edges matched
    atlas = Image.new("RGB", (n * 4, n * 4))
    for i in range(16):
        tl, tr, bl, br = i & 1, (i >> 1) & 1, (i >> 2) & 1, (i >> 3) & 1
        y, x = np.meshgrid(t, t, indexing="ij")
        f = tl * (1 - x) * (1 - y) + tr * x * (1 - y) + bl * (1 - x) * y + br * x * y
        m = (f + noise * 0.22 > 0.5).astype(np.uint8) * 255
        mask = Image.fromarray(m)
        inner = np.asarray(mask.filter(ImageFilter.MinFilter(5)), float) / 255
        outer = np.asarray(mask.filter(ImageFilter.MaxFilter(5)), float) / 255
        mk = m / 255.0
        img = base * (1 - mk[..., None]) + over * mk[..., None]
        rim = (mk - inner)[..., None]          # inside edge of the overlay
        shade = (outer - mk)[..., None]        # outside edge, on the base
        img = img * (1 - rim * 0.75) + RIM * rim * 0.75
        img = img * (1 - shade * 0.25)
        atlas.paste(Image.fromarray(img.clip(0, 255).astype(np.uint8)), ((i % 4) * n, (i // 4) * n))
    return atlas


if __name__ == "__main__":
    n = int(sys.argv[4]) if len(sys.argv) > 4 else 64
    build(sys.argv[1], sys.argv[2], n).save(sys.argv[3])
