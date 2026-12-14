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
	s.scale = Vector2.ONE / ART_PX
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


func tree(pos: Vector2, color := Color("3c5a32")) -> void:
	block(Rect2(pos - Vector2(8, 16), Vector2(16, 16)), color, color, 0.0, "tree")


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
	if barrel:
		b.size = Vector2(12, 14)
		b.color = Color("6e4a2a")
	entities.add_child(b)


func pickup(pos: Vector2, kind: String, id: String) -> void:
	var p := Pickup.new()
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
