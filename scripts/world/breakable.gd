class_name Breakable
extends StaticBody2D
## A crate or barrel that breaks after a few punches and may drop food.
## Broken objects stay broken until the next day (GameState.broken_objects).

var id := ""
var max_hp := 20.0
var size := Vector2(14, 12)
var color := Color("8a6a3e")
var drop := ""  # pickup kind dropped when broken, e.g. "bread"
## Painted art (bottom centre on the origin), drawn `art_width` units wide
## (0 = a little wider than the footprint); null = placeholder box.
var texture: Texture2D
var art_width := 0.0

var _hp := 0.0
var _shake := 0.0


func _ready() -> void:
	if GameState.broken_objects.has(id):
		queue_free()
		return
	_hp = max_hp
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(size.x, size.y * 0.6)
	shape.shape = rect
	shape.position = Vector2(0, -size.y * 0.3)
	add_child(shape)


func take_hit(damage: float, _from: Node2D) -> void:
	_hp -= damage
	_shake = 0.15
	if _hp > 0.0:
		return
	GameState.broken_objects[id] = true
	if drop != "":
		var pickup := Pickup.new()
		pickup.id = id + "_drop"
		pickup.kind = drop
		pickup.position = position
		get_parent().add_child(pickup)
	queue_free()


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake -= delta
		queue_redraw()


func _draw() -> void:
	var off := Vector2(randf_range(-1, 1), 0) if _shake > 0.0 else Vector2.ZERO
	if texture:
		var w := art_width if art_width > 0.0 else size.x * 1.25
		var ts := texture.get_size() * w / texture.get_width()
		draw_texture_rect(texture, Rect2(Vector2(-ts.x / 2, -ts.y) + off, ts), false)
		return
	var r := Rect2(Vector2(-size.x / 2, -size.y) + off, size)
	draw_rect(r, color)
	draw_rect(r, color.darkened(0.45), false, 1.0)
	draw_line(r.position + Vector2(0, size.y / 2), r.position + Vector2(size.x, size.y / 2), color.darkened(0.3))
