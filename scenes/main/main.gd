extends Node2D
## Runs the game: title screen, loading areas, the player, camera, day/night tint,
## HUD, dialogue, sleeping, blacking out, saving and the pause screen.
## Everything is built in code with placeholder art for the vertical slice.

const LEVELS := {
	"village": preload("res://scripts/levels/overworld.gd"),  # the whole open world, Barleyford included
	"tavern": preload("res://scripts/levels/tavern.gd"),
	"home": preload("res://scripts/levels/home.gd"),
}
const FONT := preload("res://assets/fonts/PixelifySans.ttf")
const VIEW := Vector2(480, 270)
const ENDINGS := {
	"death": "YOU DIED\n\nThe demons carried off Barleyford's last barrels, and you with them.\nSomewhere a bonfire flickers. It is not for you.",
	"sealed": "LAST CALL\n\nThe devils sealed every stolen barrel and sack behind the portal.\nBarleyford and Gallowport are empty. The Empty Tankard finally lives up to its name.\nThe demons eat well this winter.",
	"servant": "MIDDLE MANAGEMENT\n\nYou signed. You now oversee Forward Depot 7: twelve raiders, one quota, no beer.\nThe paperwork is eternal. Literally.",
	"devil": "A DEVIL, NOT THE DEVIL\n\nYou took the horns. You raid a new world every week, and every week\nyou bring back the beer first. Your subordinates call you 'the Thirsty One'.",
	"hero": "A WINNER IS YOU\n\nThe portal is dark. Osric rolls the first wagon down a safe East Road,\nand Hilda pours the first pint in days. It is the best beer you have ever had.\nThe demons, you hear, have started trying to farm.",
}

var level: Level
var player: Player
var _world: Node2D
var _tint: CanvasModulate
var _camera: Camera2D
var _hud: Control
var _dialogue: Control
var _inventory: Control
var _fade: ColorRect
var _screen: Label  # title, pause and day cards
var _busy := false  # true during fades
var _state := "title"  # "title", "play", "inventory", "paused", "ending"
var _pending_ending := ""  # decided when the devil's talk closes
var _deal_after_win := false
var _last_day := 0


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
	_inventory = preload("res://scripts/ui/inventory_screen.gd").new()
	_inventory.player = player
	_inventory.main = self
	_inventory.closed.connect(_close_inventory)
	root.add_child(_inventory)

	GameState.day_started.connect(_on_day_started)
	GameState.porter_returned.connect(_on_porter_returned)
	Horde.sealed.connect(func(): _end_game.call_deferred("sealed"))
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
	text += "\n\n\nMove: WASD / arrows    Run: Shift    Punch: J    Dodge: K\nUse / talk: E or Space    Inventory: I / Tab    Pause: Esc"
	_screen.text = text


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or _busy:
		return
	match _state:
		"ending":
			if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_show_title()
			elif event.keycode == KEY_C and SaveManager.has_save():
				_start(true)
		"title":
			if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
				_start(false)
			elif event.keycode == KEY_C and SaveManager.has_save():
				_start(true)
		"play":
			if event.is_action("pause") and not _dialogue.is_open():
				_pause(true)
			elif event.is_action("inventory") and not _dialogue.is_open() and not player.dead:
				_open_inventory()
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


func _open_inventory() -> void:
	_state = "inventory"
	get_tree().paused = true
	get_viewport().set_input_as_handled()
	_inventory.open()


func _close_inventory() -> void:
	if _state == "inventory":
		_state = "play"
		get_tree().paused = false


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
	if GameState.has_flag("lesser_devil_defeated"):
		return "Gorvax spilled it: the Baron runs the raids from a portal in the mountains north of Gallowport. End it."
	if GameState.has_flag("livestock_asked") and not GameState.has_flag("pasture_cleared"):
		return "Demons are loose in Osric's pasture, south down the lane between the farms east of town. Drive them off."
	if GameState.has_flag("pasture_cleared") and not GameState.has_flag("osric_thanked"):
		return "Osric's pasture is safe. Tell him in his yard, southeast of the square."
	if GameState.has_flag("met_distributor"):
		return "Osric won't drive the East Road until it's safe. Follow the road east toward Gallowport and find out who is behind the raids."
	if GameState.has_flag("porter_back"):
		return "Osric is back from Gallowport, and in a state. Find him in his yard, southeast of the square."
	if GameState.has_flag("knows_distributor"):
		return "Osric Dray went to Gallowport for more beer. He should be back mid-morning, at his yard southeast of the square."
	if GameState.has_flag("heard_rumor"):
		return "Ask Hilda the barkeep when the beer is coming back."
	return "You and Wendel drank the Empty Tankard dry. Find out when there will be more."


func _start(continue_game: bool) -> void:
	_screen.text = ""
	_state = "play"
	_busy = false
	get_tree().paused = false
	player.controls_locked = false
	GameState.reset()
	var data := SaveManager.load_game() if continue_game else {}
	var saved_player: Dictionary = data.get("player", {})
	player.dead = false
	player.hp = player.max_hp
	player.stamina = player.max_stamina
	player.fatigue = 0.0
	_load_level(data.get("level", "home"), "start" if data else "bed")  # a new game wakes in bed
	if not saved_player.is_empty():
		player.from_dict(saved_player)
		_camera.reset_smoothing()
	player.stats_changed.emit()
	_last_day = GameState.day
	await _fade_to(0.0)
	if saved_player.is_empty() and _state == "play":
		_dialogue.message("You wake with a head like a kicked bucket. Last night comes back in pieces: Wendel, " +
			"the Empty Tankard, every last barrel. Your journal may remember the rest. (Press I)")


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
	_camera.zoom = Vector2.ONE * level.zoom
	var pad := ((VIEW / level.zoom - level.size) / 2.0).max(Vector2.ZERO)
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
	if _state == "ending":
		return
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
	var killer: Node2D = player.last_attacker if is_instance_valid(player.last_attacker) else null
	if killer is Devil:
		_devil_talk(killer, "death")  # the devil offers a deal over your body
		return
	if killer is Demon:
		_end_game.call_deferred("death")
		return
	_busy = true
	player.controls_locked = true
	await _fade_to(1.0)
	_screen.text = "You black out..."
	await get_tree().create_timer(1.5).timeout
	_screen.text = ""
	GameState.advance_hours(8.0)
	if _state == "ending":
		return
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
	if day > _last_day and level and not _busy:
		_save.call_deferred()  # autosave every morning (not when a save is loaded)
	_last_day = day
	_screen.text = "DAY %d" % day
	get_tree().create_timer(2.5).timeout.connect(func(): if _screen.text == "DAY %d" % day: _screen.text = "")


## Osric is back. Outdoors in Barleyford he can be seen arriving; indoors, you hear it.
func _on_porter_returned() -> void:
	if _state == "play" and level and level.level_id in ["tavern", "home"]:
		_dialogue.message("Outside, someone runs into town shouting. No wagon, no mules, just a lot of shouting. " +
			"Sounds like Osric is back.")


# --- Demons, devils and endings ------------------------------------------------------

## Story actions from dialogue files.
func on_dialogue_action(action: String, npc: Npc) -> void:
	match action:
		"demon_drop":
			if npc is Demon:
				npc.drop_and_leave()
		"deal_accept":
			_pending_ending = "devil" if _deal_after_win else "servant"


## The Baron is beaten. He kneels and offers a deal: refusing makes you the hero.
func on_devil_beaten(devil: Devil) -> void:
	_devil_talk(devil, "hero")


func _devil_talk(devil: Devil, default_ending: String) -> void:
	_pending_ending = default_ending
	_deal_after_win = default_ending == "hero"
	player.controls_locked = true
	GameState.set_flag("_player_down", default_ending == "death")
	_dialogue.open(devil)
	await _dialogue.closed
	GameState.set_flag("_player_down", false)
	_end_game(_pending_ending)


func _end_game(ending: String) -> void:
	if _state == "ending":
		return
	_state = "ending"
	_busy = false
	get_tree().paused = true
	await _fade_to(1.0)
	var text: String = ENDINGS[ending] + "\n\n\n[Enter] Title screen"
	if SaveManager.has_save():
		text += "    [C] Load last save"
	_screen.text = text


func _save() -> void:
	SaveManager.save_game(0, {"level": level.level_id, "player": player.to_dict()})


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, 0.35)
	await tween.finished
