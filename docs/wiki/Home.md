# Quest for Beer 2.027 wiki

One table per kind of game object. Each page lists where the object lives in the code, so it is quick to find and update.

| Page | What it tracks |
|---|---|
| [NPCs](NPCs.md) | Townsfolk: dialogue file, location, role, temper |
| [Demons and devils](Demons-and-Devils.md) | Stats, soul points, posts, dialogue |
| [Items](Items.md) | Carried items (`GameState.ITEMS`), food, loot, breakables |
| [Locations](Locations.md) | Map sections, buildings, interiors, signs |
| [Art status](Art-Status.md) | What is painted, what is still a placeholder, what to generate next |
| [Quest flags and endings](Quest-Flags.md) | Every story flag, who sets it, who reads it; the 5 endings |

Design doc: [docs/DESIGN.md](../DESIGN.md). Art credits: [CREDITS.md](../../CREDITS.md).

**Keeping it current:** when a PR adds or changes an NPC, demon, item, building, art file or flag, it updates the matching page here in the same PR.
