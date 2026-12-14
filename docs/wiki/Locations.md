# Locations

One continuous overworld (`scripts/levels/overworld.gd`, 4800x2400 units). Only buildings are separate scenes.

## Map sections

| Section | Area (world units) | Code | Contents |
|---|---|---|---|
| Barleyford | origin (152, 849), 1008x567 | `village.gd` | Home village: tavern, hero's cottage, smithy, Osric's yard, stockpile, stream with 2 bridges, well, notice board |
| Farms | ring both towns | `overworld.gd` `_field()` | Fields; boarded farmhouse at (1220, 1060) |
| East Road + forest | y 1200, x 1160-2800 | `overworld.gd` | Dense forest both sides |
| Wayside shrine and crossroads | G4, around (2924, 1668) | `overworld.gd` | Where the hunters' trail leaves the road. Osric's wrecked wagon lies here |
| Osric's pasture | F5, (2208-2472, 2368-2528) | layout images, `overworld.gd` `_build_farms()` | Fenced pasture (gate on the east side) with his mules, cows and sheep |
| Homesteads | F3, H5, F6, I6 | red blocks in `layout_objects.png` | Four farmhouses in the farms between the towns (not enterable) |
| Hay bales | farms F4-I7 | `horde.gd` `PARTIES` spots | Pillaged by war parties; back each morning |
| Hunters' trail | x 2296-3346, y 700 | `overworld.gd` `TRAIL` | Faint speedrun route skipping Gallowport |
| Gallowport | x 2800-4000, y 1040-1760 | `_build_gallowport()` | High street, quay, piers, moored ship, stockpile, Gorvax at the docks |
| North Road + pass | x 3600-3966, y 760-1200 | `overworld.gd` `ROADS` | From Gallowport's north gate to the pass at x 3934-3966 |
| Portal basin | x 3800-4150, y 260-560 | `_build_portal()` | Portal (3975, 400), Baron Malgrith, scorched stake |
| Northern mountains | y 0-260 plus both ends | `MOUNTAINS` | Impassable |
| Southern sea | y 2050+ | `SEAS` | Impassable |

## Buildings

| Building | Town | Enterable | Code | Art |
|---|---|---|---|---|
| The Empty Tankard (tavern) | Barleyford | yes, `tavern.gd` | `village.gd` | painted |
| Hero's cottage | Barleyford | yes, `home.gd` (bed = sleep 8h and save) | `village.gd` | painted (exterior) |
| Cottages (x6, one used as a shed) | Barleyford | no ("NOT REAL" door at (488,165)) | `village.gd` | painted (reuses cottage) |
| Bram's smithy | Barleyford | no | `village.gd` | painted |
| Osric's house, stables and yard | Barleyford | no | `village.gd` | painted |
| Chapel | Barleyford | no (locked) | in design only | needed |
| Farmhouse | farms | no (boarded) | `overworld.gd` | placeholder |
| Guard post | Gallowport | no (closed) | `overworld.gd` | placeholder |
| The Drowned Rat inn | Gallowport | no (bolted) | `overworld.gd` | placeholder |
| Harbour stores (warehouse) | Gallowport | no | `overworld.gd` | placeholder |
| Houses (x12) | Gallowport | no | `overworld.gd` | placeholder |

## Interiors

| Scene | Code | Size | Art |
|---|---|---|---|
| Empty Tankard | `tavern.gd` | 320x274 | painted (tables still placeholders) |
| Hero's home | `home.gd` | 192x144 | placeholder |

## Readable signs and triggers

| Text starts | Where |
|---|---|
| "Nobody answers... 'NOT REAL'" | Barleyford cottage door |
| "EAST ROAD - Gallowport, a day's walk." | Barleyford east signpost |
| "NOTICE: The beer delivery is LATE." | Barleyford notice board |
| Tool hooks ("Three hooks, all empty") | Hero's home |
| "Boarded up from the inside." | Farmhouse |
| "A beer wagon on its side." | Wrecked wagon, East Road |
| "WEST: Barleyford. EAST: Gallowport." | Wayside shrine |
| "Guard post's closed." | Gallowport guard post |
| "The Drowned Rat. Bolted shut." | Gallowport inn |
| "HARBOUR STORES." | Gallowport warehouse |
| "NORTH ROAD - to the high pastures" | Gallowport north gate |
| "INFERNAL REQUISITIONS, FORWARD DEPOT 7." | Portal stake |
