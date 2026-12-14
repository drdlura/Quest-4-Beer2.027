# NPCs

Every NPC has a main-quest option first and a "simulation" option second (see `docs/DESIGN.md`). Dialogue lives in `data/dialogue/<id>.json`. Temper: **flee** runs when hit, **fight** turns hostile.

## Barleyford

| Name | Dialogue | Where (code) | Role | Temper / stats | Art |
|---|---|---|---|---|---|
| Old Wendel | `wendel.json` | Empty Tankard, `tavern.gd` | The drunk patron. Oddly prophetic: the only one who talks about demons before Osric returns. Sends you to Hilda. | flee, 25 HP | placeholder |
| Hilda the Barkeep | `hilda.json` | Empty Tankard, `tavern.gd` | Knows Osric is due back mid-morning. Sets `knows_distributor`. | fight, 50 HP, 8 dmg | placeholder |
| Osric Dray | `osric.json` | Away until 10:00 day 1, then his yard (`village.gd` `OSRIC_HOME`) | The porter/distributor. Turned back when he saw the portal's light (remembering Wendel), was jumped at the G4 crossroads and ran home on foot. Asks you to save his animals (`livestock_asked`), thanks you once the pasture party is gone, then sends you to Bram. | flee | placeholder |
| Bess, mule, cows, sheep | none | Osric's pasture, F5 (`overworld.gd` `LIVESTOCK`) | Osric's animals. Flee when hit; bodies stay. | flee, 25 HP | placeholder |
| Bram the Smith | `bram.json` | Smithy, `village.gd` | Lends **My Master's Sword** at any time. | fight, 60 HP, 9 dmg | placeholder |
| Mara | `mara.json` | Square, `village.gd` | Villager. | flee, wanders | placeholder |
| Corporal Aldous | `aldous.json` | East edge by the road, `village.gd` | Town guard ("Stop right there, criminal scum!"). | fight, 8 dmg | placeholder |
| Brother Ambrose | `ambrose.json` | By the cottages, `village.gd` | Keeper of the locked chapel, former brewmaster. | flee ("Wololo!") | placeholder |
| Rats (x3) | none | Vegetable patch, `village.gd` | Low-level mob, passive until punched. | 20 HP, 4 dmg | placeholder |

## Gallowport

All three are built in `overworld.gd` `_build_gallowport()`.

| Name | Dialogue | Where | Role | Temper / stats | Art |
|---|---|---|---|---|---|
| Tam the Dockhand | `gallow_dockhand.json` | Quay, west end (3150, 1730) | Witness at the docks; Gorvax news. | flee | placeholder |
| Widow Kettle | `gallow_widow.json` | High street (3500, 1214) | Frightened local. | flee | placeholder |
| Sergeant Brask (guard) | `gallow_guard.json` | Outside the guard post (3080, 1192) | The one guard still outside. | fight, 50 HP, 8 dmg | placeholder |


## Shared

`_common.json` holds shared nodes, such as "must" ("But thou must!").
