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
## The harvest wave (the first party) leaves the portal in pairs, HARVEST_GAP real
## seconds apart, alternating between Barleyford's farms and Gallowport's (half the
## wave each). Each demon is given a farm plot of its own, the nearest of its town's
## by road that nobody has yet, walks the roads (RoadPaths) to the point closest to it, reaps
## every clump of wheat on it (Crops) and carries the lot back to the portal.
##
## The other war parties (PARTIES) come down the hunters' trail each morning on days 1-3 and
## reach the farms between Barleyford and Gallowport around midday. They move slowly,
## in a group, and stay in the farms pillaging hay bales until they are beaten. Hit
## one and the whole party turns on you. Along the road east the player meets them
## in order: two lesser demons, then three, then two and a major demon; in the
## afternoon three more groups of lesser demons spread over the farms further out. They are
## there to slow the first trip down and level the player (soul points) before the
## devils. A party only comes again once the last one is gone.
##
## Each demon is a record (Dictionary). While the overworld is loaded, a Demon node
## drives its record; otherwise the record is moved here, so raids continue while
## the player is indoors or asleep.

signal spawned(rec: Dictionary)
signal removed(id: String)
signal sealed
## A war party has no fighting members left (all dead or running home).
signal party_cleared(party: String)
## A demon finished pillaging a hay bale (a Breakable id in the overworld).
signal bale_taken(bale_id: String)
## A clump of ripe wheat was cut (Crops); by the player, it drops a bundle of wheat.
signal crop_cut(id: String, pos: Vector2, by_player: bool)

const PORTAL := Vector2(7924, 300)
## Waypoints from the portal to each town's stockpile, traced along the roads of
## assets/map/layout_terrain.png (both start with the same path to Gallowport). Raiders walk them forward, then back. Both routes
## come down the North Road track through the forest into Gallowport; Barleyford's
## carries on west along the high street and the road through the farms.
var ROUTES := {  # var: the party routes are added in _ready
	"barleyford": [
		Vector2(7924, 404), Vector2(7908, 812), Vector2(8028, 932), Vector2(8052, 996), Vector2(8052, 1140), Vector2(7884, 1412), Vector2(7884, 1476), Vector2(7916, 1508), Vector2(7932, 1564), Vector2(7932, 1684), Vector2(7812, 1788), Vector2(7668, 1868), Vector2(7516, 2020), Vector2(7492, 2068), Vector2(7484, 2180), Vector2(7268, 2396), Vector2(7268, 2420), Vector2(7172, 2532), Vector2(7172, 2588), Vector2(7124, 2636), Vector2(7052, 2676), Vector2(6708, 2676), Vector2(6684, 2700), Vector2(6684, 3116), Vector2(6660, 3140), Vector2(6204, 3140), Vector2(6180, 3164), Vector2(6180, 3476), Vector2(6148, 3508), Vector2(5924, 3508), Vector2(5868, 3516),
		Vector2(4892, 3524), Vector2(4868, 3500), Vector2(4868, 3156), Vector2(4836, 3124), Vector2(4020, 3124), Vector2(3988, 3092), Vector2(3988, 2692), Vector2(3956, 2660), Vector2(2956, 2660), Vector2(2924, 2628), Vector2(2924, 1716), Vector2(2892, 1684), Vector2(2108, 1676), Vector2(2096, 1671), Vector2(1648, 1671), Vector2(1648, 1689)],
	"gallowport": [
		Vector2(7924, 404), Vector2(7908, 812), Vector2(8028, 932), Vector2(8052, 996), Vector2(8052, 1140), Vector2(7884, 1412), Vector2(7884, 1476), Vector2(7916, 1508), Vector2(7932, 1564), Vector2(7932, 1684), Vector2(7812, 1788), Vector2(7668, 1868), Vector2(7516, 2020), Vector2(7492, 2068), Vector2(7484, 2180), Vector2(7268, 2396), Vector2(7268, 2420), Vector2(7172, 2532), Vector2(7172, 2588), Vector2(7124, 2636), Vector2(7052, 2676), Vector2(6708, 2676), Vector2(6684, 2700), Vector2(6684, 3116), Vector2(6660, 3140), Vector2(6204, 3140), Vector2(6180, 3164), Vector2(6180, 3476), Vector2(6148, 3508), Vector2(5924, 3508), Vector2(5868, 3516),
		Vector2(5868, 3554)],
}
## The hunters' trail, from the portal down through the forest to the crossroads at
## the wayside shrine (G4), traced from assets/map/layout_terrain.png.
const TRAIL := [Vector2(7924, 404), Vector2(7908, 580), Vector2(7780, 716), Vector2(7780, 868), Vector2(7660, 980),
	Vector2(7556, 1036), Vector2(7500, 1060), Vector2(7380, 1068), Vector2(7236, 1132), Vector2(7052, 1292),
	Vector2(6788, 1292), Vector2(6708, 1268), Vector2(6604, 1268), Vector2(6316, 1420), Vector2(6060, 1420),
	Vector2(5948, 1388), Vector2(5732, 1388), Vector2(5596, 1460), Vector2(5084, 1460), Vector2(4892, 1620),
	Vector2(4820, 1652), Vector2(2940, 1652), Vector2(2924, 1668)]
## War parties. "arrive": in-game hour (06-30 scale) they reach the end of their
## route. "spots": where they prowl afterwards, in a loop; a spot with a "bale" is a
## hay bale the overworld places, which they pillage (Barleyford's or Gallowport's
## supplies, per "town"). Keep the spots clear of fences: they walk straight lines.
const PARTIES := {
	"harvest": {  # HARVEST_WAVE lesser, one per farm plot (see _send_harvest); "arrive": the first pair reaches its plot
		"members": [], "arrive": 11.0, "town": "barleyford", "harvest": true, "spots": []},
	"pasture": {  # 3 lesser: Osric's fenced pasture south of the farms east of Barleyford (F5)
		"members": ["lesser", "lesser", "lesser"], "arrive": 11.5, "town": "barleyford",
		"path": [Vector2(2504, 1668), Vector2(2504, 2436)],
		"spots": [{"pos": Vector2(2360, 2436)}, {"pos": Vector2(2490, 2436)},
			{"pos": Vector2(2544, 2590), "bale": "bale_pasture_s"}, {"pos": Vector2(2504, 2144), "bale": "bale_pasture_n"},
			{"pos": Vector2(2490, 2436)}]},
	"fields": {  # 4 lesser: the farms east of the south road (G4-H5)
		"members": ["lesser", "lesser", "lesser", "lesser"], "arrive": 12.5, "town": "barleyford",
		"path": [Vector2(2924, 1950), Vector2(2968, 1950)],
		"spots": [{"pos": Vector2(2968, 1950), "bale": "bale_fields_a"}, {"pos": Vector2(2968, 2370), "bale": "bale_fields_b"},
			{"pos": Vector2(3312, 2376), "bale": "bale_fields_c"}, {"pos": Vector2(3312, 2160), "bale": "bale_fields_d"}]},
	"corner": {  # 3 lesser + a major: the farms where the road turns south (I6)
		"members": ["major", "lesser", "lesser", "lesser"], "arrive": 13.5, "town": "gallowport",
		"path": [Vector2(2924, 2628), Vector2(2956, 2660), Vector2(3956, 2660), Vector2(3988, 2692), Vector2(3988, 2800), Vector2(4036, 2800)],
		"spots": [{"pos": Vector2(4036, 2800), "bale": "bale_corner_a"}, {"pos": Vector2(4036, 3000), "bale": "bale_corner_b"},
			{"pos": Vector2(4368, 2896), "bale": "bale_corner_c"}]},
	"north": {  # 4 lesser: the cut wheat north of the road east of Barleyford (F3)
		"members": ["lesser", "lesser", "lesser", "lesser"], "arrive": 15.0, "town": "barleyford",
		"path": [Vector2(2860, 1668), Vector2(2860, 1520)],
		"spots": [{"pos": Vector2(2860, 1520), "bale": "bale_north_a"}, {"pos": Vector2(2504, 1500), "bale": "bale_north_b"},
			{"pos": Vector2(2504, 1640)}, {"pos": Vector2(2860, 1420)}]},
	"east": {  # 4 lesser: the farms past the corner, on the road to Gallowport (J6)
		"members": ["lesser", "lesser", "lesser", "lesser"], "arrive": 15.0, "town": "gallowport",
		"path": [Vector2(2924, 2628), Vector2(2956, 2660), Vector2(3956, 2660), Vector2(3988, 2692), Vector2(3988, 3092),
			Vector2(4020, 3124), Vector2(4692, 3124), Vector2(4692, 3000)],
		"spots": [{"pos": Vector2(4692, 3000), "bale": "bale_east_a"}, {"pos": Vector2(4692, 2800), "bale": "bale_east_b"},
			{"pos": Vector2(5016, 2900), "bale": "bale_east_c"}]},
	"south": {  # 3 lesser: the fields south of the road before Gallowport (I7)
		"members": ["lesser", "lesser", "lesser"], "arrive": 16.0, "town": "gallowport",
		"path": [Vector2(2924, 2628), Vector2(2956, 2660), Vector2(3956, 2660), Vector2(3988, 2692), Vector2(3988, 3092),
			Vector2(4020, 3124), Vector2(4304, 3124), Vector2(4304, 3340)],
		"spots": [{"pos": Vector2(4304, 3340), "bale": "bale_south_a"}, {"pos": Vector2(4304, 3560), "bale": "bale_south_b"},
			{"pos": Vector2(4304, 3760)}]},
}
## Where each member walks relative to the party's path (the first leads).
const FORMATION := [Vector2.ZERO, Vector2(-12, -8), Vector2(12, -8), Vector2(-6, -18), Vector2(8, -20)]
## Big parties march in loose groups of five, a gap between the groups.
const GROUP_SIZE := 5
const GROUP_GAP := 46.0
## The harvest wave: how many demons (each takes one plot; there are 88), how many
## leave the portal together, and the real seconds between those groups.
const HARVEST_WAVE := 20
const HARVEST_PAIR := 2
const HARVEST_GAP := 10.0
## Where each town's farms are reckoned from (Barleyford's square, Gallowport's stockpile).
const TOWN_CENTRES := {"barleyford": Vector2(1088, 1304), "gallowport": Vector2(5868, 3564)}
## Harvesters: seconds to reap one clump.
const CUT_SECONDS := 4.0
const LESSER_HP := 60.0  # 3 sword hits or 6 punches
const PARTY_SPEED := 20.0
const PARTY_DAYS := 3  # parties come down on days 1..3
const PILLAGE_SECONDS := 4.0
const LESSER_SPEED := 17.0  # half the old pace: lesser demons shamble
const MAJOR_SPEED := 40.0
const LOOT_SECONDS := 3.0
## Real seconds between raider spawns, by day (1..4).
const SPAWN_EVERY := [150.0, 60.0, 30.0, 20.0]
const MAX_RAIDERS := 18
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
## Party id -> last day it was sent.
var parties_sent := {}
var _parties_cleared := {}  # party id -> day it was last cleared (so it is announced once)
var _loading := false
var supplies := {}
var records := {}   # id -> record
var live := {}      # ids driven by a Demon node right now (not saved)
var _next_id := 0
var _spawn_wait := 30.0


func _ready() -> void:
	GameState.day_started.connect(func(_d): _man_posts())
	for id in PARTIES:
		if PARTIES[id].has("path"):
			ROUTES["party_" + id] = TRAIL + PARTIES[id].path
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
	_send_parties()
	_send_harvest()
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
	return records.values().filter(func(r): return r.type == type and not r.has("party")).size()


# --- War parties ------------------------------------------------------------------

## Sends each party down the trail once a day (days 1..PARTY_DAYS) at the hour that
## gets it to the farms at its "arrive" hour. If that hour has already passed (new
## day, a load, sleeping), it starts as far along the route as it would have got.
func _send_parties() -> void:
	if GameState.day > PARTY_DAYS:
		return
	for id in PARTIES:
		if not PARTIES[id].has("path") or int(parties_sent.get(id, 0)) >= GameState.day or _party_members(id).size() > 0:
			continue
		var route: Array = ROUTES["party_" + id]
		var length := _route_length(route)
		var hours_needed := length / PARTY_SPEED / (GameState.REAL_SECONDS_PER_DAY / GameState.HOURS_PER_DAY)
		var leave: float = PARTIES[id].arrive - hours_needed
		if GameState.hour < leave:
			continue
		var walked := (GameState.hour - leave) * GameState.REAL_SECONDS_PER_DAY / GameState.HOURS_PER_DAY * PARTY_SPEED
		send_party(id, minf(walked, length))


func send_party(id: String, walked := 0.0) -> void:
	parties_sent[id] = GameState.day
	var at := _along(ROUTES["party_" + id], walked)
	var i: int = at[0]
	var pos: Vector2 = at[1]
	var arrived: bool = at[2]
	var route: Array = ROUTES["party_" + id]
	var members: Array = PARTIES[id].members
	for k in members.size():
		var off := formation(k)
		var rec := {"id": "%s_d%d_%d" % [id, GameState.day, k], "type": members[k], "route": "party_" + id,
			"i": mini(i, route.size() - 1), "dir": 1, "state": _arrived_state(id) if arrived else "march",
			"party": id, "town": PARTIES[id].town, "offset": off,
			"spot": 0, "carrying": false, "wait": 0.0, "hp": 90.0 if members[k] == "major" else LESSER_HP,
			"pos": pos + off, "persona": (_next_id + k) % (2 if members[k] == "major" else 3)}
		if members[k] == "major":
			rec.post = rec.pos
		if not GameState.killed_demons.has(rec.id):
			_add(rec)
	_next_id += members.size()


## [next waypoint index, position, arrived] after walking `walked` units along a route.
static func _along(route: Array, walked: float) -> Array:
	var i := 1
	var pos: Vector2 = route[0]
	var left := walked
	while i < route.size() and left >= pos.distance_to(route[i]):
		left -= pos.distance_to(route[i])
		pos = route[i]
		i += 1
	var arrived := i >= route.size()
	if not arrived:
		pos = pos.move_toward(route[i], left)
	return [mini(i, route.size() - 1), pos, arrived]


# --- The harvest wave -------------------------------------------------------------

## Harvesters sent so far today (they leave one pair at a time).
var harvest_next := 0
var _plot_order: Array = []  # field index for each member of the wave, in order


func harvest_size() -> int:
	return mini(HARVEST_WAVE, Crops.fields().size())


## The town whose farms member k of the wave raids: pairs alternate, Barleyford's
## first (its farms are the longer walk), so half the wave goes to each town.
static func harvest_town(k: int) -> String:
	return "barleyford" if (k / HARVEST_PAIR) % 2 == 0 else "gallowport"


## The plot for each member of the wave (index k = member k). Every plot belongs to
## the nearer town; each demon takes the nearest of its town's plots by road from
## the portal that nobody has yet.
func plot_order() -> Array:
	if _plot_order.is_empty():
		var lengths := {}
		var by_town := {"barleyford": [], "gallowport": []}
		for fi in Crops.fields().size():
			lengths[fi] = RoadPaths.length(route_points("harvest_%d" % fi))
			var c := Crops.fields()[fi].get_center()
			by_town["barleyford" if c.distance_to(TOWN_CENTRES.barleyford) < c.distance_to(TOWN_CENTRES.gallowport)
				else "gallowport"].append(fi)
		for town in by_town:
			by_town[town].sort_custom(func(a, b): return lengths[a] < lengths[b])
		var used := {"barleyford": 0, "gallowport": 0}
		for k in Crops.fields().size():
			var town := harvest_town(k)
			if used[town] >= by_town[town].size():  # that town has no plots left
				town = "gallowport" if town == "barleyford" else "barleyford"
			_plot_order.append(by_town[town][used[town]])
			used[town] += 1
	return _plot_order


## A route by name. Harvest routes ("harvest_<field>") are worked out on first use:
## from the portal along the roads to where the way into the plot is shortest,
## ending at the plot's edge.
func route_points(name: String) -> Array:
	if not ROUTES.has(name) and name.begins_with("harvest_"):
		var f: Rect2 = Crops.fields()[int(name.get_slice("_", 1))]
		var start: Vector2 = TRAIL[0]
		var pts := RoadPaths.route(start, f.get_center())
		pts[0] = start
		# Stop at the first point inside the plot (the demons reap from there).
		var out := [pts[0]]
		for k in range(1, pts.size()):
			var a: Vector2 = out[-1]
			var b: Vector2 = pts[k]
			var steps := maxi(int(a.distance_to(b) / 4.0), 1)
			var inside := -1
			for t in range(1, steps + 1):
				if f.has_point(a.lerp(b, float(t) / steps)):
					inside = t
					break
			if inside >= 0:
				out.append(a.lerp(b, float(inside) / steps))
				break
			out.append(b)
		ROUTES[name] = out
	return ROUTES[name]


## In-game hour the first pair (bound for Barleyford's farms) leaves the portal so
## it reaches its plot at "arrive". Gallowport's farms are nearer, so its pairs get
## there earlier, around dawn.
func _harvest_leave() -> float:
	var hours_per_sec := GameState.HOURS_PER_DAY / GameState.REAL_SECONDS_PER_DAY
	var first := RoadPaths.length(route_points("harvest_%d" % plot_order()[0]))
	return PARTIES.harvest.arrive - first / PARTY_SPEED * hours_per_sec


## Sends the harvest wave every day (10 demons to each town's farms): pair p
## leaves the portal p * HARVEST_GAP real seconds after the first. Pairs whose time
## has already passed (a load, sleeping) start as far along their route as they
## would have got.
func _send_harvest() -> void:
	if int(parties_sent.get("harvest", 0)) < GameState.day:
		harvest_next = 0  # a new day: a whole new wave, even if some of yesterday's are still out
	var hours_per_sec := GameState.HOURS_PER_DAY / GameState.REAL_SECONDS_PER_DAY
	var leave0 := -1.0
	while harvest_next < harvest_size():
		if leave0 < 0.0:
			leave0 = _harvest_leave()
		var k := harvest_next
		var leave := leave0 + (k / HARVEST_PAIR) * HARVEST_GAP * hours_per_sec
		if GameState.hour < leave:
			return
		parties_sent["harvest"] = GameState.day
		harvest_next += 1
		var fi: int = plot_order()[k]
		var name := "harvest_%d" % fi
		var route := route_points(name)
		var at := _along(route, (GameState.hour - leave) / hours_per_sec * PARTY_SPEED)
		var rec := {"id": "harvest_d%d_%d" % [GameState.day, k], "type": "lesser", "route": name,
			"i": at[0], "dir": 1, "state": "harvest" if at[2] else "march", "party": "harvest",
			"town": harvest_town(k), "carrying": false, "wait": 0.0, "hp": LESSER_HP,
			"pos": at[1] + Vector2(0, 8 * (k % HARVEST_PAIR)), "persona": (_next_id + k) % 3,
			"field": fi, "units": 0}
		if not GameState.killed_demons.has(rec.id):
			_add(rec)


## Where member k walks relative to the party's path: the first groups of five in a
## loose cluster, each later group a little further back.
static func formation(k: int) -> Vector2:
	var g := k / GROUP_SIZE
	var m := k % GROUP_SIZE
	var base: Vector2 = FORMATION[m % FORMATION.size()]
	return base + Vector2(((g * 7) % 3 - 1) * 10.0, -g * GROUP_GAP)


func _arrived_state(party: String) -> String:
	return "harvest" if PARTIES[party].get("harvest", false) else "prowl"


func _route_length(route: Array) -> float:
	var total := 0.0
	for k in route.size() - 1:
		total += route[k].distance_to(route[k + 1])
	return total


func _party_members(party: String) -> Array:
	return records.values().filter(func(r): return r.get("party", "") == party)


## Members still in the fight (not running home).
func _party_fighters(party: String) -> Array:
	return _party_members(party).filter(func(r): return r.state != "flee")


func _check_party(party: String) -> void:
	if party == "" or _loading or not _party_fighters(party).is_empty():
		return
	if party == "harvest" and harvest_next < harvest_size():  # more pairs still to come
		return
	if _parties_cleared.get(party, -1) != parties_sent.get(party, 0):
		_parties_cleared[party] = parties_sent.get(party, 0)
		party_cleared.emit(party)
		if party == "pasture":
			GameState.set_flag("pasture_cleared")


## Where a prowling demon is heading.
func prowl_target(rec: Dictionary) -> Vector2:
	var spots: Array = PARTIES[rec.party].spots
	return spots[int(rec.spot) % spots.size()].pos + rec.get("offset", Vector2.ZERO)


## Call when a prowling demon reaches its spot: it stops to pillage (if there is a
## bale left), then moves on to the next spot.
func prowl_reached(rec: Dictionary) -> void:
	var spots: Array = PARTIES[rec.party].spots
	var spot: Dictionary = spots[int(rec.spot) % spots.size()]
	var bale: String = "village:" + spot.bale if spot.has("bale") else ""
	if bale != "" and not GameState.broken_objects.has(bale):
		if not rec.get("looting", false):
			rec.looting = true
			rec.wait = PILLAGE_SECONDS
			return
		GameState.broken_objects[bale] = true
		bale_taken.emit(bale)
		if not rec.get("carrying", false) and supplies.get(rec.town, 0) > 0:
			supplies[rec.town] -= 1
			rec.carrying = true
	else:
		rec.wait = randf_range(1.0, 3.0)  # loiter
	rec.looting = false
	rec.spot = (int(rec.spot) + 1) % spots.size()


# --- Harvest ----------------------------------------------------------------------

var _claimed := {}  # clump id -> harvester id (not saved: claims are re-made on load)


## Where a harvester is heading: its claimed clump, or the nearest free one in its
## plot. With no wheat left there it heads home to the portal with what it has.
func harvest_target(rec: Dictionary) -> Vector2:
	var id: String = rec.get("crop", "")
	if id != "" and (GameState.broken_objects.has("village:" + id) or _claimed.get(id, rec.id) != rec.id):
		id = ""
	if id == "":
		var c: Dictionary = Crops.nearest_free(rec.pos, int(rec.get("field", 0)), _claimed)
		if c.is_empty():
			_harvest_done(rec)
			return rec.pos
		id = c.id
		rec.crop = id
		rec.crop_pos = c.pos
		_claimed[id] = rec.id
	return rec.crop_pos + Vector2(0, 3)  # stand just in front of it


## At the clump: reap it (CUT_SECONDS), then take the next one, until the plot is bare.
func harvest_reached(rec: Dictionary) -> void:
	if rec.get("crop", "") == "":
		return
	if not rec.get("cutting", false):
		rec.cutting = true
		rec.wait = CUT_SECONDS
		return
	rec.cutting = false
	var id: String = rec.crop
	rec.crop = ""
	_claimed.erase(id)
	if not GameState.broken_objects.has("village:" + id):
		cut_crop(id, rec.crop_pos, false)
		rec.units = int(rec.get("units", 0)) + 1


func _harvest_done(rec: Dictionary) -> void:
	_claimed.erase(rec.get("crop", ""))
	rec.crop = ""
	rec.carrying = int(rec.get("units", 0)) > 0
	send_home(rec, "return")


## Cuts a clump of ripe wheat (Crops) and lets the overworld redraw it.
func cut_crop(id: String, pos: Vector2, by_player: bool) -> void:
	GameState.broken_objects["village:" + id] = true
	crop_cut.emit(id, pos, by_player)


## A party member stops fighting (lost the player) and goes back to its business.
func resume(rec: Dictionary) -> void:
	if rec.i >= route_points(rec.route).size() - 1 or rec.state == "prowl" or rec.has("units"):
		rec.state = _arrived_state(rec.party)
	else:
		rec.state = "march"
		rec.i = nearest_index(rec)
		rec.dir = 1


func spawn_lesser(pos: Vector2, town: String, state := "raid") -> Dictionary:
	_next_id += 1
	var rec := {"id": "lesser_%d" % _next_id, "type": "lesser", "route": town, "i": 1, "dir": 1,
		"state": state, "carrying": false, "wait": 0.0, "hp": LESSER_HP, "pos": pos,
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
	var party: String = records.get(id, {}).get("party", "")
	if records.erase(id):
		removed.emit(id)
		_check_party(party)


func _man_posts() -> void:
	if GameState.has_flag("devil_defeated"):
		return
	for post in MAJOR_POSTS:
		if post.day <= GameState.day and not records.has(post.id) and not GameState.killed_demons.has(post.id):
			spawn_major(post.id, post.pos)


# --- Routes ---------------------------------------------------------------------

func waypoint(rec: Dictionary) -> Vector2:
	return route_points(rec.route)[rec.i] + rec.get("offset", Vector2.ZERO)


## Index of the route waypoint closest to the demon (used when it turns for home).
func nearest_index(rec: Dictionary) -> int:
	var route: Array = route_points(rec.route)
	var best := 0
	for i in route.size():
		if rec.pos.distance_to(route[i]) < rec.pos.distance_to(route[best]):
			best = i
	return best


## Call when a demon reaches its current waypoint. Moves it on to the next one,
## loots at the stockpile and delivers (or just leaves) at the portal.
func reached(rec: Dictionary) -> void:
	var route: Array = route_points(rec.route)
	if rec.dir > 0 and rec.i >= route.size() - 1 and rec.has("party"):
		rec.state = _arrived_state(rec.party)
		return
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
			deliver(1 if rec.has("units") else PLUNDER_PER_LOAD)
		remove(rec.id)
		return
	rec.i += rec.dir


## Starts a demon heading home to the portal (fleeing, or giving up a fight).
func send_home(rec: Dictionary, state: String) -> void:
	rec.state = state
	rec.i = nearest_index(rec)
	rec.dir = -1
	_check_party(rec.get("party", ""))


func deliver(amount := PLUNDER_PER_LOAD) -> void:
	plunder = mini(plunder + amount, 100)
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
			if rec.has("party"):
				resume(rec)
			else:
				send_home(rec, "return")
	var speed := speed_of(rec)
	if rec.state == "flee":
		speed = maxf(speed, LESSER_SPEED) * 1.5
	var target := prowl_target(rec) if rec.state == "prowl" else harvest_target(rec) if rec.state == "harvest" \
		else waypoint(rec)
	var step := speed * delta
	if rec.pos.distance_to(target) <= step:
		rec.pos = target
		if rec.state == "prowl":
			prowl_reached(rec)
		elif rec.state == "harvest":
			harvest_reached(rec)
		else:
			reached(rec)
	else:
		rec.pos += (target - rec.pos).normalized() * step


## Walking speed of a demon going about its business (not chasing or fleeing).
func speed_of(rec: Dictionary) -> float:
	if rec.has("party"):
		return PARTY_SPEED
	return MAJOR_SPEED if rec.type == "major" else LESSER_SPEED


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
		if rec.has("offset"):
			r.offset = [rec.offset.x, rec.offset.y]
		recs.append(r)
	return {"plunder": plunder, "supplies": supplies, "records": recs,
		"next_id": _next_id, "spawn_wait": _spawn_wait, "parties_sent": parties_sent,
		"harvest_next": harvest_next}


func from_dict(data: Dictionary) -> void:
	plunder = int(data.get("plunder", 0))
	supplies = data.get("supplies", {"barleyford": START_SUPPLIES, "gallowport": START_SUPPLIES}).duplicate()
	for town in supplies:
		supplies[town] = int(supplies[town])
	_next_id = int(data.get("next_id", 0))
	_spawn_wait = float(data.get("spawn_wait", 30.0))
	parties_sent = data.get("parties_sent", {}).duplicate()
	harvest_next = int(data.get("harvest_next", 0))
	_loading = true
	_parties_cleared.clear()
	for id in records.keys():
		remove(id)
	_loading = false
	for r in data.get("records", []):
		if not ROUTES.has(r.route) and not str(r.route).begins_with("harvest_"):
			continue  # a route from an older version (the old harvest party)
		var rec: Dictionary = r.duplicate()
		rec.pos = Vector2(r.pos[0], r.pos[1])
		if r.has("post"):
			rec.post = Vector2(r.post[0], r.post[1])
		if r.has("offset"):
			rec.offset = Vector2(r.offset[0], r.offset[1])
		if r.has("spot"):
			rec.spot = int(r.spot)
		for key in ["i", "dir", "persona"]:
			rec[key] = int(rec[key])
		_add(rec)
