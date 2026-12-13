# Map layout

The overworld (4800 x 2400 game units) is laid out in two images. Edit them in any paint
program with the pencil tool and anti-aliasing off, using exact legend colours (close
colours snap to the nearest one).

| File | What it holds |
|---|---|
| `assets/map/layout_terrain.png` | 600 x 300 px, 1 px = 8 game units. One colour per terrain. |
| `assets/map/layout_objects.png` | Same size, transparent. Coloured blocks for objects. |
| `docs/map/layout_legend.png` | The colours. |
| `docs/map/layout_preview.png` | Both images with the area grid, for talking about places. |

**Grid:** columns A-J and rows 1-5. Each cell is 60 x 60 layout px = 480 x 480 game units
(one screen wide). "C3" is column C, row 3.

**Terrain:** grass, tall grass/forest (dense trees), dirt, farm field, cobble, mountain pass
(walkable track), water (solid), sand, mountain (solid), painted town (ground comes from a
painted picture, as in Barleyford). Roads should be at least 4 px (32 units) wide.

**Objects:** red = building footprint (one block per building, solid, door at the bottom
middle); white = fence or wall (solid); black = block filled with trees; yellow = no random
trees; magenta = note marker. Name anything special in the notes list below.

## Notes list

| Marker | Area | What |
|---|---|---|
| magenta | D3 | Wrecked beer wagon on the East Road |
| magenta | E3 | Wayside shrine where the hunters' trail leaves the road |
| magenta | H4 | Moored ship at the Gallowport quay |
| magenta | I1 | The portal |
| red | C3 | Abandoned farmhouse |
| red, first row | G3-H3 | Gallowport: guard post (2nd) and the Drowned Rat inn (4th) |

## Rebuilding

1. `godot --headless --path . res://tools/bake_ground.tscn` re-bakes the ground tiles.
2. `python3 tools/layout_preview.py` redraws the preview and legend.

Walls, buildings, fences and trees are read from the images when the game loads.
Signs and NPCs are still placed in `scripts/levels/overworld.gd`, so tell Claude when a
named building moves.
