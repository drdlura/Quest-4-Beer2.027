class_name Level
extends Node2D
## Base for an area: the overworld or a building interior. Subclasses build their
## content in build() with the helpers below (placeholder art for the slice).

var level_id := ""
var size := Vector2(480, 270)
var outdoor := true
var spawns := {}  # name -> Vector2
var entities: Node2D  # y-sorted: actors, props, buildings
## Added to every position the helpers below place, so a level's layout can be
## built in local coordinates and dropped anywhere (Barleyford inside the overworld).
var origin := Vector2.ZERO
## Painted art is made at this many pixels per world unit (1080p = 4 x 270).
const ART_PX := 4.0
## Pixels of painted art per world unit in this level. Interiors are painted at twice
## the outdoor scale, so they use 8 and a 2x camera zoom: the room fills the screen
## while the player keeps their size relative to the furniture.
var art_px := ART_PX
var zoom := 1.0

## How wide each sliced prop is drawn, in world units, so props keep a true size next
## to the player (16 units tall, about 1.75 m) whatever size the generator drew them.
## Props not listed keep the size they were sliced at.
const PROP_WIDTH := {
	# Inn furniture and tableware.
	"interior/table_long": 26.0, "interior/table_long2": 26.0, "interior/table_small": 13.0,
	"interior/bench": 22.0, "interior/bench2": 17.0, "interior/stool_low": 6.5, "interior/stool_small": 6.0,
	"interior/stool_tall": 7.0, "interior/chair": 7.5, "interior/settle_corner": 18.0,
	"interior/barrel_big": 11.0, "interior/barrel": 10.0, "interior/barrel_small": 8.5, "interior/keg_tap": 13.0,
	"interior/keg_tap2": 12.0, "interior/barrel_stack": 19.0, "interior/tub": 10.0, "interior/bucket": 6.0,
	"interior/keg_iron": 9.0, "interior/counter": 26.0, "interior/counter_corner": 16.0, "interior/counter_end": 16.0,
	"interior/mug_rack": 15.0, "interior/shelf_bottles": 15.0, "interior/shelf_small": 12.0, "interior/crate": 8.0,
	"interior/bread_basket": 6.0, "interior/bowls_plates": 8.0, "interior/logs": 11.0, "interior/kindling": 10.0,
	"interior/log": 9.0, "interior/firewood": 10.0, "interior/andiron": 9.0, "interior/spit": 18.0,
	"interior/cauldron": 9.0, "interior/fire_tools": 6.0, "interior/utensil_rack": 10.0, "interior/embers": 8.0,
	"interior/tankard": 3.0, "interior/tankard_pewter": 3.0, "interior/jug": 3.5, "interior/pitcher": 3.5,
	"interior/bottle": 1.8, "interior/candle": 2.5, "interior/candlestick": 2.5, "interior/lantern": 3.5,
	"interior/candelabra": 5.0, "interior/bread_plate": 5.0, "interior/rug": 22.0, "interior/cloth": 7.0,
	# Farm clutter: bales about 1.2 m, sheaves knee to chest high, crates 0.6-1 m.
	"farm/bale_block": 11.0, "farm/bale_block_long": 14.0, "farm/bale_round": 13.0, "farm/bale_round_up": 12.0,
	"farm/bale_stack2": 11.0, "farm/bale_stack3": 17.0, "farm/straw_pile": 15.0, "farm/sheaf": 6.5,
	"farm/sheaf_pair": 9.5, "farm/sheaf_lying": 11.0, "farm/sheaf_lying2": 12.0, "farm/sheaf_lying3": 11.0,
	"farm/stook": 13.0, "farm/woodpile_tarp": 17.0, "farm/wheat_sprout": 3.5, "farm/wheat_young": 5.0,
	"farm/wheat_stalk": 4.0, "farm/wheat_patch": 13.0, "farm/wheat_patch_full": 14.0, "farm/wheat_flattened": 15.0,
	"farm/wheat_stubble": 14.0, "farm/sheaf_loose": 11.0, "farm/sheaf_loose2": 11.0, "farm/sheaf_pitchfork": 12.0,
	"farm/sheaf_bench": 13.0, "farm/grain_pile": 12.0, "farm/grain_sack": 7.0, "farm/grain_basket": 7.5,
	"farm/crate_small": 8.0, "farm/crate_big": 11.0, "farm/crate_stack2": 10.0, "farm/crate_straw": 10.0,
	"farm/crate_wheat": 10.0, "farm/crate_broken": 11.0, "farm/crate_stack3": 14.0, "farm/crate_pallet": 14.0,
}


## The world-unit width of a sliced prop (see PROP_WIDTH).
func prop_width(name: String) -> float:
	if PROP_WIDTH.has(name):
		return PROP_WIDTH[name]
	return load("res://assets/world/%s.png" % name).get_width() / art_px

var _ground: Array = []  # [Rect2, Color]


func _init() -> void:
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	build()
	_add_bounds()
	for d in GameState.corpses:  # bodies stay where they fell
		if d.get("level", "") == level_id:
			entities.add_child(Corpse.make(d))


func build() -> void:
	pass


func _draw() -> void:
	for g in _ground:
		draw_rect(g[0], g[1])


func ground(rect: Rect2, color: Color) -> void:
	_ground.append([Rect2(rect.position + origin, rect.size), color])


## Scatters small darker specks over a rect, so big flat areas read as texture.
func speckle(rect: Rect2, color: Color, count: int, seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var p := origin + rect.position + Vector2(rng.randf() * rect.size.x, rng.randf() * rect.size.y)
		_ground.append([Rect2(p.floor(), Vector2(2, 1)), color])


func block(rect: Rect2, color: Color, top: Color, height := 0.0, style := "box") -> Block:
	var b := Block.new()
	b.position = origin + Vector2(rect.position.x, rect.end.y)
	b.size = rect.size
	b.height = height
	b.color = color
	b.top_color = top
	b.style = style
	entities.add_child(b)
	return b


## A building seen from the front. The door trigger sits just below the front wall.
func building(rect: Rect2, wall: Color, roof: Color, door_x := -1.0, door_label := "", door_data := {}) -> Block:
	var b := block(rect, wall, roof, 22.0, "building")
	b.door_x = door_x
	if door_x >= 0.0 and door_label != "":
		trigger(Vector2(rect.position.x + door_x, rect.end.y + 6), "door", door_label, door_data)
	return b


## Painted ground: a texture drawn at 4 px per world unit, under everything else.
func art_ground(path: String, pos := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.scale = Vector2.ONE / art_px
	s.position = origin + pos
	add_child(s)
	move_child(s, 0)
	return s


## A painted building or object. `base` is the bottom centre of the art, where it
## meets the ground (it y-sorts from there). The solid footprint covers the bottom
## `solid` share of its height, so the player can pass behind the top of the roof.
## The texture is drawn `width` world units wide. `below` is how much of the art
## (a yard, a fence) hangs below the base: it is drawn but never solid.
func art_building(path: String, base: Vector2, width: float, door_dx := 0.0, door_label := "",
		door_data := {}, solid := 0.7, below := 0.0) -> Node2D:
	var tex: Texture2D = load(path)
	var k := width / tex.get_width()
	var h := tex.get_height() * k
	var n := Node2D.new()
	n.position = origin + base
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.scale = Vector2(k, k)
	s.position = Vector2(-width / 2.0, below - h)
	n.add_child(s)
	entities.add_child(n)
	var above := h - below
	wall(Rect2(base.x - width * 0.46, base.y - above * solid, width * 0.92, above * solid - 2.0))
	if door_label != "":
		trigger(base + Vector2(door_dx, 6), "door", door_label, door_data)
	return n


## A painted prop from a sliced sprite sheet (assets/world/<sheet>/<name>.png), drawn
## with its bottom centre on `pos` and y-sorted from there. `solid` is the size of a
## blocking footprint at its base (zero = walk-through decoration), given as a share
## of the drawn width and height when both are at most 1 (Vector2(0.9, 0.3)).
## `width` resizes it (world units, 0 = its PROP_WIDTH).
func art_prop(name: String, pos: Vector2, solid := Vector2.ZERO, width := 0.0, flip := false) -> Node2D:
	var tex: Texture2D = load("res://assets/world/%s.png" % name)
	var k := (width if width > 0.0 else prop_width(name)) / tex.get_width()
	if solid != Vector2.ZERO and solid.x <= 1.0 and solid.y <= 1.0:
		solid = Vector2(solid.x * tex.get_width() * k, maxf(solid.y * tex.get_height() * k, 3.0))
	var n: Node2D
	if solid != Vector2.ZERO:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = solid
		shape.shape = rect
		shape.position = Vector2(0, -solid.y / 2)
		body.add_child(shape)
		n = body
	else:
		n = Node2D.new()
	n.position = origin + pos
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.flip_h = flip
	s.scale = Vector2(k, k)
	s.position = Vector2(-tex.get_width() * k / 2.0, -tex.get_height() * k)
	n.add_child(s)
	entities.add_child(n)
	return n


## Painted trees and bushes (plants sheet) with the blocking part at the trunk.
const TREE_SOLID := {"fir_group": Vector2(26, 6), "fir_fallen": Vector2(30, 8), "pine_crooked": Vector2(10, 6),
	"bush_round": Vector2(10, 5), "bush_leafy": Vector2(14, 5), "bush_dense": Vector2(13, 5),
	"bush_flower": Vector2(13, 5), "bush_thorn": Vector2(14, 5), "bush_moss": Vector2(14, 5)}


func tree(pos: Vector2, kind := "fir_full") -> void:
	art_prop("plants/" + kind, pos, TREE_SOLID.get(kind, Vector2(8, 6)), 0.0, int(pos.x) % 2 == 0)


func wall(rect: Rect2) -> void:
	block(rect, Color.BLACK, Color.BLACK, 0.0, "invisible")


func trigger(pos: Vector2, action: String, label: String, data := {}) -> Trigger:
	var t := Trigger.new()
	t.position = origin + pos
	t.action = action
	t.label = label
	t.data = data
	entities.add_child(t)
	return t


func crate(pos: Vector2, id: String, drop := "", barrel := false) -> void:
	var b := Breakable.new()
	b.position = origin + pos
	b.id = level_id + ":" + id
	b.drop = drop
	b.size = Vector2(9, 8)
	b.texture = load("res://assets/world/farm/crate_small.png")
	if barrel:
		b.size = Vector2(9, 10)
		b.texture = load("res://assets/world/interior/barrel_small.png")
	entities.add_child(b)


func pickup(pos: Vector2, kind: String, id: String, lift := 0.0) -> void:
	var p := Pickup.new()
	p.lift = lift
	p.position = origin + pos
	p.kind = kind
	p.id = level_id + ":" + id
	entities.add_child(p)


func npc(props: Dictionary) -> Npc:
	var n := Npc.new()
	for key in props:
		n.set(key, props[key])
	n.position += origin
	entities.add_child(n)
	return n


func _add_bounds() -> void:
	origin = Vector2.ZERO
	wall(Rect2(-16, -16, size.x + 32, 16))
	wall(Rect2(-16, size.y, size.x + 32, 16))
	wall(Rect2(-16, 0, 16, size.y))
	wall(Rect2(size.x, 0, 16, size.y))
