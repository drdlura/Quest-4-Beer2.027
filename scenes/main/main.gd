extends Node2D
## Runs the game: title screen, loading areas, the player, camera, day/night tint,
## HUD, dialogue, sleeping, blacking out, saving and the pause screen.
## Everything is built in code with placeholder art for the vertical slice.

const LEVELS := {
	"village": preload("res://scripts/levels/village.gd"),
	"tavern": preload("res://scripts/levels/tavern.gd"),
	"home": preload("res://scripts/levels/home.gd"),
}
const FONT := preload("res://assets/fonts/PixelifySans.ttf")
const VIEW := Vector2(480, 270)

var level: Level
var player: Player
var _world: Node2D
var _tint: CanvasModulate
var _camera: Camera2D
var _hud: Control
var _dialogue: Control
var _fade: ColorRect
var _screen: Label  # title, pause and day cards
var _busy := false  # true during fades
var _state := "title"  # "title", "play", "paused"


func _ready() -> void:
	add_to_group("main")
	process_mode = Node.PROCESS_MODE_ALWAYS
	_world = Node2D.new()
	_world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_world)
	_tint = CanvasModulate.new()
	_world.add_child(_tint)

	player = Player.new()
	player.died.connect(_on_player_died)
	_camera = Camera2D.new()
	player.add_child(_camera)

	var ui := CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Theme.new()
	root.theme.default_font = FONT
	root.theme.default_font_size = 10
	ui.add_child(root)
	_hud = preload("res://scripts/ui/hud.gd").new()
	_hud.player = player
	root.add_child(_hud)
	_dialogue = preload("res://scripts/ui/dialogue_box.gd").new()
	root.add_child(_dialogue)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.size = VIEW
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)
	_screen = Label.new()
	_screen.size = VIEW
	_screen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_screen.add_theme_constant_override("line_spacing", 2)
	root.add_child(_screen)

	GameState.day_started.connect(_on_day_started)
	_show_title()


func _process(_delta: float) -> void:
	if level:
		var hour := GameState.clock_hour()
		_tint.color = Daylight.outdoor_tint(hour) if level.outdoor else Daylight.indoor_tint(hour)


# --- Title, pause -------------------------------------------------------------

func _show_title() -> void:
	_state = "title"
	get_tree().paused = true
	_fade.modulate.a = 1.0
	var text := "QUEST FOR BEER 2.027\n\n[Enter] New game"
	if SaveManager.has_save():
		text += "\n[C] Continue"
	text += "\n\n\nMove: WASD / arrows    Run: Shift    Punch: J\nUse / talk: E or Space    Pause: Esc"
	_screen.text = text


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or _busy:
		return
	match _state:
		"title":
			if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_start(false)
			elif event.keycode == KEY_C and SaveManager.has_save():
				_start(true)
		"play":
			if event.is_action("pause") and not _dialogue.is_open():
				_pause(true)
		"paused":
			if event.is_action("pause"):
				_pause(false)
			elif event.keycode == KEY_S:
				_save()
				_screen.text = _pause_text() + "\n\nSaved."
			elif event.keycode == KEY_L and SaveManager.has_save():
				_pause(false)
				_start(true)
			elif event.keycode == KEY_Q:
				get_tree().quit()


func _pause(on: bool) -> void:
	_state = "paused" if on else "play"
	get_tree().paused = on
	_fade.modulate.a = 0.75 if on else 0.0
	_screen.text = _pause_text() if on else ""


func _pause_text() -> String:
	var items := GameState.carried_items()
	var carrying := ("Carrying: %s\n\n" % ", ".join(items)) if items else ""
	return "PAUSED\n\n%s\n\n%s[Esc] Resume   [S] Save   [L] Load   [Q] Quit" % [objective(), carrying]


## The current main-quest goal, from story flags.
func objective() -> String:
	if GameState.has_flag("met_distributor"):
		return "Osric won't drive the East Road until the demon rumors are dealt with. (The road opens in a later build.)"
	if GameState.has_flag("knows_distributor"):
		return "Find Osric Dray, the distributor. His yard is southeast of the square."
	if GameState.has_flag("heard_rumor"):
		return "Ask Hilda the barkeep where the beer comes from."
	return "The Empty Tankard is out of beer. Find out why."


func _start(continue_game: bool) -> void:
	_screen.text = ""
	_state = "play"
	get_tree().paused = false
	GameState.reset()
	var data := SaveManager.load_game() if continue_game else {}
	var saved_player: Dictionary = data.get("player", {})
	player.dead = false
	player.hp = player.max_hp
	player.stamina = player.max_stamina
	player.fatigue = 0.0
	_load_level(data.get("level", "village"), "start")
	if not saved_player.is_empty():
		player.from_dict(saved_player)
		_camera.reset_smoothing()
	player.stats_changed.emit()
	_fade_to(0.0)


# --- Areas ----------------------------------------------------------------------

func _load_level(id: String, spawn: String) -> void:
	if level:
		level.entities.remove_child(player)
		level.queue_free()
	level = LEVELS[id].new()
	_world.add_child(level)
	player.position = level.spawns.get(spawn, level.spawns.values()[0])
	player.facing = Vector2.DOWN
	level.entities.add_child(player)
	# Small rooms are centered; bigger areas clamp the camera to their edges.
	var pad := ((VIEW - level.size) / 2.0).max(Vector2.ZERO)
	_camera.limit_left = int(-pad.x)
	_camera.limit_top = int(-pad.y)
	_camera.limit_right = int(level.size.x + pad.x)
	_camera.limit_bottom = int(level.size.y + pad.y)
	_camera.reset_smoothing()


## Called by doors, beds and signs (Trigger nodes).
func on_trigger(trigger: Trigger) -> void:
	match trigger.action:
		"door":
			_go_through_door(trigger.data.level, trigger.data.spawn)
		"sleep":
			_sleep()
		"read":
			_dialogue.message(trigger.data.text)


func _go_through_door(target: String, spawn: String) -> void:
	_busy = true
	player.controls_locked = true
	await _fade_to(1.0)
	_load_level(target, spawn)
	_save()  # autosave on entering or leaving a building
	await _fade_to(0.0)
	player.controls_locked = false
	_busy = false


func _sleep() -> void:
	_busy = true
	player.controls_locked = true
	await _fade_to(1.0)
	var day_before := GameState.day
	GameState.advance_hours(8.0)
	player.rest()
	_save()
	if GameState.day == day_before:
		_screen.text = "You sleep for eight hours."
		await get_tree().create_timer(1.2).timeout
		_screen.text = ""
	await _fade_to(0.0)
	player.controls_locked = false
	_busy = false


func _on_player_died(_actor: Actor) -> void:
	_busy = true
	player.controls_locked = true
	await _fade_to(1.0)
	_screen.text = "You black out..."
	await get_tree().create_timer(1.5).timeout
	_screen.text = ""
	GameState.advance_hours(8.0)
	_load_level("home", "bed")
	player.dead = false
	player.hp = player.max_hp * 0.4
	player.stamina = player.max_stamina * 0.5
	player.stats_changed.emit()
	await _fade_to(0.0)
	_dialogue.message("You wake up at home, sore all over. Someone must have dragged you here.")
	player.controls_locked = false
	_busy = false


func _on_day_started(day: int) -> void:
	if _state != "play":
		return
	_screen.text = "DAY %d" % day
	get_tree().create_timer(2.5).timeout.connect(func(): if _screen.text == "DAY %d" % day: _screen.text = "")


func _save() -> void:
	SaveManager.save_game(0, {"level": level.level_id, "player": player.to_dict()})


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, 0.35)
	await tween.finished
