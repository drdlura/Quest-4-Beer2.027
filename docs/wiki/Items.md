# Items

## Carried items (`GameState.ITEMS`)

Carried items are story flags. They show on the inventory screen (I / Tab).

| Flag | Name | From | Tag text | Art |
|---|---|---|---|---|
| `has_masters_sword` | My master's sword | Bram (any time) | "My master's sword. Well, that's what it says on the tag..." *Not to be confused with "The Master Sword"* | needed |
| `trophies` (count) | Demon weapons (n) | Beaten major demons (cleaver, glaive) | shown as a count | needed |

To do: show the sword's tag text on the inventory screen (deferred by Derek).

## Food and drink (`scripts/world/pickup.gd`)

[E] eats or drinks it on the spot; [F] takes it into the pack (`GameState.food()`, saved in `flags.food`), and [E] on it in the pack (I) uses it later. Taken food comes back with the next day, like broken crates.

| Kind | Name | Heals | Eat time | Found |
|---|---|---|---|---|
| `bread` | Bread | 10 | 1.5 s | crates, tavern table, docks |
| `water` | Mug of water | 4 | 1.0 s | home, tavern, barrels |
| `stew` | Bowl of stew | 25 | 2.0 s | tavern table |

## Loot (`scripts/world/loot.gd`)

| Kind | What it does |
|---|---|
| Stolen supplies | Dropped by raiders; carry back to the town stockpile to undo plunder. |
| Demon weapon | Dropped by majors; adds 1 to `trophies`. |

## Breakables (`crate()` in level scripts)

| Where | Ids | Contents |
|---|---|---|
| Barleyford, by Osric's yard | crate1-3, barrel1-2 | bread, water |
| Hero's home | home_crate, crate | bread |
| Empty Tankard | keg1-3 | water |
| Gallowport docks | dock_3200, dock_3300, dock_3620 | bread |

Broken objects reset each day.
