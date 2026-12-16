extends Node
## Global game state: the 4-day clock, demon threat, and story flags.
## Autoloaded as `GameState`. Everything here is saved by SaveManager.

signal time_changed(day: int, hour: float)
signal day_started(day: int)
signal threat_changed(level: int)
## Osric the porter runs back into Barleyford at 10:00 on day 1.
signal porter_returned
## Demon soul points changed (hidden stat; raises max health and stamina).
signal souls_changed(points: int)

const FINAL_DAY := 4
const DAY_START_HOUR := 6.0   # days run 06:00 -> 06:00 next day
const HOURS_PER_DAY := 24.0
## One in-game day (24 hours) is about 15 real minutes. It has four 6-hour phases:
## Morning 06-12, Day 12-18, Evening 18-24, Night 00-06. The player is expected
## to sleep (8 hours) through the night and wake in the early morning.
const REAL_SECONDS_PER_DAY := 15.0 * 60.0
const PHASE_HOURS := 6.0

enum Phase { MORNING, DAY, EVENING, NIGHT }

## Town state per day (see docs/DESIGN.md, "Day and demon progression").
enum TownState { NORMAL, ALARMED, OVERRUN, DESTROYED }

var day := 1
var hour := DAY_START_HOUR
var clock_running := true
## 0..100. Rises with time and portal activity, falls when the player
## kills demons or completes main quest steps. Crossing a threshold
## advances the town state even if the clock has not.
var threat := 0
## Story flags, e.g. flags["talked_to_barkeep"] = true.
var flags: Dictionary = {}
## Carried items are story flags too. Flag -> [name, tag text]. Shown on the pause screen.
const ITEMS := {
	"has_masters_sword": ["My master's sword", "My master's sword. Well, that's what it says on the tag. Do you think the smith was going to forget who made this one? *Not to be confused with \"The Master Sword\""],
}
## Ids of persistent demons the player has killed, so they stay dead.
var killed_demons: Dictionary = {}
## Per-NPC state that must survive scene changes and saves,
## e.g. npc_states["patron"] = {"hp": 20, "mood": "hostile"}.
var npc_states: Dictionary = {}
## Bodies of everyone killed, where they fell (see Corpse). Saved.
var corpses: Array = []
## Ids of broken objects (crates, barrels) and taken pickups. Reset each day.
var broken_objects: Dictionary = {}
## Hidden. Earned by killing demons (more for big ones and devils).
var soul_points := 0
## What each NPC remembers about talking to the player (see dialogue_box.gd):
## npc_memory["hilda"] = {"seen": {node_id: true}, "talks": 3, "resume": "h_osric"}.
var npc_memory: Dictionary = {}

## The porter left before dawn for an extra run to Gallowport, turned back, lost his
## wagon at the crossroads and is back on foot at this hour on day 1.
const PORTER_BACK_HOUR := 10.0
## Soul points per kill.
const SOULS := {"lesser": 1, "major": 4, "lesser_devil": 12, "greater_devil": 25}


func _process(delta: float) -> void:
	if not clock_running:
		return
	hour += delta * HOURS_PER_DAY / REAL_SECONDS_PER_DAY
	if hour >= DAY_START_HOUR + HOURS_PER_DAY:
		advance_day()
	time_changed.emit(day, clock_hour())
	_check_porter()


func _check_porter() -> void:
	if not has_flag("porter_back") and (day > 1 or hour >= PORTER_BACK_HOUR):
		set_flag("porter_back")
		porter_returned.emit()


func add_souls(kind: String) -> void:
	soul_points += SOULS.get(kind, 1)
	souls_changed.emit(soul_points)


func advance_day() -> void:
	if day >= FINAL_DAY:
		hour = DAY_START_HOUR + HOURS_PER_DAY - 0.01
		clock_running = false  # day 4 never ends on its own; the ending triggers instead
		return
	day += 1
	hour = DAY_START_HOUR
	broken_objects.clear()
	day_started.emit(day)


## Skips time forward (sleeping, blacking out). Crossing 06:00 starts the next day.
func advance_hours(hours: float) -> void:
	Horde.fast_forward(hours * REAL_SECONDS_PER_DAY / HOURS_PER_DAY)  # raids go on while you sleep
	var end := hour + hours
	while end >= DAY_START_HOUR + HOURS_PER_DAY and day < FINAL_DAY:
		end -= HOURS_PER_DAY
		advance_day()
	hour = minf(end, DAY_START_HOUR + HOURS_PER_DAY - 0.01)
	time_changed.emit(day, clock_hour())
	_check_porter()


## Current phase of the day. Never shown as a clock, only through lighting and NPCs.
func phase() -> Phase:
	return mini(int((hour - DAY_START_HOUR) / PHASE_HOURS), Phase.NIGHT) as Phase


## Hour of the day on a 0..24 dial.
func clock_hour() -> float:
	return fmod(hour, HOURS_PER_DAY)


func town_state() -> TownState:
	# The later of clock day and threat level wins.
	var from_threat := TownState.NORMAL
	if threat >= 90:
		from_threat = TownState.DESTROYED
	elif threat >= 60:
		from_threat = TownState.OVERRUN
	elif threat >= 30:
		from_threat = TownState.ALARMED
	return maxi(day - 1, from_threat) as TownState


func add_threat(amount: int) -> void:
	threat = clampi(threat + amount, 0, 100)
	threat_changed.emit(threat)


func set_flag(flag: String, value: Variant = true) -> void:
	flags[flag] = value


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


## Carried food and drink: kind (Pickup.KINDS) -> count. Kept in flags so it saves.
func food() -> Dictionary:
	return flags.get("food", {})


func add_food(kind: String, count := 1) -> void:
	var f := food().duplicate()
	f[kind] = int(f.get(kind, 0)) + count
	if f[kind] <= 0:
		f.erase(kind)
	flags["food"] = f


## Names of the items the player carries.
func carried_items() -> Array:
	return ITEMS.keys().filter(has_flag).map(func(k): return ITEMS[k][0])


func to_dict() -> Dictionary:
	return {
		"day": day, "hour": hour, "threat": threat,
		"flags": flags, "killed_demons": killed_demons,
		"npc_states": npc_states, "broken_objects": broken_objects,
		"horde": Horde.to_dict(),
		"soul_points": soul_points, "npc_memory": npc_memory, "corpses": corpses,
	}


func from_dict(data: Dictionary) -> void:
	day = int(data.get("day", 1))
	hour = float(data.get("hour", DAY_START_HOUR))
	threat = int(data.get("threat", 0))
	flags = data.get("flags", {})
	killed_demons = data.get("killed_demons", {})
	npc_states = data.get("npc_states", {})
	broken_objects = data.get("broken_objects", {})
	soul_points = int(data.get("soul_points", 0))
	npc_memory = data.get("npc_memory", {})
	corpses = data.get("corpses", []).duplicate()
	souls_changed.emit(soul_points)
	Horde.from_dict(data.get("horde", {}))
	clock_running = true
	day_started.emit(day)


## Fresh state for a new game.
func reset() -> void:
	from_dict({})
