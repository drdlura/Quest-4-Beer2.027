extends "res://scripts/levels/village.gd"
## The whole open world, laid out by Derek in assets/map/layout_terrain.png and
## layout_objects.png (read by MapLayout; see docs/map/README.md). Mountains close
## the north, the sea the south. Barleyford (built by village.gd, shifted by BF) sits
## in the west among farms; a road runs east and south through the farms to Gallowport
## on the coast. From Gallowport the North Road track winds up through the forest to
## the portal basin in the north-east mountains. The hunters' trail leaves the road
## at the wayside shrine east of Barleyford and reaches the basin directly (speedrun).
## Demons walk freely between them (see Horde). Only buildings are separate scenes.
## Signs, NPCs and props below are placed by hand: move them when the layout changes.

## Where Barleyford's local (0, 0) lands in the world.
const BF := Vector2(1088, 1304)  # the purple block in the layout image (126x71 px)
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
	size = MapLayout.size()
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

	trigger(Vector2(2448, 1916), "read", "Try the farmhouse door",
		{"text": "Boarded up from the inside. A note: 'Gone to my sister's. Demons can have the turnips.'"})
	block(Rect2(3424, 2690, 40, 14), Color("3a2a1c"), Color("5a3c22"), 6)  # wrecked wagon
	trigger(Vector2(3444, 2714), "read", "Search the wrecked wagon", {"text":
		"A beer wagon on its side. The barrels are gone. Claw marks on the boards, and drag marks heading east."})

	# Wayside shrine where the hunters' trail leaves the road.
	block(Rect2(2963, 1595, 18, 18), Color("6a6a72"), Color("4a4a52"), 10)
	trigger(Vector2(2972, 1620), "read", "Read the wayside sign", {"text":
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
	ground(Rect2(5648, 4000, 608, 104), PLANKS)  # quay
	for y in range(4004, 4104, 8):
		ground(Rect2(5648, y, 608, 1), PLANKS.darkened(0.3))
	for x in [5720.0, 6120.0]:  # piers (decoration)
		ground(Rect2(x, 4104, 14, 160), PLANKS)
	# The houses come from the layout image (red blocks).
	trigger(Vector2(5560, 3496), "read", "Knock at the guard post", {"text":
		"A voice through the door: 'Guard post's closed. On account of the guards being scared.'"})
	trigger(Vector2(5840, 3496), "read", "Try the Drowned Rat inn", {"text":
		"The Drowned Rat. Bolted shut. Through the window you can see a full barrel of beer, guarded by a very nervous innkeeper."})
	trigger(Vector2(6056, 3984), "read", "Read the warehouse notice", {"text":
		"HARBOUR STORES. Property of the Gallowport Merchants' Guild. Absolutely no demons."})
	trigger(Vector2(7080, 2650), "read", "Read the north gate sign", {"text":
		"NORTH ROAD - to the high pastures and the old pass.\nPass CLOSED by order of nobody, because nobody will go up there."})
	_prop("stockpile", Vector2(5868, 3564)).town = "gallowport"
	for p in [Vector2(5720, 4040), Vector2(5860, 4040), Vector2(6160, 4060)]:
		crate(p, "dock_%d" % p.x, "bread")
	block(Rect2(5864, 4128, 120, 40), Color("3a2a1c"), Color("5a3c22"), 16)  # moored ship
	if town >= GameState.TownState.ALARMED:
		for p in [Vector2(5420, 3540), Vector2(5960, 3460), Vector2(6200, 3540), Vector2(5960, 3800)]:
			_prop("fire", p)
	# A few frightened locals: the dockhand on the quay, the widow on the high street,
	# the guard outside the guard post.
	npc({"id": "gallow_dockhand", "dialogue_id": "gallow_dockhand", "display_name": "Dockhand", "position": Vector2(5800, 4030),
		"temper": "flee", "wander_radius": 40.0, "body_color": Color("3a4a5a")})
	npc({"id": "gallow_widow", "dialogue_id": "gallow_widow", "display_name": "Widow Kettle", "position": Vector2(6080, 3516),
		"temper": "flee", "wander_radius": 30.0, "body_color": Color("4a3a4a")})
	npc({"id": "gallow_guard", "dialogue_id": "gallow_guard", "display_name": "Gallowport guard", "position": Vector2(5584, 3500),
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("5a5a62")})
	if not GameState.has_flag("lesser_devil_defeated"):
		var gorvax := Devil.new().setup(false)
		gorvax.position = Vector2(6100, 4040)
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
	for p in [Vector2(7790, 220), Vector2(8060, 230), Vector2(7800, 400), Vector2(8040, 390)]:
		tree(p, Color("2e2a2a"))  # dead trees


## Scatters trees by the layout: dense in forest and black tree blocks, sparse on
## grass, none near roads, fields, water, towns, buildings or yellow zones.
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for gx in range(0, int(size.x), 44):
		for gy in range(0, int(size.y), 40):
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
