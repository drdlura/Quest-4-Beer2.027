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

const PORTAL := Vector2(3975, 400)
## Waypoints from the portal to each town's stockpile. Raiders walk them forward,
## then back. Keep the roads between waypoints free of obstacles. Both routes come
## down the pass and the North Road into Gallowport; Barleyford's carries on west
## along the high street and the East Road.
const ROUTES := {
	"barleyford": [Vector2(3950, 440), Vector2(3950, 776), Vector2(3616, 776), Vector2(3616, 1216),
		Vector2(2800, 1216), Vector2(1160, 1216), Vector2(712, 1216), Vector2(712, 1234)],
	"gallowport": [Vector2(3950, 440), Vector2(3950, 776), Vector2(3616, 776), Vector2(3616, 1216),
		Vector2(3300, 1216), Vector2(3300, 1256)],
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
	{"id": "major_pass", "pos": Vector2(3950, 620), "day": 1},
	{"id": "major_north_road", "pos": Vector2(3616, 900), "day": 1},
	{"id": "major_gallow_gate", "pos": Vector2(3616, 1100), "day": 2},
	{"id": "major_road_east", "pos": Vector2(2600, 1216), "day": 2},
	{"id": "major_road_west", "pos": Vector2(1800, 1216), "day": 3},
	{"id": "major_barley_edge", "pos": Vector2(1200, 1216), "day": 3},
	{"id": "major_barley_square", "pos": Vector2(560, 1216), "day": 4},
	{"id": "major_gallow_square", "pos": Vector2(3200, 1216), "day": 4},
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
