class_name Hazard
extends Node2D
## A telegraphed area attack: a ring grows for `delay` seconds, then bursts and
## hurts the player if they are still inside. Used by the devils (fire, slams,
## tail sweeps). Add it under the level, before the entities, so it draws on the ground.

var radius := 16.0
var delay := 0.9
var damage := 14.0
var color := Color(1.0, 0.35, 0.1)
var source: Node2D  # who gets the blame (the devil), for the endings

var _t := 0.0
var _burst := false


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _burst and _t >= delay:
		_burst = true
		var player := get_tree().get_first_node_in_group("player") as Player
		if player and not player.dead and player.global_position.distance_to(global_position) <= radius + 3.0:
			player.take_hit(damage, source if is_instance_valid(source) else self)
	if _t >= delay + 0.25:
		queue_free()


func _draw() -> void:
	if _burst:
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.85, 0.4, 0.8))
		return
	var k := clampf(_t / delay, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius * k, Color(color, 0.35))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(color, 0.9), 1.0)
