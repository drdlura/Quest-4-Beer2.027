extends "res://scripts/levels/village.gd"
## The whole open world, walled in by tall mountains to the north (and down both
## ends) and the sea to the south. Barleyford (built by village.gd, shifted by BF)
## sits in the west. The East Road runs through farms and forest to Gallowport on
## the south coast. The North Road leaves Gallowport, climbs north and a little east,
## and goes through a narrow pass to the portal basin in the eastern mountains.
## A faint hunters' trail through the forest skips Gallowport (speedrun route).
## Demons walk freely between them (see Horde). Only buildings are separate scenes.
##
##   0 ~~~~~~~~~~~~~~~~~~~~~ NORTHERN MOUNTAINS ~~~~~~~~~~~~~~~~~~~~~~~~~~~~ 4800
##   ^                                               ^^^^^^ [PORTAL] ^^^^^^ ^
##   ^   farms        forest      .....hunters' trail.......  pass         ^
##   ^  BARLEYFORD ===== East Road ===== shrine ====== GALLOWPORT          ^
##   ^   farms        forest                          farms | docks        ^
##   ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ SOUTHERN SEA ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

const W := 4800.0
const H := 2400.0
## Where Barleyford's local (0, 0) lands in the world.
const BF := Vector2(152, 849)  # puts Barleyford's road (local y 367) on the East Road (y 1216)
const ROAD_Y := 1200.0  # top edge of the East Road and Gallowport's high street
const FOREST := Color("34482c")
const ROCK := Color("4a4a52")
const ASH := Color("3a2e2e")
const SEA := Color("1e2a3a")
const SAND := Color("6a6250")
const PLANKS := Color("5a4632")
const FIELD := Color("4a4630")

## Impassable mountains. The gap between the two eastern ranges is the portal
## basin (x 3800-4150, y 260-560), reached by the pass at x 3934-3966.
const MOUNTAINS := [Rect2(0, 0, 4800, 260), Rect2(0, 260, 120, 1790), Rect2(4500, 260, 300, 1790),
	Rect2(3350, 260, 450, 500), Rect2(4150, 260, 350, 500),
	Rect2(3800, 560, 134, 200), Rect2(3966, 560, 184, 200)]
const SEAS := [Rect2(0, 2050, 4800, 350), Rect2(3000, 1800, 1000, 250)]
## Roads: [rect, color]. The hunters' trail is narrow and faint on purpose.
const ROADS := [
	[Rect2(1160, 1200, 1640, 32), ROAD],      # East Road
	[Rect2(3600, 776, 32, 424), ROAD],        # North Road, out of Gallowport
	[Rect2(3600, 760, 366, 32), ROAD],        # North Road, east to the pass
	[Rect2(3934, 560, 32, 216), ROAD],        # the pass
	[Rect2(3384, 1232, 32, 468), COBBLE],     # Gallowport quay street
]
const TRAIL := [Rect2(2296, 700, 16, 500), Rect2(2296, 700, 1050, 16), Rect2(3330, 700, 16, 76),
	Rect2(3330, 768, 270, 16)]

## The ground tiles, baked by tools/bake_ground.tscn from terrain_plan().
const GROUND_SCENE := "res://scenes/world/overworld_ground.tscn"
const FARMS := [Rect2(300, 680, 260, 160), Rect2(640, 700, 240, 150), Rect2(940, 690, 220, 150),
	Rect2(260, 1600, 300, 170), Rect2(660, 1620, 260, 160), Rect2(1200, 1300, 200, 150),
	Rect2(2600, 1000, 180, 150), Rect2(3020, 860, 300, 130), Rect2(3700, 880, 260, 140),
	Rect2(3780, 1300, 300, 170), Rect2(2620, 1500, 260, 160)]


## What ground goes where, as [rect, TerrainPainter terrain], painted in order.
static func terrain_plan() -> Array:
	var T := TerrainPainter
	# The forest is grass with dense trees: a forest-floor terrain would fight the
	# roads through it, since terrains only border grass.
	var plan: Array = []
	for f in FARMS:
		plan.append([f, T.FIELD])
	plan.append([Rect2(0, 1990, 4800, 60), T.SAND])
	plan.append([Rect2(2960, 1740, 1080, 60), T.SAND])
	for w in SEAS:
		plan.append([w, T.WATER])
	for m in MOUNTAINS:
		plan.append([m, T.ROCK])
	plan.append([Rect2(3800, 260, 350, 300), T.DIRT])  # the portal basin
	for t in TRAIL:
		plan.append([t.grow(8), T.DIRT])
	for r in ROADS:
		plan.append([r[0].grow(1), T.COBBLE if r[1] == COBBLE else T.DIRT])
	plan.append([Rect2(2800, 1199, 832, 34), T.COBBLE])  # Gallowport high street
	plan.append([Rect2(3270, 1232, 80, 60), T.COBBLE])   # stockpile yard
	return plan


## No random trees inside these.
var _clear: Array[Rect2] = []


func build() -> void:
	origin = BF
	super.build()
	origin = Vector2.ZERO
	for k in spawns:
		spawns[k] += BF
	size = Vector2(W, H)
	var town := GameState.town_state()

	# Ground tiles, behind everything this level draws itself (docks, Barleyford).
	_ground.clear()
	var tiles: TileMapLayer
	if ResourceLoader.exists(GROUND_SCENE):
		tiles = load(GROUND_SCENE).instantiate()
	else:
		tiles = TerrainPainter.make_layer(terrain_plan(), Vector2(W, H))
	tiles.show_behind_parent = true
	add_child(tiles)
	move_child(tiles, 0)
	for m in MOUNTAINS:
		wall(m)
		_clear.append(m)
	_clear.append(Rect2(3780, 250, 390, 330))
	for w in SEAS:
		wall(w)
		_clear.append(w.grow(30))
	for r in ROADS:
		_clear.append(r[0].grow(20))
	for t in TRAIL:
		_clear.append(t.grow(10))
	_clear.append(Rect2(BF, SIZE))

	# Small farms ring both towns.
	for f in FARMS:
		_clear.append(f.grow(8))
	building(Rect2(1220, 1060, 64, 48), Color("4c4640"), Color("3a3028"), 32, "", {})
	trigger(Vector2(1252, 1116), "read", "Try the farmhouse door",
		{"text": "Boarded up from the inside. A note: 'Gone to my sister's. Demons can have the turnips.'"})
	_clear.append(Rect2(1200, 1040, 110, 100))
	block(Rect2(1900, 1240, 40, 14), Color("3a2a1c"), Color("5a3c22"), 6)  # wrecked wagon
	trigger(Vector2(1920, 1264), "read", "Search the wrecked wagon", {"text":
		"A beer wagon on its side. The barrels are gone. Claw marks on the boards, and drag marks heading east."})

	# Wayside shrine where the hunters' trail leaves the road.
	block(Rect2(2330, 1170, 18, 18), Color("6a6a72"), Color("4a4a52"), 10)
	trigger(Vector2(2339, 1194), "read", "Read the wayside sign", {"text":
		"WEST: Barleyford.  EAST: Gallowport.\nScratched underneath: 'NORTH: hunters' trail. Shorter. Darker. Don't.'"})
	_clear.append(Rect2(2320, 1150, 40, 50))

	_build_gallowport(town)
	_build_portal()

	# Barleyford's stockpile, where raiders come for supplies.
	_prop("stockpile", BF + STOCKPILE).town = "barleyford"
	if town >= GameState.TownState.OVERRUN:
		for p in FIRE_SPOTS:
			_prop("fire", BF + p)
	elif town >= GameState.TownState.ALARMED:
		for x in [975.0, 990.0]:  # barricade at the east gate, leaving a gap at the road's edge
			block(Rect2(BF + Vector2(x, EAST_ROAD_Y - 44), Vector2(10, 26)), Color("4a3424"), Color("5a4230"), 8)

	_forest()


func _build_gallowport(town: int) -> void:
	_clear.append(Rect2(2800, 1040, 1200, 720))
	ground(Rect2(3100, 1700, 600, 100), PLANKS)  # quay
	for y in range(1704, 1800, 8):
		ground(Rect2(3100, y, 600, 1), PLANKS.darkened(0.3))
	for x in [3180.0, 3560.0]:  # piers (decoration)
		ground(Rect2(x, 1800, 14, 160), PLANKS)
	# Houses on both sides of the high street, and down the quay street.
	var roofs := [Color("2c3a4a"), Color("4a3030"), Color("3a3a4c"), Color("2c2c38")]
	var i := 0
	for r in [Rect2(2860, 1100, 96, 64), Rect2(3000, 1090, 112, 72), Rect2(3160, 1100, 80, 64),
			Rect2(3300, 1080, 120, 84), Rect2(3460, 1100, 96, 64), Rect2(2860, 1262, 80, 60),
			Rect2(3000, 1272, 96, 56), Rect2(3150, 1262, 96, 64), Rect2(3440, 1290, 96, 56),
			Rect2(3200, 1460, 120, 70), Rect2(3450, 1460, 100, 64), Rect2(3480, 1600, 90, 70)]:
		building(r, Color("4a4440"), roofs[i % roofs.size()], r.size.x / 2)
		i += 1
	trigger(Vector2(3056, 1178), "read", "Knock at the guard post", {"text":
		"A voice through the door: 'Guard post's closed. On account of the guards being scared.'"})
	trigger(Vector2(3360, 1178), "read", "Try the Drowned Rat inn", {"text":
		"The Drowned Rat. Bolted shut. Through the window you can see a full barrel of beer, guarded by a very nervous innkeeper."})
	trigger(Vector2(3525, 1684), "read", "Read the warehouse notice", {"text":
		"HARBOUR STORES. Property of the Gallowport Merchants' Guild. Absolutely no demons."})
	trigger(Vector2(3616, 1040), "read", "Read the north gate sign", {"text":
		"NORTH ROAD - to the high pastures and the old pass.\nPass CLOSED by order of nobody, because nobody will go up there."})
	_prop("stockpile", Vector2(3300, 1266)).town = "gallowport"
	for p in [Vector2(3200, 1740), Vector2(3300, 1740), Vector2(3620, 1760)]:
		crate(p, "dock_%d" % p.x, "bread")
	block(Rect2(3300, 1880, 120, 40), Color("3a2a1c"), Color("5a3c22"), 16)  # moored ship
	if town >= GameState.TownState.ALARMED:
		for p in [Vector2(2900, 1180), Vector2(3200, 1250), Vector2(3540, 1180), Vector2(3250, 1560)]:
			_prop("fire", p)
	# A few frightened locals: the dockhand on the quay, the widow on the high street,
	# the guard outside the guard post.
	npc({"id": "gallow_dockhand", "dialogue_id": "gallow_dockhand", "display_name": "Dockhand", "position": Vector2(3150, 1730),
		"temper": "flee", "wander_radius": 40.0, "body_color": Color("3a4a5a")})
	npc({"id": "gallow_widow", "dialogue_id": "gallow_widow", "display_name": "Widow Kettle", "position": Vector2(3500, 1214),
		"temper": "flee", "wander_radius": 30.0, "body_color": Color("4a3a4a")})
	npc({"id": "gallow_guard", "dialogue_id": "gallow_guard", "display_name": "Gallowport guard", "position": Vector2(3080, 1192),
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("5a5a62")})
	if not GameState.has_flag("lesser_devil_defeated"):
		var gorvax := Devil.new().setup(false)
		gorvax.position = Vector2(3500, 1740)
		entities.add_child(gorvax)


func _build_portal() -> void:
	var portal := _prop("portal", Horde.PORTAL + Vector2(0, 20))
	portal.closed = GameState.has_flag("devil_defeated")
	wall(Rect2(Horde.PORTAL + Vector2(-30, 10), Vector2(60, 14)))
	if not GameState.has_flag("devil_defeated"):
		var baron := Devil.new().setup(true)
		baron.position = Horde.PORTAL + Vector2(-90, 0)
		entities.add_child(baron)
	trigger(Horde.PORTAL + Vector2(-60, 60), "read", "Read the scorched stake", {"text":
		"A sign burned into the stake: 'INFERNAL REQUISITIONS, FORWARD DEPOT 7. All loads to be signed for.'"})
	for p in [Vector2(3830, 300), Vector2(4110, 320), Vector2(3850, 520), Vector2(4120, 500)]:
		tree(p, Color("2e2a2a"))  # dead trees


## Scatters trees everywhere except roads, towns, farms, mountains and the sea.
## The forest between the towns is dense.
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var dense_rect := Rect2(1300, 260, 1500, 1790)
	for gx in range(0, int(W), 44):
		for gy in range(0, int(H), 40):
			var p := Vector2(gx + rng.randf() * 30.0, gy + rng.randf() * 30.0)
			if rng.randf() > (0.6 if dense_rect.has_point(p) else 0.12):
				continue
			if _clear.any(func(r: Rect2): return r.has_point(p)):
				continue
			tree(p, Color("3c5a32").darkened(rng.randf() * 0.25))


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
