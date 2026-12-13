"""Builds the ground terrain atlas (assets/world/terrain.png) and its Godot TileSet
(assets/world/terrain_tileset.tres) from the seamless tiles in assets/art_src/tiles/.

Grass is the base. Every other terrain gets a 16-tile corner set over grass
(see make_terrain.py), laid out in its own 4x4 block, left to right in TERRAINS
order. Terrain ids in the TileSet: 0 = grass, then 1.. in TERRAINS order.

Run: python3 tools/build_terrain_set.py
"""
from pathlib import Path
from PIL import Image
from make_terrain import build

ROOT = Path(__file__).resolve().parent.parent
TILES = ROOT / "assets/art_src/tiles"
N = 128  # tile size in pixels = 32 world units
TERRAINS = [  # name, source tile, editor colour
    ("Dirt", "dirt", "8a6a40"), ("Field", "field", "4a3424"), ("Cobble", "cobble", "8a8a80"),
    ("Water", "water", "2a4a7a"), ("Forest", "grass_dark", "2a4a2a"), ("Sand", "sand", "c8b080"),
    ("Rock", "rock", "5a5a60"),
]
CORNERS = ("top_left_corner", "top_right_corner", "bottom_left_corner", "bottom_right_corner")


def main() -> None:
    atlas = Image.new("RGB", (N * 4 * len(TERRAINS), N * 4))
    for b, (_, tile, _) in enumerate(TERRAINS):
        atlas.paste(build(str(TILES / "grass.png"), str(TILES / f"{tile}.png"), N), (b * 4 * N, 0))
    out = ROOT / "assets/world"
    atlas.save(out / "terrain.png")

    lines = []
    for b in range(len(TERRAINS)):
        for i in range(16):
            bits = [(i >> k) & 1 for k in range(4)]  # tl, tr, bl, br
            t = b + 1
            key = f"{b * 4 + i % 4}:{i // 4}/0"
            lines.append(f"{key} = 0")
            lines.append(f"{key}/terrain_set = 0")
            lines.append(f"{key}/terrain = {t if sum(bits) >= 2 else 0}")
            for name, bit in zip(CORNERS, bits):
                lines.append(f"{key}/terrains_peering_bit/{name} = {t if bit else 0}")
    terrains = [("Grass", "6a7a3a")] + [(n, c) for n, _, c in TERRAINS]
    tdefs = []
    for i, (name, col) in enumerate(terrains):
        r, g, bl = (int(col[k:k + 2], 16) / 255 for k in (0, 2, 4))
        tdefs.append(f'terrain_set_0/terrain_{i}/name = "{name}"')
        tdefs.append(f"terrain_set_0/terrain_{i}/color = Color({r:.3f}, {g:.3f}, {bl:.3f}, 1)")
    (out / "terrain_tileset.tres").write_text(
        '[gd_resource type="TileSet" load_steps=3 format=3]\n\n'
        '[ext_resource type="Texture2D" path="res://assets/world/terrain.png" id="1_terrain"]\n\n'
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_terrain"]\n'
        'texture = ExtResource("1_terrain")\n'
        f"texture_region_size = Vector2i({N}, {N})\n" + "\n".join(lines) + "\n\n"
        "[resource]\n"
        f"tile_size = Vector2i({N}, {N})\n"
        "terrain_set_0/mode = 1\n" + "\n".join(tdefs) + "\n"
        'sources/0 = SubResource("TileSetAtlasSource_terrain")\n')
    print("terrain atlas", atlas.size)


if __name__ == "__main__":
    main()
