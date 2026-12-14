# Art status

**Painted** = generated art in the game. **Placeholder** = drawn in code (coloured boxes). **Needed** = nothing yet.
Pipeline: Derek generates art from Claude's prompts (style guide artifact; `/qfb-art-prompts` skill), saves the source to `assets/art_src/`, and `tools/process_art.py` cuts it out into `assets/world/`. Add each new file to `CREDITS.md`.

## Done

| Object | Source (`assets/art_src/`) | In game (`assets/world/`) | Used in |
|---|---|---|---|
| Barleyford ground | `barleyford_ground.jpeg` | `barleyford_ground.png` | `village.gd` |
| Tavern exterior | `tavern.jpeg` | `tavern.png` | `village.gd` |
| Cottage (also hero's home, shed) | `cottage.jpeg` | `cottage.png` | `village.gd` |
| Smithy | `smithy.jpeg` | `smithy.png` | `village.gd` |
| Osric's house and yard | `porter_house.jpeg` | `porter_house.png` | `village.gd` |
| Tavern interior | `tavern_interior.jpeg` | `tavern_interior.png` | `tavern.gd` |
| Barleyford reference | `barleyford_reference.jpeg` | not shipped | reference only |

## Regenerate (asked already)

| Object | Why |
|---|---|
| Barleyford ground | Higher resolution (1344 px was too soft) |
| Building variants: chapel, bigger house, more cottages | Every cottage is the same image |

## Still needed, by priority

| # | Object | Count | Notes | Status |
|---|---|---|---|---|
| 1 | Player character | 1 | 4-direction walk, punch, sword | placeholder |
| 2 | Barleyford NPCs | 7 | Wendel, Hilda, Osric, Bram, Mara, Aldous, Ambrose | placeholder |
| 3 | Lesser demons | 3 | Skulk, Grubb, Nettle (purple, grey, green skins) | placeholder |
| 4 | Major demons | 2 | Korrag (brute, cleaver), Hessa (reaver, glaive) | placeholder |
| 5 | Devils | 2 | Gorvax (lesser), Baron Malgrith (greater) | placeholder |
| 6 | Gallowport ground | 1 | Whole town "without buildings", like Barleyford | placeholder |
| 7 | Gallowport buildings | ~5 | Guard post, Drowned Rat inn, harbour warehouse, 2-3 house variants | placeholder |
| 8 | Gallowport NPCs | 3 | Tam, Widow Kettle, Sergeant Brask | placeholder |
| 9 | Portal and portal basin | 1-2 | Portal (open + closed), scorched stake | placeholder |
| 10 | Overworld ground | 8 tiles | Autotile terrain (see below). Needs upscaled tiles; rock and sand are recoloured dirt | tiled (rough) |
| 11 | Trees | 2-3 | Forest scatter | placeholder |
| 12 | Hero's home interior | 1 | Bed, table, tool hooks | placeholder |
| 13 | Small props | ~12 | Crate, barrel, keg, tavern tables, well, Osric's wrecked wagon (on its side, "ROACH" on the tailboard), shrine, farmhouse, stockpile, fire, moored ship | placeholder |
| 14 | Rats | 1 | Low-level mob | placeholder |
| 14a | Livestock | 3 | Mule (Bess), cow, sheep; side-on walk, plus a lying-dead pose each | placeholder |
| 14b | Hay bale | 1 | Round bale, about 16x11 units; a scattered/pillaged version would be nice | placeholder |
| 14c | Homestead | 1-2 | Small farmhouse, about 48x40 units footprint, 4 in the farms (red blocks) | placeholder |
| 14d | Pasture fence | 1 | Wooden rail fence with a gate (Osric's pasture, F5) | placeholder |
| 14e | Bodies | per actor | Dead pose for every NPC, demon and animal (bodies now stay where they fall) | placeholder |
| 15 | Items and icons | 6 | My Master's Sword, cleaver, glaive, bread, water, stew | placeholder |
| 16 | UI frames | 2 | `assets/ui/panel.png`, `bar.png` (9-slice); see `assets/ui/README.md` | drawn in code |
| 17 | Portraits | optional | For dialogue box (`assets/portraits/`) | needed |
| 18 | Music and sound | — | `assets/audio/` is empty | needed |

## Overworld terrain (autotiles)

The overworld outside the towns is a `TileMapLayer` in `scenes/world/overworld_ground.tscn` (32-unit cells, 128 px tiles). Terrains: Grass (base), Dirt, Field, Cobble, Water, Forest, Sand, Rock. Each terrain has a 16-tile corner border set against grass, so borders and crossings draw themselves.

- **Layout:** the terrain comes from `assets/map/layout_terrain.png` (see `docs/map/README.md`). Re-bake with `godot --headless --path . res://tools/bake_ground.tscn`; this overwrites hand edits made in `overworld_ground.tscn`.
- **New textures:** drop seamless 128 px (or larger, square) tiles into `assets/art_src/tiles/` (`grass`, `dirt`, `field`, `cobble`, `water`, `grass_dark`, `sand`, `rock`), then `cd tools && python3 build_terrain_set.py`.
- Known gaps: visible repetition, hard edges where two non-grass terrains meet (cobble against dirt), placeholder rock and sand.
