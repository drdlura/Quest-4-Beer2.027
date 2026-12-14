"""Draws docs/map/layout_preview.png (terrain + objects + lettered grid) and
docs/map/layout_legend.png from the layout images in assets/map/.
Run from the repo root: python3 tools/layout_preview.py"""
from PIL import Image, ImageDraw, ImageFont

TERRAIN = [  # keep in sync with scripts/world/map_layout.gd
    ("Grass (light green)", (124, 179, 66)), ("Tall grass / forest (dark green)", (46, 125, 50)),
    ("Dirt road / ground (light brown)", (200, 162, 106)), ("Farm field (dark brown)", (109, 76, 47)),
    ("Cobblestone (grey)", (158, 158, 158)), ("Mountain pass (orange)", (240, 140, 40)),
    ("Water, solid (blue)", (42, 111, 219)), ("Sand / beach", (240, 220, 150)),
    ("Mountain / cliff, solid (dark grey)", (74, 74, 74)), ("Painted town ground (purple)", (156, 90, 200))]
OBJECTS = [
    ("Building footprint, solid (red)", (224, 32, 32)), ("Fence / wall, solid (white)", (255, 255, 255)),
    ("Tree block, filled with trees (black)", (0, 0, 0)), ("No random trees here (yellow)", (255, 225, 0)),
    ("Note marker, see notes list (magenta)", (255, 0, 255))]
Z = 2          # preview zoom: 1 layout px = 8 game units -> 2 preview px
CELL = 60      # layout px per grid cell (480 game units)


def font(size):
    for f in ("DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    ter = Image.open("assets/map/layout_terrain.png").convert("RGBA")
    obj = Image.open("assets/map/layout_objects.png").convert("RGBA")
    # Show no-tree zones see-through, so the ground under them stays readable.
    op = obj.load()
    for y in range(obj.height):
        for x in range(obj.width):
            if op[x, y][3] and op[x, y][:3] == (255, 225, 0):
                op[x, y] = (255, 225, 0, 90)
    img = Image.alpha_composite(ter, obj).resize((ter.width * Z, ter.height * Z), Image.NEAREST)
    d = ImageDraw.Draw(img, "RGBA")
    f = font(22)
    for i in range(ter.width // CELL + 1):
        d.line([(i * CELL * Z, 0), (i * CELL * Z, img.height)], (255, 255, 255, 150), 2)
    for j in range(ter.height // CELL + 1):
        d.line([(0, j * CELL * Z), (img.width, j * CELL * Z)], (255, 255, 255, 150), 2)
    for i in range(-(-ter.width // CELL)):
        for j in range(-(-ter.height // CELL)):
            label = "%s%d" % ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i], j + 1)
            d.text((i * CELL * Z + 8, j * CELL * Z + 6), label, (255, 255, 255), f, stroke_width=3, stroke_fill=(0, 0, 0))
    img.convert("RGB").save("docs/map/layout_preview.png")

    rows = [("TERRAIN  (layout_terrain.png)", None)] + TERRAIN + [("", None), ("OBJECTS  (layout_objects.png, transparent)", None)] + OBJECTS
    leg = Image.new("RGB", (620, 34 * len(rows) + 20), (40, 40, 40))
    d = ImageDraw.Draw(leg)
    f = font(18)
    for k, (name, col) in enumerate(rows):
        y = 10 + k * 34
        if col:
            d.rectangle([12, y, 52, y + 26], col, (0, 0, 0))
            d.text((64, y + 2), "%s   #%02x%02x%02x" % (name, *col), (235, 235, 235), f)
        else:
            d.text((12, y + 2), name, (255, 220, 120), f)
    leg.save("docs/map/layout_legend.png")


if __name__ == "__main__":
    main()
