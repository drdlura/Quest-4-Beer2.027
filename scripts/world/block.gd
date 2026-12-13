class_name Block
extends StaticBody2D
## Solid placeholder scenery: buildings, walls, counters, tables, trees.
## The origin sits on the bottom edge of the footprint so it y-sorts with actors.
## The footprint (size) is what collides; `height` is drawn above it as a front face.

var size := Vector2(16, 16)
var height := 0.0
var color := Color("555555")     # front face
var top_color := Color("777777")  # top / roof
var style := "box"               # "box", "building", "tree", "invisible"
var door_x := -1.0               # building: door position from the left edge, -1 = none
var windows := true


func _ready() -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	shape.position = Vector2(size.x / 2, -size.y / 2)
	if style == "tree":  # only the trunk blocks
		rect.size = Vector2(8, 6)
		shape.position = Vector2(size.x / 2, -3)
	add_child(shape)


func _draw() -> void:
	match style:
		"invisible":
			return
		"tree":
			var c := Vector2(size.x / 2, -size.y)
			draw_rect(Rect2(size.x / 2 - 3, -10, 6, 10), Color("4a3424"))
			draw_circle(c + Vector2(0, -2), size.x / 2 + 2, top_color.darkened(0.3))
			draw_circle(c + Vector2(-2, -5), size.x / 2 - 1, top_color)
			return
	var top := Rect2(0, -size.y - height, size.x, size.y)
	var front := Rect2(0, -height, size.x, height)
	draw_rect(top, top_color)
	if height > 0.0:
		draw_rect(front, color)
		draw_line(front.position, front.position + Vector2(size.x, 0), color.darkened(0.4))
	if style == "building":
		# Roof ridge and shingle lines.
		draw_rect(Rect2(0, top.position.y + top.size.y / 2 - 1, size.x, 2), top_color.darkened(0.35))
		for y in range(int(top.position.y) + 4, int(top.end.y), 6):
			draw_line(Vector2(2, y), Vector2(size.x - 2, y), top_color.darkened(0.15))
		if windows:
			for x in range(10, int(size.x) - 10, 28):
				if door_x < 0.0 or absf(x + 4 - door_x) > 14.0:
					draw_rect(Rect2(x, -height + 5, 8, 7), Color("2a2a3a"))
					draw_rect(Rect2(x, -height + 5, 8, 7), Color("e0b060", 0.35))
		if door_x >= 0.0:
			draw_rect(Rect2(door_x - 6, -14, 12, 14), Color("3a2414"))
			draw_rect(Rect2(door_x + 2, -8, 2, 2), Color("c8a040"))
	draw_rect(Rect2(0, -size.y - height, size.x, size.y + height), Color(0, 0, 0, 0.5), false, 1.0)
