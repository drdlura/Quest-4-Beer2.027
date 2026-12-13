class_name Prop
extends Node2D
## Animated placeholder scenery that does not block: fires, the portal, stockpiles.

var style := "fire"  # "fire", "portal", "stockpile"
var closed := false  # portal only
var town := ""  # stockpile only: shrinks as raiders take supplies


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	match style:
		"fire":
			var f := sin(t * 13.0 + position.x) * 1.5
			draw_circle(Vector2(0, -4), 5.0 + f * 0.5, Color(0.9, 0.3, 0.05, 0.85))
			draw_circle(Vector2(0, -6 - f), 3.0, Color(1.0, 0.75, 0.2, 0.9))
			draw_rect(Rect2(-5, -1, 10, 2), Color("2a2018"))
		"portal":
			var ring := Color("5a5a60") if closed else Color("9a40d0")
			for i in 4:
				var r := 30.0 - i * 6.0
				var wob := 0.0 if closed else sin(t * 3.0 + i) * 2.0
				draw_set_transform(Vector2(0, -20), 0.0, Vector2(1.0, 0.55))
				draw_arc(Vector2.ZERO, r + wob, 0.0, TAU, 32, ring.lightened(i * 0.12), 2.0)
			draw_set_transform(Vector2.ZERO)
			if not closed:
				draw_set_transform(Vector2(0, -20), t, Vector2(1.0, 1.0))
				draw_rect(Rect2(-3, -3, 6, 6), Color("e0a0ff"))
				draw_set_transform(Vector2.ZERO)
		"stockpile":
			var left: int = ceili(Horde.supplies.get(town, 0) / 6.0)
			for p in [Vector2(-10, 0), Vector2(0, 0), Vector2(10, 0), Vector2(-5, -7), Vector2(5, -7)].slice(0, left):
				draw_circle(p + Vector2(0, -4), 5.0, Color("a08458"))
				draw_arc(p + Vector2(0, -4), 5.0, 0.0, TAU, 12, Color("6a5438"), 1.0)
