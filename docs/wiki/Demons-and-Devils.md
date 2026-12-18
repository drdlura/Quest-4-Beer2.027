# Demons and devils

Code: `scripts/actors/demon.gd`, `scripts/actors/devil.gd`, raids in `scripts/autoload/horde.gd`. Soul points (hidden, raise max HP and stamina) are in `GameState.SOULS`.

| Name | Kind | Dialogue | HP | Damage | Speed (walk / chase) | Soul points | Drops | Art |
|---|---|---|---|---|---|---|---|---|
| Skulk | Lesser demon (raider) | `demon_lesser_1.json` | 30 | 6 | 34 / 56 | 1 | stolen supplies | placeholder |
| Grubb | Lesser demon (raider) | `demon_lesser_2.json` | 30 | 6 | 34 / 56 | 1 | stolen supplies | placeholder |
| Nettle | Lesser demon (raider) | `demon_lesser_3.json` | 30 | 6 | 34 / 56 | 1 | stolen supplies | placeholder |
| Korrag | Major demon (brute) | `demon_major_1.json` | 90 | 18 | 24 / 46 | 4 | cleaver (trophy) | placeholder |
| Hessa | Major demon (reaver) | `demon_major_2.json` | 90 | 18 | 24 / 46 | 4 | glaive (trophy) | placeholder |
| Gorvax | Lesser devil, Gallowport docks | `devil_gorvax.json` | 220 | hazards 12-22 | 42 | 12 | sets `lesser_devil_defeated` | placeholder |
| Baron Malgrith | Greater devil, at the portal | `devil_baron.json` | 360 | hazards 12-22 | 36 | 25 | sets `devil_defeated`, closes portal | placeholder |

Lesser demons flee at 25% HP; majors yield at 35%. Killed demons stay dead (`GameState.killed_demons`).

## Raids (`horde.gd`)

| Setting | Value |
|---|---|
| Portal | (3975, 400) in the mountain basin |
| Raider spawn interval by day | 240 / 90 / 45 / 30 real seconds |
| Max raiders | 12 |
| Plunder per load | 2 (100 plunder = "sealed" ending, about day 4) |

## War parties (`horde.gd` `PARTIES`)

Each morning on days 1-3 a party comes down the hunters' trail and reaches the farms between the towns around midday, if the last one of that name is gone. Parties walk slowly (20), in formation, then prowl a loop of spots and pillage hay bales (each bale takes 1 from the town's supplies; hit the carrier to get it back). Hit one member and the whole party attacks; the major attacks on sight and brings the rest. On the way east the player meets them in this order:

| Party | Members | Arrives | Where |
|---|---|---|---|
| `harvest` | 20 lesser (`HARVEST_WAVE`), every day | 11:00 (first Barleyford pair) | The first wave. Leaves the portal in pairs, 10 real seconds apart, alternating Barleyford's farms and Gallowport's (10 each; Gallowport's arrive from about 08:00). Each demon gets its own farm plot, the nearest free one of its town's by road (`Horde.plot_order`), walks the roads to the point nearest it (`RoadPaths`, weighted A* on the layout), reaps every clump in the plot (4 s each) and carries it all back to the portal (1 plunder). |
| `pasture` | 3 lesser | 11:30 | Osric's fenced pasture, F5. Clearing it sets `pasture_cleared` |
| `fields` | 4 lesser | 12:30 | Farms east of the south road, G4-H5 |
| `corner` | 3 lesser + 1 major | 13:30 | Farms where the road turns south, I6 |
| `north` | 4 lesser | 15:00 | The cut wheat field north of the road east of Barleyford, F3 |
| `east` | 4 lesser | 15:00 | Farms past the corner on the road to Gallowport, J6 |
| `south` | 3 lesser | 16:00 | Fields south of the road before Gallowport, I7 |

Big parties march in loose groups of five (`Horde.formation`). On the road every demon steers away from other demons and the player close by (`Demon._separation`), and sidesteps when stuck. Lesser demons have 60 HP (3 sword hits or 6 punches). Raiders spawn more often (every 150/60/30/20 s by day, up to 18). The ripe wheat is `scripts/world/crops.gd`, a 6x6 grid in every farm plot (88 plots, for balance testing): the player's swing cuts it and drops a bundle of wheat; cut wheat is back the next day.

Lesser demons are slow (walk 17, chase 28, half the old pace) and telegraph every swipe: 0.6 s with claws raised and a red mark where it lands, then 0.5 s of recovery. A punch during the wind-up cancels it. The player's dodge is a short, cheap hop (about 30 units, 4 stamina) and base stamina is 100, so standing still (fast regen) and dodging beats running.

## Major demon posts

| Post id | Position | First manned |
|---|---|---|
| `major_pass` | (3950, 620) | Day 1 |
| `major_north_road` | (3616, 900) | Day 1 |
| `major_gallow_gate` | (3616, 1100) | Day 2 |
| `major_road_east` | (2600, 1216) | Day 2 |
| `major_road_west` | (1800, 1216) | Day 3 |
| `major_barley_edge` | (1200, 1216) | Day 3 |
| `major_barley_square` | (560, 1216) | Day 4 |
| `major_gallow_square` | (3200, 1216) | Day 4 |
