extends Control
## Health and stamina bars plus a hint for whatever the player can use.
## In the finished game the time of day shows only through lighting. For playtesting,
## a debug overlay (day, time, HP, stamina, fatigue multiplier, soul points) sits in the top-right corner: F3 toggles it,
## and SHOW_CLOCK sets whether it starts on. Colors come from UiSkin.

## Turn off for release builds.
const SHOW_CLOCK := true

var player: Player
var _hint: Label
var _clock: Label
var _hp_trail := 1.0
var _st_trail := 1.0
var _toast := ""
var _toast_time := 0.0


func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_to_group("hud")
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(0, 252)
	_hint.size = Vector2(480, 14)
	_hint.add_theme_color_override("font_color", UiSkin.TEXT)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(_hint)
	_clock = Label.new()
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.position = Vector2(300, 3)
	_clock.size = Vector2(176, 36)
	_clock.add_theme_font_size_override("font_size", 8)
	_clock.add_theme_color_override("font_color", UiSkin.TEXT)
	_clock.add_theme_constant_override("outline_size", 3)
	_clock.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_clock.visible = SHOW_CLOCK
	add_child(_clock)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.keycode == KEY_F3:
		_clock.visible = not _clock.visible


## Playtest numbers that are hidden in the real game (same F3 toggle as the clock):
## "HP 100/100  ST 150/150" and "Fatigue x1.0  Souls 0".
static func stats_text(p: Player) -> String:
	return "HP %d/%d  ST %d/%d\nFatigue x%.1f  Souls %d" % [ceili(p.hp), int(p.max_hp), int(p.stamina),
		int(p.max_stamina), p.fatigue_multiplier(), GameState.soul_points]


## "Day 1  09:41  Morning"
static func clock_text() -> String:
	var h := GameState.clock_hour()
	var phase: String = ["Morning", "Day", "Evening", "Night"][GameState.phase()]
	return "Day %d  %02d:%02d  %s" % [GameState.day, int(h), int(fmod(h, 1.0) * 60.0), phase]


func _process(delta: float) -> void:
	if player == null or not player.is_inside_tree():
		return
	if _clock.visible:
		_clock.text = clock_text() + "\n" + stats_text(player)
	var target := player.nearest_interactable() if not (player.dead or get_tree().paused) else null
	_toast_time -= delta
	if _toast_time > 0.0:
		_hint.text = _toast
	elif target == null:
		_hint.text = ""
	elif target is Npc:
		_hint.text = "[E] Talk to %s" % target.display_name
	else:
		_hint.text = "[E] %s" % target.hint()
	# The amber trail behind each bar shows what was just lost, then drains away.
	_hp_trail = _follow(_hp_trail, player.hp / player.max_hp, delta)
	_st_trail = _follow(_st_trail, player.stamina / player.max_stamina, delta)
	queue_redraw()


## Shows a short note in the hint line for a moment ("Took the bread.").
func toast(text: String) -> void:
	_toast = text
	_toast_time = 1.6


func _follow(trail: float, value: float, delta: float) -> float:
	return value if value >= trail else move_toward(trail, value, delta * 0.5)


func _draw() -> void:
	if player == null:
		return
	var hp_ratio := player.hp / player.max_hp
	var hp_color := UiSkin.BLOOD
	if hp_ratio < 0.25:  # low health throbs
		hp_color = hp_color.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)))
	_heart(Vector2(5, 5))
	UiSkin.draw_bar(self, Rect2(16, 6, 72, 5), hp_ratio, _hp_trail, hp_color)
	_boot(Vector2(6, 15))
	UiSkin.draw_bar(self, Rect2(16, 16, 56, 3), player.stamina / player.max_stamina, _st_trail, UiSkin.STAMINA)


## 8x7 pixel heart.
func _heart(at: Vector2) -> void:
	var rows := ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
	_pixels(at, rows, UiSkin.BLOOD, UiSkin.FRAME_DARK)


## 7x6 pixel boot for stamina.
func _boot(at: Vector2) -> void:
	var rows := ["01110", "01110", "01110", "011111", "111111"]
	_pixels(at, rows, UiSkin.STAMINA, UiSkin.FRAME_DARK)


func _pixels(at: Vector2, rows: Array, color: Color, outline: Color) -> void:
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "1":
				draw_rect(Rect2(at + Vector2(x, y) + Vector2(1, 1), Vector2.ONE), outline)
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "1":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), color if y > 0 else color.lightened(0.3))
