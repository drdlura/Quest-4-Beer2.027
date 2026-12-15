# Art status

**Painted** = generated art in the game. **Placeholder** = drawn in code (coloured boxes). **Needed** = nothing yet.
Sprite sheets (several objects on one flat grey background) go in `assets/art_src/sheets/` and are cut up by `tools/slice_sheets.py` (names and scale per sheet at the top; `--preview` writes a numbered contact sheet). `tools/screenshot.tscn` takes in-game screenshots.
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
| Farm objects (bales, sheaves, stooks, crates, sacks) | `sheets/farm.jpeg` | `farm/*.png` | homestead yards, fields, demon-pillaged bales, all crates (`overworld.gd`, `level.gd`) |
| Trees, bushes, grass, flowers | `sheets/plants.jpeg` | `plants/*.png` | `overworld.gd _forest` (kind and density follow altitude) |
| Tavern furniture, barrels | `sheets/interior.jpeg` | `interior/*.png` | `tavern.gd`, barrels everywhere |
| Barkeep wiping loop (Hilda, placeholder: wrong gender), Wendel's soup loop | `sheets/inn_people.jpeg` | `inn_people/*.png` | `tavern.gd` (5 frames each) |
| Homesteads | `porter_house.jpeg` (no fence) | `porter_house.png` | 4 farm homesteads at 110 units; abandoned farmhouse uses the cottage |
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
| 2 | Barleyford NPCs | 7 | Wendel, Hilda, Osric, Bram, Mara, Aldous, Ambrose. Hilda (behind the bar) and Wendel (at his table) have idle loops; a female barkeep is still needed, and they fall back to boxes when they leave their spot | partly painted |
| 3 | Lesser demons | 3 | Skulk, Grubb, Nettle (purple, grey, green skins) | placeholder |
| 4 | Major demons | 2 | Korrag (brute, cleaver), Hessa (reaver, glaive) | placeholder |
| 5 | Devils | 2 | Gorvax (lesser), Baron Malgrith (greater) | placeholder |
| 6 | Gallowport ground | 1 | Whole town "without buildings", like Barleyford | placeholder |
| 7 | Gallowport buildings | ~5 | Guard post, Drowned Rat inn, harbour warehouse, 2-3 house variants | placeholder |
| 8 | Gallowport NPCs | 3 | Tam, Widow Kettle, Sergeant Brask | placeholder |
| 9 | Portal and portal basin | 1-2 | Portal (open + closed), scorched stake | placeholder |
| 10 | Overworld ground | 8 tiles | Autotile terrain (see below). Needs upscaled tiles; rock and sand are recoloured dirt | tiled (rough) |
| 11 | Trees | 2-3 | Forest scatter. A leafy broadleaf tree or two for the shore would help (only conifers and one crooked pine so far) | painted |
| 12 | Hero's home interior | 1 | Bed, table, tool hooks | placeholder |
| 13 | Small props | ~8 | (crate, barrel, tavern tables done) Well, Osric's wrecked wagon (on its side, "ROACH" on the tailboard), shrine, farmhouse, stockpile, fire, moored ship | placeholder |
| 14 | Rats | 1 | Low-level mob | placeholder |
| 14a | Livestock | 3 | Mule (Bess), cow, sheep; side-on walk, plus a lying-dead pose each | placeholder |
| 14b | Hay bale | 1 | Round bale | painted |
| 14c | Homestead | 1-2 | Uses Osric's house for now; a second farmhouse design would add variety | painted (reused) |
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

## Prop scale (PR 19)

Every sliced prop has a drawn width in `Level.PROP_WIDTH` (world units, player = 16 units tall), so props keep a true size whatever size Gemini drew them. Painted interiors are drawn at twice the outdoor scale: they set `art_px = 8` and `zoom = 2` (the tavern room is 160x137 units), so the player, the furniture and the inn folk share one scale.
