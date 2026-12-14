"""Cuts Derek's generated sprite sheets (assets/art_src/sheets/*.jpeg, objects on a flat
light-grey background) into single sprites in assets/world/<sheet>/<name>.png.

Each sheet is cleared of its background (process_art.cut_out), split into separate
objects (connected blobs, read in rows left to right) and named from NAMES below.
Every sprite of a sheet is scaled by the same factor, UNITS_PER_PX (world units per
sheet pixel; the game draws 4 px per unit), so sizes stay true to each other.
Set a name to "" to skip an object. Run with --preview to write a numbered contact
sheet per sheet into /tmp, which is how the names were matched.

Run: python3 tools/slice_sheets.py
"""
import sys
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from process_art import cut_out, PX  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "assets/art_src/sheets", ROOT / "assets/world"

UNITS_PER_PX = {"farm": 0.17, "plants": 0.27, "interior": 0.2, "inn_people": 0.14}
# Plants below this row of the sheet (bushes, grass, flowers) are drawn smaller.
SMALL_PLANTS = 0.17

NAMES = {
    "farm": [
        "bale_block", "bale_block_long", "bale_round", "bale_round_up", "bale_stack2", "bale_stack3", "straw_pile",
        "sheaf", "sheaf_pair", "sheaf_lying", "sheaf_lying2", "stook", "woodpile_tarp", "sheaf_lying3",
        "wheat_sprout", "wheat_young", "wheat_stalk", "wheat_patch", "wheat_patch_full", "wheat_flattened", "wheat_stubble",
        "sheaf_loose", "sheaf_loose2", "sheaf_pitchfork", "sheaf_bench", "grain_pile", "grain_sack", "grain_basket",
        "crate_small", "crate_big", "crate_stack2", "crate_straw", "crate_wheat", "crate_broken", "crate_stack3", "crate_pallet",
    ],
    "plants": [
        "fir_sapling", "fir_mid", "fir_tall", "pine_crooked", "tree_dead",
        "fir_small", "fir_full", "fir_full2", "fir_snow", "fir_fallen",
        "fir_small2", "fir_tall2", "fir_wide", "fir_group", "fir_dark",
        "bush_round", "bush_leafy", "bush_dense", "bush_flower", "bush_thorn", "bush_moss",
        "grass_tuft", "grass_reeds", "grass_tall", "grass_dry", "grass_lush", "fern",
        "flowers_white", "flowers_yellow", "flowers_blue", "dandelions", "mushrooms", "flowers_clover",
    ],
    "interior": [
        "table_long", "table_long2", "table_small", "bench", "bench2", "stool_low", "stool_tall", "stool_small",
        "chair", "settle_corner",
        "barrel_big", "barrel", "barrel_small", "keg_tap", "keg_tap2", "barrel_stack", "tub", "bucket", "keg_iron",
        "counter", "counter_corner", "counter_end", "mug_rack", "shelf_bottles", "shelf_small", "crate", "bread_basket",
        "bowls_plates",
        "logs", "kindling", "log", "firewood", "andiron", "spit", "cauldron", "fire_tools", "utensil_rack", "embers",
        "tankard", "tankard_pewter", "jug", "pitcher", "bottle", "candle", "candlestick", "lantern", "candelabra",
        "bread_plate", "rug", "cloth",
    ],
    "inn_people": [
        "barkeep_0", "barkeep_1", "barkeep_2", "barkeep_3", "barkeep_4",
        "wendel_0", "wendel_1", "wendel_2", "wendel_3", "wendel_4",
    ],
}


def soft_shadow(sp: Image.Image) -> Image.Image:
    """The sheets paint ground shadows as flat light grey-lilac. Over grass that reads
    as a grey blob, so turn those pixels (lower part of the sprite only) into a
    see-through dark shadow."""
    px = sp.load()
    w, h = sp.size
    for y in range(int(h * 0.65), h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lo, hi = min(r, g, b), max(r, g, b)
            if hi - lo < 14 and 130 < (r + g + b) / 3 < 215 and b >= g - 3:
                px[x, y] = (24, 18, 32, 95)
    return sp


def clear_holes(im: Image.Image, tol: int = 22, min_size: int = 6) -> Image.Image:
    """Clears enclosed patches of background (between wheat stalks) that the edge
    flood fill in cut_out can't reach. Small patches are kept (snow, highlights)."""
    px = im.load()
    w, h = im.size
    bg = BG
    seen = bytearray(w * h)
    def is_bg(c):
        return c[3] > 0 and max(abs(c[0] - bg[0]), abs(c[1] - bg[1]), abs(c[2] - bg[2])) <= tol
    for y in range(h):
        for x in range(w):
            if seen[y * w + x] or not is_bg(px[x, y]):
                continue
            region, q = [], deque([(x, y)])
            seen[y * w + x] = 1
            while q:
                cx, cy = q.popleft()
                region.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and is_bg(px[nx, ny]):
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if len(region) >= min_size:
                for cx, cy in region:
                    px[cx, cy] = (0, 0, 0, 0)
    return im


BG = (0, 0, 0)


def blobs(im: Image.Image, merge: int) -> list:
    """Bounding boxes of the separate objects, merging parts closer than `merge` px."""
    step = 4
    a = im.getchannel("A").point(lambda v: 255 if v > 40 else 0)
    a = a.filter(ImageFilter.MaxFilter(merge | 1))
    small = a.resize((a.width // step, a.height // step), Image.BOX)
    w, h = small.size
    px = small.load()
    seen = bytearray(w * h)
    boxes = []
    for sy in range(h):
        for sx in range(w):
            if seen[sy * w + sx] or px[sx, sy] < 60:
                continue
            q = deque([(sx, sy)])
            seen[sy * w + sx] = 1
            x0 = x1 = sx
            y0 = y1 = sy
            n = 0
            while q:
                x, y = q.popleft()
                n += 1
                x0, x1, y0, y1 = min(x0, x), max(x1, x), min(y0, y), max(y1, y)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not seen[ny * w + nx] and px[nx, ny] >= 60:
                        seen[ny * w + nx] = 1
                        q.append((nx, ny))
            if n > 12:
                boxes.append((x0 * step, y0 * step, (x1 + 1) * step, (y1 + 1) * step))
    # Rows: sort by vertical centre, start a new row when the gap is large.
    boxes.sort(key=lambda b: (b[1] + b[3]) / 2)
    rows, cur, last = [], [], None
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        if last is not None and cy - last > 70:
            rows.append(cur)
            cur = []
        cur.append(b)
        last = cy
    rows.append(cur)
    return [b for r in rows for b in sorted(r, key=lambda b: b[0])]


def frame_cells(boxes: list) -> list:
    """Animation frames sit in evenly spaced columns, five to a row. Give every frame
    of a row the same cell (evenly spaced centres, shared size) so the loop doesn't
    jitter when the cloth or the spoon sticks out further in one frame."""
    out = []
    for r in range(0, len(boxes), 5):
        row = boxes[r:r + 5]
        cs = [(b[0] + b[2]) / 2 for b in row]
        step = (cs[-1] - cs[0]) / (len(row) - 1)
        c0 = sum(c - i * step for i, c in enumerate(cs)) / len(row)
        half = max(b[2] - b[0] for b in row) / 2 + 6
        top, bot = min(b[1] for b in row), max(b[3] for b in row)
        out += [(int(c0 + i * step - half), top, int(c0 + i * step + half), bot) for i in range(len(row))]
    return out


def main(preview: bool) -> None:
    for sheet, names in NAMES.items():
        global BG
        src = Image.open(SRC / f"{sheet}.jpeg").convert("RGB")
        BG = src.getpixel((2, 2))
        im = clear_holes(cut_out(src, tol=26))
        # cut_out crops to the content: keep coordinates of the cropped image.
        boxes = blobs(im, 3)
        print(sheet, len(boxes), "objects,", len(names), "names")
        if preview:
            pv = im.copy()
            d = ImageDraw.Draw(pv)
            for i, b in enumerate(boxes):
                d.rectangle(b, outline=(255, 0, 0, 255))
                d.text((b[0] + 2, b[1] + 2), names[i] if i < len(names) else str(i), fill=(255, 255, 0, 255))
            bg = Image.new("RGBA", pv.size, (40, 90, 40, 255))
            Image.alpha_composite(bg, pv).save(f"/tmp/preview_{sheet}.png")
            continue
        if sheet == "inn_people":
            boxes = frame_cells(boxes)
        out = OUT / sheet
        out.mkdir(parents=True, exist_ok=True)
        for i, b in enumerate(boxes):
            name = names[i] if i < len(names) else f"{sheet}_{i}"
            if not name:
                continue
            sp = im.crop(b)
            if sheet != "inn_people":  # animation frames keep their shared cell
                sp = sp.crop(sp.getbbox())
            sp = soft_shadow(sp)
            k = UNITS_PER_PX[sheet]
            if sheet == "plants" and i >= 15:
                k = SMALL_PLANTS
            w = max(4, round(sp.width * k * PX))
            sp = sp.resize((w, max(4, round(sp.height * w / sp.width))), Image.LANCZOS)
            sp.save(out / f"{name}.png")


if __name__ == "__main__":
    main("--preview" in sys.argv)
