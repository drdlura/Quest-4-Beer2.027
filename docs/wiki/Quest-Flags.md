# Quest flags and endings

Flags live in `GameState.flags`. Dialogue sets them with `"set"` and checks them with `"if"` / `"unless"`. Flags starting with `_` are temporary, set by code just before a conversation.

| Flag | Set by | Read by | Meaning |
|---|---|---|---|
| `heard_rumor` | Wendel | dialogue, `main.gd` | Heard the beer is in trouble |
| `knows_distributor` | Hilda | dialogue | Knows to wait for Osric |
| `porter_back` | `GameState` at 10:00 day 1 | Osric, Hilda, Wendel, `village.gd` | Osric is home, on foot (his wagon lies at the G4 crossroads) |
| `met_distributor` | Osric | dialogue | Talked to Osric after his return |
| `livestock_asked` | Osric | `main.gd` objective | Osric asked you to save his animals in the pasture |
| `pasture_cleared` | `horde.gd` | Osric, `main.gd` | The "pasture" war party is dead or fled |
| `osric_thanked` | Osric | Osric, `main.gd` | Osric thanked you (bread and cheese, heals) |
| `wendel_gloated` | Wendel | Wendel | "Told you!" line used |
| `has_masters_sword` | Bram | inventory, dialogue | Carrying the sword (item) |
| `trophies` (number) | `loot.gd` | inventory | Demon weapons taken |
| `gorvax_met`, `baron_met` | `devil.gd` | devil.gd | First meeting with each devil |
| `lesser_devil_defeated` | `devil.gd` (Gorvax) | Gallowport NPCs, `overworld.gd` | Gorvax beaten |
| `devil_defeated` | `devil.gd` (Baron) | portal, endings, NPCs | Baron beaten, portal closed |
| `sealed` | `horde.gd` at 100 plunder | endings | Devils sealed the stores |
| `_talk_fleeing`, `_talk_carrying` | `demon.gd` | demon dialogue | Demon is fleeing / carrying a load |
| `_player_down` | `main.gd` | devil dialogue | Player lost the fight (offer to serve) |

## Day progression

Town state is the later of the clock day and threat (30 / 60 / 90): **Normal** (day 1), **Alarmed** (day 2), **Overrun** (day 3), **Destroyed** (day 4).

## Endings (`scenes/main/main.gd` `ENDINGS`)

| Id | Title | How |
|---|---|---|
| `death` | YOU DIED | Player dies |
| `sealed` | LAST CALL | Plunder hits 100 (around day 4) |
| `servant` | MIDDLE MANAGEMENT | Lose to a devil and sign on (bad-bad) |
| `devil` | A DEVIL, NOT THE DEVIL | Beat the Baron and take the horns (bad-good) |
| `hero` | A WINNER IS YOU | Beat the Baron and refuse |
