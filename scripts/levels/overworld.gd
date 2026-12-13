extends "res://scripts/levels/village.gd"
## The whole open world: Barleyford (built by village.gd) in the northwest, the East
## Road through farmland and forest, the crossroads, Gallowport and its docks in the
## east, and the marsh with the portal in the south. Demons walk freely between them
## (see Horde). Only buildings are separate scenes.
##
##   0 ---------- 960 ------------------ 2400 --------------- 3200 ------- 4440 ~~ sea
##   | BARLEYFORD |---- East Road -------- X ----------------- | GALLOWPORT  |docks|
##   |            |  farms / forest        |  meadows          |             |     |
##   | forest     |  forest                |  south road       |  cliffs     |     |
##   |            |              marsh    [PORTAL]   marsh     |             |     |

const W := 4800.0
const H := 1440.0
const FOREST := Color("34482c")
const MARSH := Color("3a3a34")
const ASH := Color("3a2e2e")
const SEA := Color("1e2a3a")
const PLANKS := Color("5a4632")

## No random trees inside these.
var _clear: Array[Rect2] = []


func build() -> void:
	super.build()
	size = Vector2(W, H)
	var town := GameState.town_state()

	# Ground. Barleyford drew its own 960x640 corner already.
	ground(Rect2(960, 0, W - 960, H), GRASS)
	ground(Rect2(0, 640, 960, H - 640), FOREST)
	ground(Rect2(960, 380, 1360, 700), FOREST)
	speckle(Rect2(960, 0, W - 960, H), GRASS.darkened(0.2), 3000, 11)
	speckle(Rect2(960, 0, W - 960, H), GRASS.lightened(0.12), 1200, 12)
	ground(Rect2(1900, 1040, 1300, 400), MARSH)
	speckle(Rect2(1900, 1040, 1300, 400), Color("2a3a3a"), 600, 13)
	ground(Rect2(2250, 1150, 500, 290), ASH)
	speckle(Rect2(2250, 1150, 500, 290), Color("5a2a2a"), 300, 14)
	ground(Rect2(4440, 0, W - 4440, H), SEA)
	speckle(Rect2(4440, 0, W - 4440, H), Color("2e3e52"), 500, 15)
	wall(Rect2(4440, 0, W - 4440, H))
	for y in [430.0, 610.0]:  # piers (decoration)
		ground(Rect2(4440, y, 200, 14), PLANKS)

	# Roads.
	ground(Rect2(960, 300, 3340, 32), ROAD)
	speckle(Rect2(960, 300, 3340, 32), ROAD.darkened(0.2), 700, 16)
	ground(Rect2(2384, 332, 32, 760), ROAD)
	speckle(Rect2(2384, 332, 32, 760), ROAD.darkened(0.2), 160, 17)
	_clear.append_array([Rect2(940, 280, 3400, 72), Rect2(2360, 280, 80, 830),
		Rect2(0, 0, 960, 640), Rect2(3160, 40, 1300, 880), Rect2(2200, 1100, 600, 340)])

	# Farmland along the west half of the East Road.
	for f in [Rect2(1060, 150, 260, 120), Rect2(1400, 160, 200, 110), Rect2(1080, 360, 220, 100)]:
		ground(f, Color("4a4630"))
		for y in range(int(f.position.y) + 6, int(f.end.y), 12):
			ground(Rect2(f.position.x + 6, y, f.size.x - 12, 3), Color("3a3624"))
		_clear.append(f.grow(8))
	building(Rect2(1340, 200, 64, 48), Color("4c4640"), Color("3a3028"), 32, "", {})
	trigger(Vector2(1372, 256), "read", "Try the farmhouse door",
		{"text": "Boarded up from the inside. A note: 'Gone to my sister's. Demons can have the turnips.'"})
	_clear.append(Rect2(1320, 180, 110, 100))
	block(Rect2(1700, 340, 40, 14), Color("3a2a1c"), Color("5a3c22"), 6)  # wrecked wagon
	trigger(Vector2(1720, 364), "read", "Search the wrecked wagon", {"text":
		"A beer wagon on its side. The barrels are gone. Claw marks on the boards, and drag marks heading south."})

	# Crossroads.
	block(Rect2(2440, 270, 18, 18), Color("6a6a72"), Color("4a4a52"), 10)  # shrine
	trigger(Vector2(2449, 294), "read", "Read the crossroads sign", {"text":
		"WEST: Barleyford.  EAST: Gallowport.  SOUTH: the Marsh.\nSomeone has added in charcoal: 'SOUTH: DON'T.'"})
	_clear.append(Rect2(2430, 250, 40, 50))

	_build_gallowport(town)
	_build_marsh()

	# Barleyford's stockpile, where raiders come for supplies.
	_prop("stockpile", Vector2(780, 378)).town = "barleyford"
	if town >= GameState.TownState.OVERRUN:
		for p in [Vector2(150, 220), Vector2(250, 378), Vector2(470, 175), Vector2(640, 200), Vector2(760, 405)]:
			_prop("fire", p)
	elif town >= GameState.TownState.ALARMED:
		for x in [930.0, 950.0]:  # barricade at the east gate
			block(Rect2(x, 268, 10, 26), Color("4a3424"), Color("5a4230"), 8)

	_forest()


func _build_gallowport(town: int) -> void:
	ground(Rect2(3200, 60, 1240, 840), Color("3a4630"))
	ground(Rect2(3200, 300, 1100, 32), COBBLE)
	speckle(Rect2(3200, 300, 1100, 32), COBBLE.darkened(0.25), 300, 21)
	ground(Rect2(4100, 340, 340, 380), PLANKS)
	for y in range(344, 720, 8):
		ground(Rect2(4100, y, 340, 1), PLANKS.darkened(0.3))
	ground(Rect2(3860, 332, 80, 60), COBBLE)
	# Houses on both sides of the high street.
	var roofs := [Color("2c3a4a"), Color("4a3030"), Color("3a3a4c"), Color("2c2c38")]
	var i := 0
	for r in [Rect2(3260, 200, 96, 64), Rect2(3400, 190, 112, 72), Rect2(3560, 200, 80, 64),
			Rect2(3700, 180, 120, 84), Rect2(3880, 200, 96, 64), Rect2(3260, 362, 80, 60),
			Rect2(3400, 372, 96, 56), Rect2(3560, 362, 112, 64), Rect2(3720, 380, 96, 56),
			Rect2(3990, 390, 90, 70)]:
		building(r, Color("4a4440"), roofs[i % roofs.size()], r.size.x / 2)
		i += 1
	trigger(Vector2(3456, 278), "read", "Knock at the guard post", {"text":
		"A voice through the door: 'Guard post's closed. On account of the guards being scared.'"})
	trigger(Vector2(3760, 278), "read", "Try the Drowned Rat inn", {"text":
		"The Drowned Rat. Bolted shut. Through the window you can see a full barrel of beer, guarded by a very nervous innkeeper."})
	trigger(Vector2(4035, 474), "read", "Read the warehouse notice", {"text":
		"HARBOUR STORES. Property of the Gallowport Merchants' Guild. Absolutely no demons."})
	_prop("stockpile", Vector2(3900, 386)).town = "gallowport"
	for p in [Vector2(4200, 380), Vector2(4300, 380), Vector2(4380, 520)]:
		crate(p, "dock_%d" % p.x, "bread")
	block(Rect2(4500, 480, 120, 40), Color("3a2a1c"), Color("5a3c22"), 16)  # moored ship
	if town >= GameState.TownState.ALARMED:
		for p in [Vector2(3300, 280), Vector2(3600, 350), Vector2(3940, 280), Vector2(4150, 600)]:
			_prop("fire", p)
	# A few frightened locals.
	npc({"id": "gallow_dockhand", "dialogue_id": "gallow_dockhand", "display_name": "Dockhand", "position": Vector2(4250, 660),
		"temper": "flee", "wander_radius": 40.0, "body_color": Color("3a4a5a")})
	npc({"id": "gallow_widow", "dialogue_id": "gallow_widow", "display_name": "Widow Kettle", "position": Vector2(3520, 340),
		"temper": "flee", "wander_radius": 30.0, "body_color": Color("4a3a4a")})
	npc({"id": "gallow_guard", "dialogue_id": "gallow_guard", "display_name": "Gallowport guard", "position": Vector2(3240, 290),
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("5a5a62")})
	if not GameState.has_flag("lesser_devil_defeated"):
		var gorvax := Devil.new().setup(false)
		gorvax.position = Vector2(4280, 520)
		entities.add_child(gorvax)


func _build_marsh() -> void:
	for p in [Vector2(2000, 1100), Vector2(2900, 1120), Vector2(2100, 1300), Vector2(3000, 1320)]:
		ground(Rect2(p, Vector2(140, 60)), Color("1e2e30"))  # bog pools (walkable, for now)
	var portal := _prop("portal", Horde.PORTAL + Vector2(0, 20))
	portal.closed = GameState.has_flag("devil_defeated")
	wall(Rect2(Horde.PORTAL + Vector2(-30, 10), Vector2(60, 14)))
	if not GameState.has_flag("devil_defeated"):
		var baron := Devil.new().setup(true)
		baron.position = Horde.PORTAL + Vector2(0, -90)
		entities.add_child(baron)
	trigger(Horde.PORTAL + Vector2(-60, -40), "read", "Read the scorched stake", {"text":
		"A sign burned into the stake: 'INFERNAL REQUISITIONS, FORWARD DEPOT 7. All loads to be signed for.'"})


## Scatters trees everywhere except roads, towns and clearings.
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for gx in range(0, int(W), 44):
		for gy in range(0, int(H), 40):
			var p := Vector2(gx + rng.randf() * 30.0, gy + rng.randf() * 30.0)
			var dense := Rect2(960, 380, 1360, 700).has_point(p) or (p.x < 960 and p.y > 640)
			if p.x > 4420 or rng.randf() > (0.55 if dense else 0.12):
				continue
			if _clear.any(func(r: Rect2): return r.has_point(p)):
				continue
			var swamp := p.y > 1040 and p.x > 1900 and p.x < 3200
			tree(p, Color("2e3a2a") if swamp else Color("3c5a32").darkened(rng.randf() * 0.2))


func _prop(style: String, pos: Vector2) -> Prop:
	var p := Prop.new()
	p.style = style
	p.position = pos
	entities.add_child(p)
	return p


# --- Demons ---------------------------------------------------------------------------

func _ready() -> void:
	Horde.spawned.connect(_on_spawned)
	Horde.removed.connect(_on_removed)
	for rec in Horde.records.values():
		_on_spawned(rec)


func _exit_tree() -> void:
	Horde.spawned.disconnect(_on_spawned)
	Horde.removed.disconnect(_on_removed)


func _on_spawned(rec: Dictionary) -> void:
	entities.add_child(Demon.new().setup(rec))


func _on_removed(id: String) -> void:
	for n in entities.get_children():
		if n is Demon and n.id == id and not n.is_queued_for_deletion():
			n.queue_free()
