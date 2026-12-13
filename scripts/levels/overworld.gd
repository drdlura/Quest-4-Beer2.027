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

## Terrain, walls, farms, buildings and fences come from Derek's layout images
## (MapLayout, assets/map/). The ground tiles are baked from them into GROUND_SCENE
## by tools/bake_ground.tscn.
const GROUND_SCENE := "res://scenes/world/overworld_ground.tscn"
const ROOFS := [Color("2c3a4a"), Color("4a3030"), Color("3a3a4c"), Color("2c2c38")]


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
		tiles = MapLayout.make_ground()
	tiles.show_behind_parent = true
	add_child(tiles)
	move_child(tiles, 0)
	for r in MapLayout.solid_rects():
		wall(r)
	var i := 0
	for r in MapLayout.building_rects():
		building(r, Color("4a4440"), ROOFS[i % ROOFS.size()], r.size.x / 2)
		i += 1
	for r in MapLayout.fence_rects():
		block(r, Color("4a3424"), Color("5a4230"), 8)

	trigger(Vector2(1252, 1116), "read", "Try the farmhouse door",
		{"text": "Boarded up from the inside. A note: 'Gone to my sister's. Demons can have the turnips.'"})
	block(Rect2(1900, 1240, 40, 14), Color("3a2a1c"), Color("5a3c22"), 6)  # wrecked wagon
	trigger(Vector2(1920, 1264), "read", "Search the wrecked wagon", {"text":
		"A beer wagon on its side. The barrels are gone. Claw marks on the boards, and drag marks heading east."})

	# Wayside shrine where the hunters' trail leaves the road.
	block(Rect2(2330, 1170, 18, 18), Color("6a6a72"), Color("4a4a52"), 10)
	trigger(Vector2(2339, 1194), "read", "Read the wayside sign", {"text":
		"WEST: Barleyford.  EAST: Gallowport.\nScratched underneath: 'NORTH: hunters' trail. Shorter. Darker. Don't.'"})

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
	ground(Rect2(3100, 1700, 600, 100), PLANKS)  # quay
	for y in range(1704, 1800, 8):
		ground(Rect2(3100, y, 600, 1), PLANKS.darkened(0.3))
	for x in [3180.0, 3560.0]:  # piers (decoration)
		ground(Rect2(x, 1800, 14, 160), PLANKS)
	# The houses come from the layout image (red blocks).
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


## Scatters trees by the layout: dense in forest and black tree blocks, sparse on
## grass, none near roads, fields, water, towns, buildings or yellow zones.
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for gx in range(0, int(W), 44):
		for gy in range(0, int(H), 40):
			var p := Vector2(gx + rng.randf() * 30.0, gy + rng.randf() * 30.0)
			if rng.randf() < MapLayout.tree_chance(p):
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
