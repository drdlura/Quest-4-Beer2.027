# Quest for Beer 2.027 — Design Doc

A remake of Derek's RPG Maker game *Quest for Beer 1.0*, rebuilt in Godot 4.
Status: **draft v0.3** (open world, demons and endings). Names marked *(placeholder)* are easy to change.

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
| 0 | **Opening.** The hero wakes in the cottage they inherited from their grandfather (no land, no tools). Last night the hero and Wendel drank the Tankard dry, so **Osric** (the porter/distributor) left at midnight for an extra run to Gallowport. The journal in the pack tells the backstory. | Hero's cottage | — |
| 1 | The tavern is out of beer. **Wendel** (the drunkard, oddly prophetic) says Osric will come back empty and sends the hero to the barkeep. Only Wendel talks about demons; other townsfolk only saw strange lights in the eastern mountains at dawn. | Barleyford tavern | Barkeep dialogue |
| 2 | The **barkeep** says Osric is due back mid-morning. | Tavern | Osric's yard |
| 3 | **10:00, day 1**: Osric runs back in on foot. On the south road he saw the portal's purple light, remembered Wendel's ramblings and turned back, but demons came down the hunters' trail and jumped him at the crossroads (G4); his wagon lies there. He asks the hero to save his animals in his pasture outside town. Bram lends the sword at any time. | Distributor's yard | Osric's pasture |
| 3a | **Pasture**: two lesser demons (the first war party) prowl the pasture. Beat them, go back to Osric for thanks; he won't drive the road until it's safe and sends the hero to Bram. This brings the player back to Barleyford before Gallowport. | Farms east of Barleyford | The road east |
| 4 | On the road through the farms the hero meets bigger war parties: three lesser demons, then two and a major demon, pillaging hay bales. No gates: they slow the first trip and level the hero (soul points) before the devils. | Farms between the towns | Port town |
| 5 | **Gallowport**: the town is being raided. Talking to demons reveals they are scavengers from the Ashen Reach, and that **Gorvax**, a lesser devil, runs the stores at the docks. | Port town | Gorvax fight |
| 6 | Beat **Gorvax** (sub-boss). He reveals that **Baron Malgrith**, a devil but not THE Devil, runs the raids from a portal in the mountains north of Gallowport, and that his ward on the Baron is now broken. | Gallowport docks | Portal |
| 7 | Fight the **Baron** by the portal. Beaten, he offers to make the hero a devil. | Portal site | Ending |
| 8 | Ending: refuse and the portal closes, the roads are safe, the distributor delivers and the tavern pours the first pint. The other endings are in 4b. | Barleyford tavern | Credits |

**Simulation thread (secondary option).** Every NPC and demon has an extra dialogue
option where they quietly reveal they suspect none of them have free will. These
are optional, short, and escalate over the 4 days, from vague unease on day 1 to
open existential dread on day 4. Collecting enough of them could pay off in the
ending later, but that is a stretch goal and kept separate from the easter eggs.

## 3. Map layout

One continuous open world (`scripts/levels/overworld.gd`, 4800×2400 units). Tall
mountains close it off to the north and down both ends, and the sea closes it off to the
south. The player can wander in almost any direction, but the roads give an obvious
order: Barleyford, east to Gallowport, then north and a little east to the portal. The
only scene changes are into and out of buildings. Demons walk freely between the portal
and both towns.

```
 ^^^^^^^^^^^^^^^^^^^^^^^^ NORTHERN MOUNTAINS ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
 ^                                            ^^^^^^^ [PORTAL] ^^^^^^^      ^
 ^   farms            forest     ...... hunters' trail ......  | pass        ^
 ^  BARLEYFORD ====== East Road ====== shrine ======= GALLOWPORT farms       ^
 ^   farms     farmhouse  wagon   dense forest          | quay, docks        ^
 ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ SOUTHERN SEA ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
```

- **Barleyford** (west, `village.gd`, placed at (200, 900)): tavern, home, smithy,
  chapel, the distributor's yard and the town stockpile, ringed by small farms.
- **East Road**: a boarded-up farmhouse, a wrecked beer wagon, then dense forest.
- **Wayside shrine**: where the hunters' trail leaves the road. The trail is a faint,
  narrow path north through the forest that joins the North Road and skips Gallowport.
  It is the speedrun route. First-time players follow the road.
- **Gallowport** (south coast): the high street from the west gate to the north gate,
  guard post, the Drowned Rat inn, the stockpile yard, the quay street down to the
  harbour stores and docks (with the lesser devil Gorvax), and farms around it.
- **North Road**: leaves Gallowport's north gate and climbs north and a little east to a
  narrow pass into the eastern mountains.
- **Portal basin** (in the mountains): ash, dead trees, the portal and Baron Malgrith.
  Raiders come down the pass and through Gallowport, so the port is hit first.
- Fires and barricades appear as the town state worsens (Gallowport one stage early).

## 4. Day and demon progression

There are 4 days, each about 15 real minutes long (06:00 to 06:00). There is no hard
time limit. Instead the demons advance. The town state is the later of the clock day
and the threat level (`GameState.town_state()`).

| Day | Barleyford | Gallowport | Demons |
|-----|------------|------------|--------|
| 1 | Normal life, no beer | Uneasy, raiders on the docks | Raiders go to Gallowport only. Majors at the pass and on the North Road |
| 2 | **Reacts**: barricade at the east gate | Fires, gates shut | Raiders hit both towns. Majors at Gallowport's north gate and on the East Road |
| 3 | **Overrun**: fires in town | Burning | More raiders, majors at Barleyford's edge |
| 4 | **Destroyed** if the player does nothing | Ruins | Majors in both town squares. The stores are sealed around now |

- **Threat** (0–100) drives the town state with the clock. Each load the demons
  deliver adds 1. Each demon killed or beaten takes 2–3 off, and each load returned takes 1 off.
- **Plunder** (0–100, `Horde.plunder`) is the real timer. Each load of supplies a raider
  carries back through the portal adds 2. At 100 the devils seal the stores and the
  game ends ("Last call"). Unopposed this lands around day 4. Every raider the player
  beats, scares off or talks down pushes it back, so a player who keeps fighting can stretch it.
- **Raids keep going off-screen.** Demons are records in the `Horde` autoload. While the
  player is indoors or asleep they move along their routes in the background, so sleeping
  8 hours costs about 13 raider-minutes.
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

## 4b. Demons, devils and endings

**Lore.** The demons come from the Ashen Reach, a realm so hostile (burning soil,
boiling rivers) that nothing can be farmed. They survive by scavenging other realms
through portals. Baron Malgrith (a devil, not THE Devil) runs this raid, and his
lieutenant Gorvax keeps the stores at the Gallowport docks. Every demon who will talk
explains some of this.

**Lesser demons (raiders).** Humanoid, thin, in tattered rags, with purple, grey or
green skin and long clawed hands. They spawn at the portal (every 4 min on day 1, down
to every 30 s on day 4, at most 12 at once), walk the road to a town stockpile, take a
load, and carry it back. They ignore the player unless hit. When hit they drop the load
(the player can carry it back to the town) and fight. Below 35% health they run for the
portal. They can be talked to while raiding or running, and talked into dropping the
load and going home. Three personalities: Skulk, Grubb and Nettle.

**Major demons.** Bigger, horned, armed with a cleaver or glaive. Each holds a post
(more posts fill each day) and attacks on sight. Fight loop: the demon winds up (red
area on the ground), the player dodges, then punches while it recovers (stars over its
head). Punches outside the opening do a quarter damage. At 25% health it drops its
weapon (a trophy) and runs for the portal, and can be talked to. Two personalities:
Korrag and Hessa.

**Devils** (wings and tail to set them apart). Neither one dies: beaten, they kneel and talk.
- **Gorvax, lesser devil** (Gallowport docks): glares (a red aim line), then dashes
  along it. He is dazed after each dash, and for longer if he hits a wall. At half
  health he calls two raiders. Beating him breaks the Baron's ward.
- **Baron Malgrith** (by the portal): tail sweep (ring around him), then he flies (can't
  be hit) and drops fire on the player's position, then slams down on their last spot and
  is winded. Immune until Gorvax is beaten. At half health he calls a major demon and two
  raiders, and his attacks speed up.

**Dodge roll** (K or Ctrl): a quick dash with no damage taken, 10 stamina.

**Endings** (`ENDINGS` in `scenes/main/main.gd`):

| Ending | How |
|--------|-----|
| You died | Killed by a demon, or killed by a devil and refusing its deal |
| Last call | Plunder reaches 100: the devils seal the stores |
| Middle management (bad-bad) | Killed by a devil and accepting its deal: you serve the Baron |
| A devil, not the Devil (bad-good) | Beat the Baron and accept his offer: you become a devil and raid worlds |
| A winner is you (hero) | Beat the Baron and refuse: the portal closes and the beer flows |

Getting knocked out by townsfolk or rats still just blacks you out at home.
The ending screen offers the title screen or loading the last save (autosaves happen on
doors, beds and every morning).

**Easter eggs.** Main-quest lines lean on video game references ("All your barrels are
belong to us", "Stay a while and listen", "Your beer is in another realm", "But thou must!"),
and the simulation lines on science fiction and isekai (reincarnated by a hay cart,
the missing logout button, waypoints, the save file, the holodeck, green rain).

## 5. Core mechanics

**Movement.** 8-direction walking (WASD or arrows) and running (hold Shift), which
costs stamina. Dodge roll on K or Ctrl. Camera follows the player with limits per area.

**Combat.** Real-time melee, Zelda-like, with knockback.
- The hero starts with an **unarmed punch** (J or Enter) that does a base amount of damage.
- **Anyone can be attacked**, and some objects (crates, barrels) break and may drop food.
  Broken objects come back the next day.
- **Human NPCs** are never hostile at first. When hit, each one either **runs away** or
  **turns aggressive**, depending on the character. Townsfolk forgive you the next day.
- **Low-level mobs** (rats, later wolves) start passive and only fight back once attacked.
  Lesser demons fight back only when attacked; major demons and devils attack on sight (see 4b).
- Getting knocked out by townsfolk or animals is not game over: you black out, lose 8
  hours and wake up at home with low health. Dying to demons or devils is an ending (see 4b).
- Gear: 3–4 weapon upgrades found or bought later, one ranged option (holy water flasks).

**Survival stats.**
- **Health** and **stamina** are shown as bars. **Fatigue** is hidden.
- Stamina is spent by running and attacking. It regenerates slowly while walking,
  moderately while standing still, and very fast while eating or drinking.
- Fatigue builds with half the stamina spent that day and makes every action cost more,
  up to 10x the base cost. Sleeping (8 in-game hours) resets it.
- Healing: food and drink. Ale will heal but briefly wobble your controls, once there is ale.
- Demons: lesser demons (raiders), major demons (brute, reaver), and two devil bosses (see 4b).
- **Demon soul points** (hidden, `GameState.soul_points`): 1 per lesser demon, 4 per major,
  12 for Gorvax, 25 for the Baron. Each point adds 4 max health (up to +200) and 2 max
  stamina (up to +120); base stamina is 100, and the gain is added to the current values at once.

**Dialogue.** Data-driven JSON files in `data/dialogue/`, one per character, keyed by
day and flags. Each conversation has:
1. a main option (advances or points toward the main quest),
2. a simulation option (the secret "we have no free will" thread),
3. small talk and goodbye.

Demons speak too: when one is low on health, or as non-hostile named demons.

**NPC memory.** Townsfolk remember talking to you (`GameState.npc_memory`, saved), with
no extra writing per NPC (Derek's spec):
- **No repeats:** a greeting never offers a branch you've already been down. Mark an
  option `"repeat": true` to keep it (asking Hilda for a drink).
- **"You're back?":** returning to a greeting you've heard (day-escalating greetings: heard
  today) shows "You're back?" plus the last main-quest line that NPC gave, with OK (ends
  the talk) and any unused branches. Once every branch is used it's OK or NO, and NO loops
  on "But thou must!".
- **Story moves on:** when `start` picks a new greeting (the porter is back, and so on), it
  plays in full first, minus used branches.
- **Resume:** walking away mid-chain is remembered and the next greeting offers
  "About what you were saying before...".
- Inside a chain, options you've already heard are drawn dimmer.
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
- Beats 0–3: waking in the cottage, Old Wendel (patron) → Hilda (barkeep) → Osric Dray
  (distributor, back at midday), plus villagers. Every NPC has a main-quest option first and a simulation option second,
  whose lines escalate by town state.
- Punch combat, NPC and mob reactions, breakable crates and barrels, food and drink.
- Health, stamina, hidden fatigue, sleeping, blacking out.
- Hidden clock with the lighting phases above, a "Day N" card each morning.
- Save and load (autosave on doors and beds, manual save in the pause menu).
- The open world, raids, major demons, both devils and all five endings (see 3, 4 and 4b).

Next: real art pass, Gallowport townsfolk dialogue and interiors, NPC schedules, a weapon system for trophies.
