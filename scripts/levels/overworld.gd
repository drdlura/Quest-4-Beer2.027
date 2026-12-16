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
		if r.position.x < 4800.0:  # farm homesteads get painted art (_build_homesteads)
			continue
		building(r, Color("4a4440"), ROOFS[i % ROOFS.size()], r.size.x / 2)
		i += 1
	for r in MapLayout.fence_rects():
		block(r, Color("4a3424"), Color("5a4230"), 8)

	trigger(Vector2(2448, 1916), "read", "Try the farmhouse door",
		{"text": "Boarded up from the inside. A note: 'Gone to my sister's. Demons can have the turnips.'"})
	# The crossroads (G4): the road from Barleyford meets the south road and the
	# hunters' trail. Osric's wagon lies where the demons tipped it.
	block(Rect2(2950, 1690, 40, 14), Color("3a2a1c"), Color("5a3c22"), 6)
	trigger(Vector2(2970, 1716), "read", "Search the wrecked wagon", {"text":
		"Osric's beer wagon on its side. ROACH is painted on the tailboard. The barrels are gone, the traces are cut, and there are claw marks on the boards. Drag marks lead east, up the hunters' trail."})

	# Wayside shrine where the hunters' trail leaves the road.
	block(Rect2(2963, 1595, 18, 18), Color("6a6a72"), Color("4a4a52"), 10)
	trigger(Vector2(2972, 1620), "read", "Read the wayside sign", {"text":
		"WEST: Barleyford.  EAST: Gallowport.\nScratched underneath: 'NORTH: hunters' trail. Shorter. Darker. Don't.'"})

	_build_homesteads()
	_build_farms()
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


## The farms between the towns: Osric's pasture and its animals, and the hay bales
## the demon war parties pillage (Horde.PARTIES). Homesteads are red blocks in the
## layout image.
const PASTURE := Rect2(2216, 2376, 248, 144)  # inside the fence (white in the layout)
const LIVESTOCK := [
	["osric_mule_bess", "Bess", "mule", Vector2(2300, 2420)],
	["osric_mule_2", "Mule", "mule", Vector2(2330, 2470)],
	["osric_cow_1", "Cow", "cow", Vector2(2380, 2410)],
	["osric_cow_2", "Cow", "cow", Vector2(2410, 2480)],
	["osric_sheep_1", "Sheep", "sheep", Vector2(2260, 2450)],
	["osric_sheep_2", "Sheep", "sheep", Vector2(2280, 2490)],
]
const LIVESTOCK_LOOK := {
	"mule": [Vector2(16, 11), Color("6a5644"), Color("7a6654"), ["Hee-haw!", "HAW!"]],
	"cow": [Vector2(18, 11), Color("4a3a30"), Color("5a4a40"), ["Moo!", "MOOO!"]],
	"sheep": [Vector2(12, 9), Color("d8d0c0"), Color("3a3430"), ["Baa!", "Meh-eh-eh!"]],
}


func _build_farms() -> void:
	trigger(PASTURE.position + Vector2(PASTURE.size.x + 20, 70), "read", "Read the pasture sign", {"text":
		"DRAY'S PASTURE. Mules, cows, sheep. Not for eating. That means YOU, Wendel."})
	for a in LIVESTOCK:
		var look: Array = LIVESTOCK_LOOK[a[2]]
		npc({"id": a[0], "display_name": a[1], "look": a[2], "position": a[3], "temper": "flee",
			"wander_radius": 40.0, "speed": 10.0, "chase_speed": 40.0, "max_hp": 25.0,
			"body_size": look[0], "body_color": look[1], "head_color": look[2],
			"flee_lines": look[3], "hurt_lines": look[3]})
	for id in Horde.PARTIES:
		for spot in Horde.PARTIES[id].spots:
			if spot.has("bale"):
				_bale(spot.pos + Vector2(0, -14), spot.bale)


## A hay bale. Demons pillage them; the player can punch them apart too.
func _bale(pos: Vector2, id: String) -> void:
	var b := Breakable.new()
	b.position = pos
	b.id = level_id + ":" + id
	b.texture = load("res://assets/world/farm/%s.png" % ("bale_round" if id.hash() % 2 == 0 else "bale_round_up"))
	b.size = Vector2(11, 8)
	b.max_hp = 30.0
	entities.add_child(b)


## The farm homesteads (red blocks west of Gallowport): Osric's style of house with
## its stable and yard (the abandoned farmhouse is a small cottage), and farm clutter
## around each yard. Fields get stooks and sheaves from the harvest.
const HOMESTEAD_W := 110.0
## [sprite, offset from the house's base centre, solid footprint (zero = walk over)]
const YARDS := [
	[["farm/bale_stack3", Vector2(-74, -2), Vector2(24, 8)], ["farm/sheaf_pitchfork", Vector2(-40, 34), Vector2.ZERO],
		["farm/crate_wheat", Vector2(50, 34), Vector2(14, 6)], ["farm/woodpile_tarp", Vector2(74, -4), Vector2(22, 8)],
		["farm/grain_sack", Vector2(30, 38), Vector2(10, 5)], ["farm/straw_pile", Vector2(-20, 44), Vector2.ZERO]],
	[["farm/stook", Vector2(-72, 6), Vector2(16, 6)], ["farm/sheaf_bench", Vector2(-44, 36), Vector2(18, 6)],
		["farm/crate_stack2", Vector2(70, -2), Vector2(14, 7)], ["farm/crate_pallet", Vector2(52, 38), Vector2(20, 7)],
		["farm/grain_basket", Vector2(-18, 42), Vector2(10, 5)], ["farm/bale_block", Vector2(-80, 30), Vector2(15, 6)]],
	[["farm/bale_stack2", Vector2(-70, -2), Vector2(15, 7)], ["farm/bale_block_long", Vector2(-52, 34), Vector2(18, 6)],
		["farm/crate_stack3", Vector2(72, 0), Vector2(20, 8)], ["farm/grain_pile", Vector2(34, 42), Vector2.ZERO],
		["farm/grain_sack", Vector2(50, 40), Vector2(10, 5)], ["farm/sheaf_pair", Vector2(-80, 32), Vector2.ZERO]],
	[["farm/woodpile_tarp", Vector2(-74, -4), Vector2(22, 8)], ["farm/stook", Vector2(74, 4), Vector2(16, 6)],
		["farm/crate_straw", Vector2(-46, 38), Vector2(14, 6)], ["farm/sheaf_loose", Vector2(40, 40), Vector2.ZERO],
		["farm/crate_small", Vector2(56, 34), Vector2(10, 5)], ["farm/straw_pile", Vector2(-14, 46), Vector2.ZERO]],
]
## The abandoned farmhouse (its note is in build()): the yard has gone to seed.
const ABANDONED := [["farm/crate_broken", Vector2(-50, 16), Vector2(14, 6)], ["farm/straw_pile", Vector2(44, 20), Vector2.ZERO],
	["farm/wheat_stubble", Vector2(-30, 40), Vector2.ZERO], ["farm/sheaf_lying3", Vector2(30, 36), Vector2.ZERO]]


func _build_homesteads() -> void:
	var n := 0
	for r in MapLayout.building_rects():
		if r.position.x >= 4800.0 or r.size.x < 44.0:
			continue  # Gallowport, and the small note blocks (shrine, wagon)
		var base := Vector2(r.get_center().x, r.end.y)
		_clear.append(Rect2(base - Vector2(95, 100), Vector2(190, 160)))
		if r.size.x > 56.0:  # the abandoned farmhouse
			art_building(COTTAGE, base, 80)
			for it in ABANDONED:
				art_prop(it[0], base + it[1], it[2])
			continue
		art_building(PORTER_HOUSE, base, HOMESTEAD_W, 0, "", {}, 0.7, 43.0 * HOMESTEAD_W / 170.0)
		for it in YARDS[n % YARDS.size()]:
			art_prop(it[0], base + it[1], it[2], 0.0, n % 2 == 1)
		n += 1
	_field_harvest()


## Stooks and sheaves standing on the fields, away from their edges.
## Crops planted in rows along the furrows of every field. Most fields are green and
## growing; the fields north of the road east of Barleyford stand ripe (Crops: they
## can be cut, and the harvest war party reaps them), and one of them is already cut,
## with stooks in rows and the bundles stacked by the road.
const CUT_FIELD := Vector2(2668, 1520)
const GROWING := [["wheat_sprout", "wheat_young"], ["wheat_young", "wheat_young", "wheat_sprout"],
	["wheat_young", "wheat_stalk"], ["wheat_sprout"]]


func _field_harvest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var n := 0
	_ripe_rows()
	for f in MapLayout.field_rects():
		if f.size.x < 64.0 or f.size.y < 48.0 or Crops.fields().has(f):
			continue
		var inner := f.grow(-6)
		if f.has_point(CUT_FIELD):
			_cut_field(inner, rng)
		else:
			var kinds: Array = GROWING[n % GROWING.size()]
			_plant_rows(inner, kinds, 10.0, 11.0, rng)
			n += 1


var _crop_items := {}  # clump id -> [CropRow, item index]


## The ripe wheat (Crops), one CropRow per row; cut clumps show as stubble.
func _ripe_rows() -> void:
	var rows := {}
	for c in Crops.clumps():
		var row: CropRow = rows.get(c.row)
		if row == null:
			row = CropRow.new()
			row.position = Vector2(0, c.pos.y)
			rows[c.row] = row
			entities.add_child(row)
		var name: String = "farm/wheat_stubble" if Crops.is_cut(c) else "farm/" + c.kind
		_crop_items[c.id] = [row, row.add(name, Vector2(c.pos.x, 0), c.flip)]


func _on_crop_cut(id: String, pos: Vector2, by_player: bool) -> void:
	var it: Array = _crop_items.get(id, [])
	if not it.is_empty():
		it[0].swap(it[1], "farm/wheat_stubble")
	if by_player:
		var w := Pickup.new()
		w.kind = "wheat"
		w.id = "village:" + id + "_bundle"
		w.position = pos + Vector2(0, 4)
		entities.add_child(w)


## Rows of crops, one y-sorted node per row (cheap to draw, and the player walks
## between the rows). `dx` is the spacing along a row, `dy` between rows.
func _plant_rows(r: Rect2, kinds: Array, dx: float, dy: float, rng: RandomNumberGenerator) -> void:
	var y := r.position.y + dy
	while y <= r.end.y:
		var row := CropRow.new()
		row.position = Vector2(0, y)
		var x := r.position.x + rng.randf() * dx
		while x <= r.end.x:
			var p := Vector2(x + rng.randf_range(-1.5, 1.5), rng.randf_range(-1.0, 1.0))
			if MapLayout.terrain_at(p + Vector2(0, y)) == MapLayout.FIELD and rng.randf() > 0.06:
				row.add("farm/" + kinds[rng.randi() % kinds.size()], p, rng.randf() < 0.5)
			x += dx
		entities.add_child(row)
		y += dy


## A cut field: stubble rows, stooks standing in lines, a few lying sheaves, and the
## bundles carried to the road edge (the field's bottom edge, along the farm road).
func _cut_field(r: Rect2, rng: RandomNumberGenerator) -> void:
	_plant_rows(r, ["wheat_stubble"], 24.0, 14.0, rng)
	for gy in range(int(r.position.y) + 26, int(r.end.y) - 20, 38):
		for gx in range(int(r.position.x) + 20, int(r.end.x) - 12, 34):
			if rng.randf() < 0.8:
				art_prop("farm/stook", Vector2(gx + rng.randf_range(-3, 3), gy), Vector2(0.6, 0.2), 0.0, rng.randf() < 0.5)
			elif rng.randf() < 0.6:
				art_prop("farm/sheaf_lying" + ["", "2", "3"][rng.randi() % 3], Vector2(gx, gy), Vector2.ZERO, 0.0, rng.randf() < 0.5)
	var edge := Vector2(r.position.x + r.size.x * 0.25, r.end.y + 24)
	for it in [["farm/sheaf_pair", Vector2(0, 0)], ["farm/sheaf", Vector2(15, -2)], ["farm/sheaf_pair", Vector2(30, 1)],
			["farm/bale_block", Vector2(50, 0)], ["farm/grain_sack", Vector2(66, 2)], ["farm/sheaf", Vector2(80, 0)],
			["farm/crate_wheat", Vector2(96, 1)], ["farm/sheaf_lying", Vector2(116, 3)]]:
		art_prop(it[0], edge + it[1], Vector2(0.7, 0.2) if not it[0].contains("lying") else Vector2.ZERO)


## One row of crops, drawn by a single node: [texture, rect] pairs relative to the row.
class CropRow extends Node2D:
	var _items: Array = []

	## Adds a plant with its base at p (relative to the row). Returns its index.
	func add(name: String, p: Vector2, flip: bool) -> int:
		_items.append([null, Rect2(), p, flip])
		swap(_items.size() - 1, name)
		return _items.size() - 1

	## Changes the plant at index i (ripe wheat to stubble when cut).
	func swap(i: int, name: String) -> void:
		var tex: Texture2D = load("res://assets/world/%s.png" % name)
		var p: Vector2 = _items[i][2]
		var w: float = Level.PROP_WIDTH.get(name, tex.get_width() / Level.ART_PX)
		var h := tex.get_height() * w / tex.get_width()
		var rect := Rect2(p.x - w / 2.0, p.y - h, w, h)
		if _items[i][3]:
			rect = Rect2(rect.end.x, rect.position.y, -w, h)
		_items[i][0] = tex
		_items[i][1] = rect
		queue_redraw()

	func _draw() -> void:
		for it in _items:
			draw_texture_rect(it[0], it[1], false)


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
		tree(p, "tree_dead")


## Scatters trees by the layout: dense in forest and black tree blocks, sparse on
## grass, none near roads, fields, water, towns, buildings or yellow zones.
## What grows follows the altitude (MapLayout.altitude: distance from the sea):
## bushes, crooked pines and flowers by the shore and farms, thick fir forest in the
## middle, then thinner, taller and darker firs, snow and dead wood up by the portal.
## Grass and flowers go on a flat layer under everything (no y-sorting, no collision).
func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for gx in range(0, int(size.x), 44):
		for gy in range(0, int(size.y), 40):
			var p := Vector2(gx + rng.randf() * 30.0, gy + rng.randf() * 30.0)
			var alt := MapLayout.altitude(p)
			var density := (0.7 if alt < 0.25 else 1.0 if alt < 0.55 else 0.85 if alt < 0.8 else 0.55) * 0.55  # trees are drawn 2x
			if rng.randf() < MapLayout.tree_chance(p) * density and not _no_trees(p):
				tree(p, _tree_kind(p, alt, rng))
	var flat := Node2D.new()
	add_child(flat)
	move_child(flat, entities.get_index())
	for gx in range(0, int(size.x), 36):
		for gy in range(0, int(size.y), 36):
			var p := Vector2(gx + rng.randf() * 30.0, gy + rng.randf() * 30.0)
			if MapLayout.tree_chance(p) <= 0.0 or _no_trees(p):
				continue
			var alt := MapLayout.altitude(p)
			if rng.randf() < (0.16 if alt < 0.35 else 0.09 if alt < 0.75 else 0.05):
				var s := Sprite2D.new()
				s.texture = load("res://assets/world/plants/%s.png" % _plant_kind(alt, rng))
				s.scale = Vector2.ONE / ART_PX
				s.offset = Vector2(0, -s.texture.get_height() / 2.0)
				s.flip_h = rng.randf() < 0.5
				s.position = p
				flat.add_child(s)


const LOW_TREES := ["bush_round", "bush_leafy", "bush_dense", "bush_flower", "bush_flower", "bush_moss",
	"pine_crooked", "pine_crooked", "bush_leafy", "fir_small", "fir_sapling"]
const MID_TREES := ["fir_full", "fir_full2", "fir_wide", "fir_mid", "fir_tall2", "fir_group", "fir_small2",
	"fir_full", "fir_wide", "bush_dense", "bush_moss", "pine_crooked"]
const HIGH_TREES := ["fir_tall", "fir_tall2", "fir_dark", "fir_dark", "fir_small2", "fir_sapling", "fir_full2",
	"fir_fallen", "tree_dead"]
const PEAK_TREES := ["fir_snow", "fir_snow", "fir_dark", "fir_tall", "tree_dead", "fir_sapling", "fir_fallen"]


func _tree_kind(p: Vector2, alt: float, rng: RandomNumberGenerator) -> String:
	if p.distance_to(Horde.PORTAL) < 600.0 and rng.randf() < 0.6:
		return "tree_dead"  # the portal blights the wood around it
	var pool: Array = LOW_TREES if alt < 0.3 else MID_TREES if alt < 0.62 else HIGH_TREES if alt < 0.85 else PEAK_TREES
	if alt < 0.3 and rng.randf() < 0.15:
		pool = MID_TREES  # some firs down by the shore too
	return pool[rng.randi() % pool.size()]


func _plant_kind(alt: float, rng: RandomNumberGenerator) -> String:
	var low := ["flowers_white", "flowers_yellow", "flowers_blue", "dandelions", "flowers_clover", "grass_tuft",
		"grass_lush", "grass_reeds"]
	var mid := ["fern", "fern", "grass_tall", "grass_tuft", "mushrooms", "grass_lush", "flowers_white"]
	var high := ["grass_dry", "grass_dry", "grass_tuft", "mushrooms", "fern"]
	var pool: Array = low if alt < 0.35 else mid if alt < 0.75 else high
	return pool[rng.randi() % pool.size()]


## Spots kept clear of random trees (painted homesteads and their yards).
var _clear: Array[Rect2] = []


func _no_trees(p: Vector2) -> bool:
	for r in _clear:
		if r.has_point(p):
			return true
	return false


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
	Horde.bale_taken.connect(_on_bale_taken)
	Horde.crop_cut.connect(_on_crop_cut)
	Horde.party_cleared.connect(_on_party_cleared)
	for rec in Horde.records.values():
		_on_spawned(rec)


func _exit_tree() -> void:
	Horde.spawned.disconnect(_on_spawned)
	Horde.removed.disconnect(_on_removed)
	Horde.bale_taken.disconnect(_on_bale_taken)
	Horde.crop_cut.disconnect(_on_crop_cut)
	Horde.party_cleared.disconnect(_on_party_cleared)


func _on_spawned(rec: Dictionary) -> void:
	entities.add_child(Demon.new().setup(rec))


func _on_removed(id: String) -> void:
	for n in entities.get_children():
		if n is Demon and n.id == id and not n.is_queued_for_deletion():
			n.queue_free()


func _on_bale_taken(bale_id: String) -> void:
	for n in entities.get_children():
		if n is Breakable and n.id == bale_id and not n.is_queued_for_deletion():
			n.queue_free()


## The pasture party is beaten: tell the player if they are there to see it.
func _on_party_cleared(party: String) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if party == "pasture" and player and player.global_position.distance_to(PASTURE.get_center()) < 600.0:
		get_tree().call_group("dialogue_ui", "message",
			"The last demon is gone from Dray's pasture. A mule noses at your pocket, looking for an apple. Osric will want to hear about this.")
