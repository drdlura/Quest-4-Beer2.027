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
