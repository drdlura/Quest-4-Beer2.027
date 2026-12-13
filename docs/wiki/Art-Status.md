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
| 10 | Overworld ground | several | Farms, forest, East Road, North Road and pass, mountains edge, sea/coast | placeholder |
| 11 | Trees | 2-3 | Forest scatter | placeholder |
| 12 | Hero's home interior | 1 | Bed, table, tool hooks | placeholder |
| 13 | Small props | ~12 | Crate, barrel, keg, tavern tables, well, Osric's wagon, wrecked wagon, shrine, farmhouse, stockpile, fire, moored ship | placeholder |
| 14 | Rats | 1 | Low-level mob | placeholder |
| 15 | Items and icons | 6 | My Master's Sword, cleaver, glaive, bread, water, stew | placeholder |
| 16 | UI frames | 2 | `assets/ui/panel.png`, `bar.png` (9-slice); see `assets/ui/README.md` | drawn in code |
| 17 | Portraits | optional | For dialogue box (`assets/portraits/`) | needed |
| 18 | Music and sound | — | `assets/audio/` is empty | needed |
