# Map layout

The overworld is laid out in two images; the world is as big as the image (1 px = 8 units). Edit them in any paint
program with the pencil tool and anti-aliasing off, using exact legend colours (close
colours snap to the nearest one).

| File | What it holds |
|---|---|
| `assets/map/layout_terrain.png` | 1 px = 8 game units (1135 x 586 px = 9080 x 4688 units). One colour per terrain. |
| `assets/map/layout_objects.png` | Same size, transparent. Coloured blocks for objects. |
| `docs/map/layout_legend.png` | The colours. |
| `docs/map/layout_preview.png` | Both images with the area grid, for talking about places. |

**Grid:** lettered columns and numbered rows. Each cell is 60 x 60 layout px = 480 x 480
game units (one screen wide; a screen is 60 x 34 px). "C3" is column C, row 3. Grow the
map with Canvas Size (never Resize) on both images.

**Terrain:** grass, tall grass/forest (dense trees), dirt, farm field, cobble, mountain pass
(walkable track), water (solid), sand, mountain (solid), painted town (ground comes from a
painted picture, as in Barleyford). Roads should be at least 4 px (32 units) wide.

**Objects:** red = building footprint (one block per building, solid, door at the bottom
middle); white = fence or wall (solid); black = block filled with trees; yellow = no random
trees; magenta = note marker. Name anything special in the notes list below.

## Notes list

| Marker | Area | What |
|---|---|---|
| magenta | G4 | Wayside shrine where the hunters' trail leaves the road, and Osric's wrecked wagon by the crossroads |
| white + yellow | F5 | Osric's pasture (fence with a gate on the east side, no trees inside) |
| red | F3, H5, F6, I6 | Homesteads in the farms (not enterable) |
| magenta | M9 | Moored ship at the Gallowport quay |
| magenta | Q1 | The portal |
| red | F4 | Abandoned farmhouse |
| red, north of the high street | L8-M8 | Gallowport: guard post (2nd from left) and the Drowned Rat inn (4th) |
| red, above the quay | M9 | Harbour warehouse |

## Rebuilding

1. `godot --headless --path . res://tools/bake_ground.tscn` re-bakes the ground tiles.
2. `python3 tools/layout_preview.py` redraws the preview and legend.

Walls, buildings, fences and trees are read from the images when the game loads.
Signs and NPCs are still placed in `scripts/levels/overworld.gd`, so tell Claude when a
named building moves.
