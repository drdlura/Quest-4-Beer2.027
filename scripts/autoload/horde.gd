extends Node
## Demon raids across the overworld. Autoloaded as `Horde`.
##
## Lesser demons spawn at the portal, walk a road route to a town stockpile, take
## one load of supplies and carry it back. Every load delivered adds to `plunder`.
## At 100 plunder the devils seal the stolen stores and the game ends ("sealed").
## Unopposed, that happens around day 4. Every raider the player beats, scares
## off or talks down delays it.
##
## Major demons hold posts along the roads. More posts fill each day.
##
## Each demon is a record (Dictionary). While the overworld is loaded, a Demon node
## drives its record; otherwise the record is moved here, so raids continue while
## the player is indoors or asleep.

signal spawned(rec: Dictionary)
signal removed(id: String)
signal sealed

const PORTAL := Vector2(7924, 300)
## Waypoints from the portal to each town's stockpile, traced along the roads of
## assets/map/layout_terrain.png (both start with the same path to Gallowport). Raiders walk them forward, then back. Both routes
## come down the North Road track through the forest into Gallowport; Barleyford's
## carries on west along the high street and the road through the farms.
const ROUTES := {
	"barleyford": [
		Vector2(7924, 404), Vector2(7908, 812), Vector2(8028, 932), Vector2(8052, 996), Vector2(8052, 1140), Vector2(7884, 1412), Vector2(7884, 1476), Vector2(7916, 1508), Vector2(7932, 1564), Vector2(7932, 1684), Vector2(7812, 1788), Vector2(7668, 1868), Vector2(7516, 2020), Vector2(7492, 2068), Vector2(7484, 2180), Vector2(7268, 2396), Vector2(7268, 2420), Vector2(7172, 2532), Vector2(7172, 2588), Vector2(7124, 2636), Vector2(7052, 2676), Vector2(6708, 2676), Vector2(6684, 2700), Vector2(6684, 3116), Vector2(6660, 3140), Vector2(6204, 3140), Vector2(6180, 3164), Vector2(6180, 3476), Vector2(6148, 3508), Vector2(5924, 3508), Vector2(5868, 3516),
		Vector2(4892, 3524), Vector2(4868, 3500), Vector2(4868, 3156), Vector2(4836, 3124), Vector2(4020, 3124), Vector2(3988, 3092), Vector2(3988, 2692), Vector2(3956, 2660), Vector2(2956, 2660), Vector2(2924, 2628), Vector2(2924, 1716), Vector2(2892, 1684), Vector2(2108, 1676), Vector2(2096, 1671), Vector2(1648, 1671), Vector2(1648, 1689)],
	"gallowport": [
		Vector2(7924, 404), Vector2(7908, 812), Vector2(8028, 932), Vector2(8052, 996), Vector2(8052, 1140), Vector2(7884, 1412), Vector2(7884, 1476), Vector2(7916, 1508), Vector2(7932, 1564), Vector2(7932, 1684), Vector2(7812, 1788), Vector2(7668, 1868), Vector2(7516, 2020), Vector2(7492, 2068), Vector2(7484, 2180), Vector2(7268, 2396), Vector2(7268, 2420), Vector2(7172, 2532), Vector2(7172, 2588), Vector2(7124, 2636), Vector2(7052, 2676), Vector2(6708, 2676), Vector2(6684, 2700), Vector2(6684, 3116), Vector2(6660, 3140), Vector2(6204, 3140), Vector2(6180, 3164), Vector2(6180, 3476), Vector2(6148, 3508), Vector2(5924, 3508), Vector2(5868, 3516),
		Vector2(5868, 3554)],
}
const LESSER_SPEED := 34.0
const MAJOR_SPEED := 40.0
const LOOT_SECONDS := 3.0
## Real seconds between raider spawns, by day (1..4).
const SPAWN_EVERY := [240.0, 90.0, 45.0, 30.0]
const MAX_RAIDERS := 12
const PLUNDER_PER_LOAD := 2
const START_SUPPLIES := 30
## Major demon posts and the day they are first manned.
const MAJOR_POSTS := [
	{"id": "major_pass", "pos": Vector2(8036, 956), "day": 1},
	{"id": "major_north_road", "pos": Vector2(7516, 2020), "day": 1},
	{"id": "major_gallow_gate", "pos": Vector2(7052, 2676), "day": 2},
	{"id": "major_road_east", "pos": Vector2(3988, 2900), "day": 2},
	{"id": "major_road_west", "pos": Vector2(2924, 2200), "day": 3},
	{"id": "major_barley_edge", "pos": Vector2(2404, 1676), "day": 3},
	{"id": "major_barley_square", "pos": Vector2(1496, 1671), "day": 4},
	{"id": "major_gallow_square", "pos": Vector2(5524, 3516), "day": 4},
]

var plunder := 0
var supplies := {}
var records := {}   # id -> record
var live := {}      # ids driven by a Demon node right now (not saved)
var _next_id := 0
var _spawn_wait := 30.0


func _ready() -> void:
	GameState.day_started.connect(func(_d): _man_posts())
	reset()


func reset() -> void:
	from_dict({})


# --- Spawning -------------------------------------------------------------------

func _process(delta: float) -> void:
	_tick(delta)


func _tick(delta: float) -> void:
	if GameState.has_flag("devil_defeated") or GameState.has_flag("sealed"):
		return
	_spawn_wait -= delta
	if _spawn_wait <= 0.0:
		_spawn_wait = SPAWN_EVERY[clampi(GameState.day, 1, 4) - 1]
		var town := _pick_town()
		if town != "" and _count("lesser") < MAX_RAIDERS:
			spawn_lesser(PORTAL, town)
	for rec in records.values():
		if not live.has(rec.id):
			_sim(rec, delta)


func _pick_town() -> String:
	var towns: Array = ["gallowport"] if GameState.day == 1 else ["barleyford", "gallowport"]
	towns = towns.filter(func(t): return supplies[t] > 0)
	if towns.is_empty():
		towns = ["barleyford", "gallowport"].filter(func(t): return supplies[t] > 0)
	return towns.pick_random() if not towns.is_empty() else ""


func _count(type: String) -> int:
	return records.values().filter(func(r): return r.type == type).size()


func spawn_lesser(pos: Vector2, town: String, state := "raid") -> Dictionary:
	_next_id += 1
	var rec := {"id": "lesser_%d" % _next_id, "type": "lesser", "route": town, "i": 1, "dir": 1,
		"state": state, "carrying": false, "wait": 0.0, "hp": 30.0, "pos": pos,
		"persona": _next_id % 3}
	if state != "raid":
		rec.i = nearest_index(rec)
		rec.dir = -1
	return _add(rec)


func spawn_major(id: String, pos: Vector2) -> Dictionary:
	var rec := {"id": id, "type": "major", "route": "gallowport" if pos.x > 2800.0 else "barleyford",
		"i": 0, "dir": -1, "state": "guard", "hp": 90.0, "pos": pos, "post": pos,
		"persona": absi(id.hash()) % 2}
	return _add(rec)


func _add(rec: Dictionary) -> Dictionary:
	records[rec.id] = rec
	spawned.emit(rec)
	return rec


func remove(id: String) -> void:
	if records.erase(id):
		removed.emit(id)


func _man_posts() -> void:
	if GameState.has_flag("devil_defeated"):
		return
	for post in MAJOR_POSTS:
		if post.day <= GameState.day and not records.has(post.id) and not GameState.killed_demons.has(post.id):
			spawn_major(post.id, post.pos)


# --- Routes ---------------------------------------------------------------------

func waypoint(rec: Dictionary) -> Vector2:
	return ROUTES[rec.route][rec.i]


## Index of the route waypoint closest to the demon (used when it turns for home).
func nearest_index(rec: Dictionary) -> int:
	var route: Array = ROUTES[rec.route]
	var best := 0
	for i in route.size():
		if rec.pos.distance_to(route[i]) < rec.pos.distance_to(route[best]):
			best = i
	return best


## Call when a demon reaches its current waypoint. Moves it on to the next one,
## loots at the stockpile and delivers (or just leaves) at the portal.
func reached(rec: Dictionary) -> void:
	var route: Array = ROUTES[rec.route]
	if rec.dir > 0 and rec.i >= route.size() - 1:
		rec.wait = LOOT_SECONDS
		rec.state = "return"
		rec.dir = -1
		if supplies[rec.route] > 0:
			supplies[rec.route] -= 1
			rec.carrying = true
		return
	if rec.dir < 0 and rec.i <= 0:
		if rec.get("carrying", false):
			deliver()
		remove(rec.id)
		return
	rec.i += rec.dir


## Starts a demon heading home to the portal (fleeing, or giving up a fight).
func send_home(rec: Dictionary, state: String) -> void:
	rec.state = state
	rec.i = nearest_index(rec)
	rec.dir = -1


func deliver() -> void:
	plunder = mini(plunder + PLUNDER_PER_LOAD, 100)
	GameState.add_threat(1)
	if plunder >= 100 and not GameState.has_flag("sealed") and not GameState.has_flag("devil_defeated"):
		GameState.set_flag("sealed")
		sealed.emit()


## The player carried a dropped load back (or a raider was talked out of it).
func return_supplies(town: String) -> void:
	supplies[town] = mini(supplies.get(town, 0) + 1, START_SUPPLIES)
	GameState.add_threat(-1)


## Off-screen movement: straight lines between waypoints.
func _sim(rec: Dictionary, delta: float) -> void:
	if rec.get("wait", 0.0) > 0.0:
		rec.wait -= delta
		return
	match rec.state:
		"guard":
			return
		"hostile":
			send_home(rec, "return")
	var speed := MAJOR_SPEED if rec.type == "major" else LESSER_SPEED
	if rec.state == "flee":
		speed *= 1.5
	var target := waypoint(rec)
	var step := speed * delta
	if rec.pos.distance_to(target) <= step:
		rec.pos = target
		reached(rec)
	else:
		rec.pos += (target - rec.pos).normalized() * step


## Skips time while the overworld is not loaded (sleeping, blacking out).
func fast_forward(seconds: float) -> void:
	while seconds > 0.0:
		_tick(minf(seconds, 1.0))
		seconds -= 1.0


# --- Saving -----------------------------------------------------------------------

func to_dict() -> Dictionary:
	var recs := []
	for rec in records.values():
		var r: Dictionary = rec.duplicate()
		r.pos = [rec.pos.x, rec.pos.y]
		if rec.has("post"):
			r.post = [rec.post.x, rec.post.y]
		recs.append(r)
	return {"plunder": plunder, "supplies": supplies, "records": recs,
		"next_id": _next_id, "spawn_wait": _spawn_wait}


func from_dict(data: Dictionary) -> void:
	plunder = int(data.get("plunder", 0))
	supplies = data.get("supplies", {"barleyford": START_SUPPLIES, "gallowport": START_SUPPLIES}).duplicate()
	for town in supplies:
		supplies[town] = int(supplies[town])
	_next_id = int(data.get("next_id", 0))
	_spawn_wait = float(data.get("spawn_wait", 30.0))
	for id in records.keys():
		remove(id)
	for r in data.get("records", []):
		var rec: Dictionary = r.duplicate()
		rec.pos = Vector2(r.pos[0], r.pos[1])
		if r.has("post"):
			rec.post = Vector2(r.post[0], r.post[1])
		for key in ["i", "dir", "persona"]:
			rec[key] = int(rec[key])
		_add(rec)
