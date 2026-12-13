extends Control
## Health and stamina bars plus a hint for whatever the player can use.
## There is deliberately no clock: the time of day shows only through lighting.

var player: Player
var _hint: Label


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, 252)
	_hint.size = Vector2(480, 14)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(_hint)


func _process(_delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	var target := player.nearest_interactable() if not (player.dead or get_tree().paused) else null
	if target == null:
		_hint.text = ""
	elif target is Npc:
		_hint.text = "[E] Talk to %s" % target.display_name
	else:
		_hint.text = "[E] %s" % target.hint()
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	_bar(Vector2(6, 6), 70, 5, player.hp / player.max_hp, Color("b83a3a"))
	_bar(Vector2(6, 13), 70, 4, player.stamina / player.max_stamina, Color("6aa84a"))


func _bar(pos: Vector2, width: float, height: float, ratio: float, color: Color) -> void:
	draw_rect(Rect2(pos - Vector2.ONE, Vector2(width + 2, height + 2)), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(pos, Vector2(width * clampf(ratio, 0.0, 1.0), height)), color)
	draw_rect(Rect2(pos, Vector2(width * clampf(ratio, 0.0, 1.0), 1)), color.lightened(0.3))
