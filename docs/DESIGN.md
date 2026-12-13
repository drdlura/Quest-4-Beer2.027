# Quest for Beer 2.027 — Design Doc

A remake of Derek's RPG Maker game *Quest for Beer 1.0*, rebuilt in Godot 4.
Status: **draft v0.2** (vertical slice). Names marked *(placeholder)* are easy to change.

## 1. Pitch

A short top-down action adventure RPG (about 2 hours) in a gothic medieval world.
The beer has stopped coming to town. Chasing the reason leads the hero down the
road to a port town under siege by demons, summoned through a portal by a minor
devil. Played straight on the surface, but every character privately suspects
they are living in a simulation.

- **Platform:** Windows .exe first, plus a Web build for easy playtesting.
- **Engine:** Godot 4 (GDScript), Compatibility renderer, 480×270 base resolution, integer scaling.
- **Tone:** Gloomy gothic look, dry comedic writing.

## 2. Story beats

Main quest chain. The first dialogue option with each key NPC always moves this forward.

| # | Beat | Where | Unlocks |
|---|------|-------|---------|
| 1 | The tavern is out of beer. A **bar patron** passes on a rumor and says to ask the barkeep. | Barleyford tavern *(placeholder names)* | Barkeep dialogue |
| 2 | The **barkeep** explains supply. Beer comes from the brewery, but the **distributor** handles delivery. | Tavern | Distributor location |
| 3 | The **distributor** refuses to travel. There are rumors of demons on the road to the port. | Distributor's yard, edge of Barleyford | The East Road |
| 4 | On the road, the hero meets the first demons and finds wagon wreckage. | East Road / forest | Port town |
| 5 | **Gallowport** *(placeholder)*: townsfolk describe the portal in the marsh and a robed figure at night. | Port town | Marsh |
| 6 | The hero learns the summoner is **a devil, not THE Devil**: a mid-ranking fiend *(name TBD)* who wants a new territory. | Marsh camp / cultist notes | Portal |
| 7 | Close the portal: destroy its anchors (2–3 mini objectives), then fight the devil. | Portal site | Ending |
| 8 | Ending: roads are safe, the distributor delivers, and the tavern pours the first pint. The ending varies with the day and town state reached. | Barleyford tavern | Credits |

**Simulation thread (secondary option).** Every NPC and demon has an extra dialogue
option where they quietly reveal they suspect none of them have free will. These
are optional, short, and escalate over the 4 days, from vague unease on day 1 to
open existential dread on day 4. Collecting enough of them could pay off in the
ending later, but that is a stretch goal and kept separate from the easter eggs.

## 3. Map layout

One continuous overworld. The only scene changes are into and out of buildings.
Crossing the map end to end takes about 5–6 real minutes of walking, so one
in-game day (about 15 real minutes) is enough to make the trip and do things along the way.

```
 WEST                                                          EAST
 +-----------------------------------------------------------------+
 |  [Brewery]       Hills / old chapel ruin          Cliffs   [Sea] |
 |      |                                                     ~~~~  |
 |  BARLEYFORD ----- East Road ----- Crossroads ----- GALLOWPORT ~~ |
 | (home village)   (farms, mill)   (shrine, inn?)   (port town) ~~  |
 |      |                 \                              |      ~~~  |
 |  Distributor's yard     Dark forest (bandits?)     The Marsh      |
 |                                                   [PORTAL] *      |
 +-----------------------------------------------------------------+
```

- **Barleyford** (west): tavern, distributor's yard, homes, chapel, smithy. About 10 enterable buildings.
- **East Road**: the main route, with optional detours (forest, hills) for loot and side NPCs.
- **Gallowport** (east): docks, guard post, inn, merchant. Demons spawn in the marsh just outside it.
- **Portal**: southeast marsh. The demons' front line spreads west from here each day.
- Map size target: about 300×120 tiles at 16×16 px. Built with one TileMapLayer set per layer (ground, detail, walls).

## 4. Day and demon progression

There are 4 days, each about 15 real minutes long (06:00 to 06:00). There is no hard
time limit. Instead the demons advance. The town state is the later of the clock day
and the threat level (`GameState.town_state()`).

| Day | Barleyford | Gallowport | Demons |
|-----|------------|------------|--------|
| 1 | Normal life, no beer | Uneasy, a few sightings | Spawn only around the portal and marsh |
| 2 | **Reacts**: barricades, rumors, guards posted, some NPCs pack up | Under attack, gates shut | Patrols on the east half of the road |
| 3 | **Overrun**: fires, fleeing NPCs, demons in the streets | Mostly fallen | Roam the whole map, stronger types appear |
| 4 | **Destroyed** if the player does nothing | Ruins | Boss guards the portal, the endgame is forced |

- **Threat** (0–100) rises over time and when the portal is left alone. It falls when
  the player clears demons and finishes quest steps. A fast player can keep the town
  at day 1–2 state, and a slow one sees it burn.
- **Persistent demons**: every demon has an id. Killed ones stay dead (saved in
  `GameState.killed_demons`). New waves spawn from the portal at the start of each
  day and walk outward, so cleared areas only refill if the player lets them.
- Each NPC has state per day (position, dialogue set, alive/fled), defined in data.
- Sleeping at a bed takes 8 in-game hours, which is a deliberate trade-off.

### Time of day (hidden clock)

There is **no clock in the UI**. The time of day shows only through the world's
brightness (and, later, what NPCs do). A day has four phases of 6 in-game hours each.
The clock runs at a steady rate, so each phase is about 3¾ real minutes.

| Phase | Hours | Look |
|-------|-------|------|
| Morning, early half | 06–09 | Dark blue-grey, but clearly visible without lights |
| Morning, late half | 09–12 | Brightening |
| Day | 12–18 | Full brightness |
| Evening, golden half | 18–21 | Warm and golden |
| Evening, dusk half | 21–24 | Purple dusk, dimming |
| Night | 00–06 | Darkest, cold blue, still playable |

Morning and Evening are split in halves so the change from dark to bright reads
clearly. Each half holds a steady tint with a short crossfade (`scripts/systems/daylight.gd`).
The player is expected to go to bed during the night (8 hours) and wake in the early
morning, for example bed at 22:00 and up at 06:00. Interiors are lamp-lit and only dim a little at night.

## 5. Core mechanics

**Movement.** 8-direction walking (WASD or arrows) and running (hold Shift), which
costs stamina. A dodge roll may come later. Camera follows the player with limits per area.

**Combat.** Real-time melee, Zelda-like, with knockback.
- The hero starts with an **unarmed punch** (J or Enter) that does a base amount of damage.
- **Anyone can be attacked**, and some objects (crates, barrels) break and may drop food.
  Broken objects come back the next day.
- **Human NPCs** are never hostile at first. When hit, each one either **runs away** or
  **turns aggressive**, depending on the character. Townsfolk forgive you the next day.
- **Low-level mobs** (rats, later wolves) start passive and only fight back once attacked.
  **Higher-level mobs** (demons) are aggressive from the start.
- Getting knocked out is not game over: you black out, lose 8 hours and wake up at home
  with low health.
- Gear: 3–4 weapon upgrades found or bought later, one ranged option (holy water flasks).

**Survival stats.**
- **Health** and **stamina** are shown as bars. **Fatigue** is hidden.
- Stamina is spent by running and attacking. It regenerates slowly while walking,
  moderately while standing still, and very fast while eating or drinking.
- Fatigue builds with the total stamina spent that day and makes every action cost more,
  up to 10x the base cost. Sleeping (8 in-game hours) resets it.
- Healing: food and drink. Ale will heal but briefly wobble your controls, once there is ale.
- Demons (4–5 types): imp (fast, weak), hound (charges), brute (slow, tanky),
  caster (ranged), plus the devil boss with 2–3 phases.

**Dialogue.** Data-driven JSON files in `data/dialogue/`, one per character, keyed by
day and flags. Each conversation has:
1. a main option (advances or points toward the main quest),
2. a simulation option (the secret "we have no free will" thread),
3. small talk and goodbye.

Demons speak too: when one is low on health, or as non-hostile named demons.
Portraits are optional (bust images in `assets/portraits/`).

**Saving.** JSON in `user://` (`SaveManager`). Autosave at the start of each day and on
entering or leaving a building, plus a manual save at beds. 3 slots. The save holds
the day, hour, threat, flags, killed demons, player position, inventory and current scene.

**UI.** Title screen, HUD (health and stamina bars, no clock), dialogue box,
inventory and quest log, and a pause menu with save, load, settings and quit.

## 6. Art and audio

**Style rules (keep it consistent):** 16×16 tiles, characters 16×24 or 16×32,
one limited palette of 32 colors for everything (pick a dark, desaturated palette
from Lospec), nearest-neighbor filtering, no mixed pixel densities.

**Where assets come from: options**

| Source | Pros | Cons |
|--------|------|------|
| CC0 / permissive packs (Kenney, OpenGameArt, itch.io) | Free, fast, legally clean, consistent within a pack | Hard to find one gothic pack that covers everything, mixed packs clash |
| AI image generation | Fast, exactly on theme | True pixel-grid output is unreliable, needs cleanup, style drifts between images, licensing is murky for a public release |
| Hand pixel art | Most consistent, fully owned | Slowest, needs skill and time Derek doesn't have |

**Recommendation: a hybrid built on one CC0 base.**
1. Pick **one** dark-fantasy 16×16 pack with a permissive license as the base for
   tiles and characters, and check the license of each pack before use.
2. Recolor everything to the one shared palette (a script can do this in bulk),
   which is what makes mixed sources look like one game.
3. Fill gaps (demons, the devil, portraits, the portal) with AI-assisted drafts
   that are then cleaned up by hand: downscaled to the grid, palette-locked, and
   outlines fixed.
4. Use placeholder colored squares during the vertical slice, so art never blocks code.

Every asset gets a line in `CREDITS.md` with its source and license.

**Audio.** CC0 sound effects (Kenney audio packs, CC0 on Freesound). For music, use
CC0 or CC-BY tracks from OpenGameArt with credits, about 6 tracks: title, village by
day, village under siege, road, port, boss. The music shifts darker each day.
AI music is acceptable for friends and family builds, but recheck its terms before
any wider release.

## 7. Distribution and playtesting

- **Web build** on an itch.io page set to restricted or password protected. This is
  the easiest way to share a link and needs no install. The build is single-threaded,
  so it needs no special server headers.
- **Windows build**: a single .exe (the game data is embedded), zipped, on the same
  itch page or a shared drive. It is unsigned, so testers will see a SmartScreen
  "More info → Run anyway" prompt. Tell them up front.
- Later: build both automatically with GitHub Actions when a tag is pushed.
- Feedback: a short form link on the title screen, plus the save file for bug reports.

## 8. Project structure

```
project.godot, export_presets.cfg
scenes/   main/  world/  interiors/  actors/  ui/
scripts/  autoload/ (GameState, SaveManager)  actors/  systems/
data/dialogue/      JSON dialogue per character
assets/   sprites/ tilesets/ portraits/ audio/{music,sfx}/ fonts/
docs/     DESIGN.md
```

## 9. Out of scope for now

- Easter eggs. These wait until the basic mechanics and map layout are done.
- Controller support polish, localization, and achievements.

## 10. Vertical slice (current)

Built with placeholder art drawn in code:
- Barleyford's center (tavern, the hero's house, smithy, chapel, the distributor's yard,
  fields, the start of the East Road), the tavern interior and the hero's house.
- Beats 1–3: Old Wendel (patron) → Hilda (barkeep) → Osric Dray (distributor), plus two
  villagers. Every NPC has a main-quest option first and a simulation option second,
  whose lines escalate by town state.
- Punch combat, NPC and mob reactions, breakable crates and barrels, food and drink.
- Health, stamina, hidden fatigue, sleeping, blacking out.
- Hidden clock with the lighting phases above, a "Day N" card each morning.
- Save and load (autosave on doors and beds, manual save in the pause menu).
- One demon type (imp) near the East Road, persistent once killed.

Next: real art pass, the East Road and Gallowport, demon waves by day, NPC schedules.
