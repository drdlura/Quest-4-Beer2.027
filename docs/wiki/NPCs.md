# NPCs

Every NPC has a main-quest option first and a "simulation" option second (see `docs/DESIGN.md`). Dialogue lives in `data/dialogue/<id>.json`. Temper: **flee** runs when hit, **fight** turns hostile.

## Barleyford

| Name | Dialogue | Where (code) | Role | Temper / stats | Art |
|---|---|---|---|---|---|
| Old Wendel | `wendel.json` | Empty Tankard, `tavern.gd` | The drunk patron. Oddly prophetic: the only one who talks about demons before Osric returns. Sends you to Hilda. | flee, 25 HP | placeholder |
| Hilda the Barkeep | `hilda.json` | Empty Tankard, `tavern.gd` | Knows Osric is due back at midday. Sets `knows_distributor`. | fight, 50 HP, 8 dmg | placeholder |
| Osric Dray | `osric.json` | Away until 12:00 day 1, then his yard (`village.gd` `OSRIC_HOME`) | The porter/distributor. Came back empty; won't drive the road until it's safe. Sends you to Bram. | flee | placeholder |
| Bram the Smith | `bram.json` | Smithy, `village.gd` | Lends **My Master's Sword** at any time. | fight, 60 HP, 9 dmg | placeholder |
| Mara | `mara.json` | Square, `village.gd` | Villager. | flee, wanders | placeholder |
| Corporal Aldous | `aldous.json` | East edge by the road, `village.gd` | Town guard ("Stop right there, criminal scum!"). | fight, 8 dmg | placeholder |
| Brother Ambrose | `ambrose.json` | By the cottages, `village.gd` | Keeper of the locked chapel, former brewmaster. | flee ("Wololo!") | placeholder |
| Rats (x3) | none | Vegetable patch, `village.gd` | Low-level mob, passive until punched. | 20 HP, 4 dmg | placeholder |

## Gallowport

All three are built in `overworld.gd` `_build_gallowport()`.

| Name | Dialogue | Role | Temper / stats | Art |
|---|---|---|---|---|
| Tam the Dockhand | `gallow_dockhand.json` | Witness at the docks; Gorvax news. | flee | placeholder |
| Widow Kettle | `gallow_widow.json` | Frightened local. | flee | placeholder |
| Sergeant Brask (guard) | `gallow_guard.json` | The one guard still outside. | fight, 50 HP, 8 dmg | placeholder |

> **Known issue:** their positions, (4250,660), (3520,340) and (3240,290), are far north of Gallowport (town is x 2800-4000, y 1040-1760). Two of them land inside mountain rects. They probably need moving into town.

## Shared

`_common.json` holds shared nodes, such as "must" ("But thou must!").
