class_name Npc
extends Actor
## Townsfolk, animals and demons. Everything can be punched.
## - Humans are friendly. When hit they either flee or turn hostile (`temper`).
## - Low-level mobs ignore the player until hit, then turn hostile.
## - Higher-level mobs (demons) start hostile.
## Mood and health survive scene changes and saves through GameState.npc_states.
## Demons are persistent: killed ones are listed in GameState.killed_demons.

enum Kind { HUMAN, MOB, DEMON }

var id := ""
var display_name := ""
var dialogue_id := ""          # data/dialogue/<id>.json, empty = cannot talk
var kind := Kind.HUMAN
var temper := "flee"           # humans only: "flee" or "fight" when attacked
var mood := "calm"             # "calm", "flee" or "hostile"
var speed := 34.0
var chase_speed := 58.0
var damage := 6.0
var wander_radius := 0.0
## Waypoints to walk, in order (e.g. the porter coming home). The last one becomes home.
var path: Array = []
var hurt_lines: Array = ["Ow!", "Hey!"]
var angry_lines: Array = ["You'll pay for that!"]
var flee_lines: Array = ["Help!", "Guards!"]

var _home := Vector2.ZERO
var _target := Vector2.ZERO
var _think := 0.0
var _attack_cd := 0.0
var _calm_down := 0.0
var _bark: Label


func _ready() -> void:
	super._ready()
	add_to_group("interactable")
	_home = position
	_target = position
	if kind == Kind.DEMON and GameState.killed_demons.has(id):
		queue_free()  # its body is a Corpse (GameState.corpses)
		return
	var saved: Dictionary = GameState.npc_states.get(id, {})
	if saved.get("dead", false):
		queue_free()  # its body is a Corpse
		return
	hp = saved.get("hp", max_hp)
	mood = saved.get("mood", "hostile" if kind == Kind.DEMON else "calm")
	if mood == "flee" or (kind == Kind.HUMAN and saved.get("day", GameState.day) != GameState.day):
		mood = "calm"  # fleeing wears off between visits, and townsfolk forgive overnight


func can_interact() -> bool:
	return dialogue_id != "" and mood == "calm" and not dead


func interact(player: Player) -> void:
	face_toward(player.global_position)
	get_tree().call_group("dialogue_ui", "open", self)


func say(text: String, seconds := 1.8) -> void:
	if _bark == null:
		_bark = Label.new()
		_bark.add_theme_font_size_override("font_size", 8)
		_bark.add_theme_constant_override("outline_size", 3)
		_bark.add_theme_color_override("font_outline_color", Color.BLACK)
		_bark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bark.size = Vector2(120, 10)
		_bark.position = Vector2(-60, -body_size.y - 13)
		_bark.z_index = 10
		add_child(_bark)
	_bark.text = text
	_bark.show()
	get_tree().create_timer(seconds, false).timeout.connect(_bark.hide)


func _on_hit(_from: Node2D) -> void:
	match kind:
		Kind.HUMAN:
			if temper == "fight":
				_set_mood("hostile")
				say(angry_lines.pick_random())
			else:
				_set_mood("flee")
				say(flee_lines.pick_random())
		Kind.MOB:
			_set_mood("hostile")
		Kind.DEMON:
			pass
	if kind == Kind.HUMAN and hp > 0.0 and randf() < 0.3:
		say(hurt_lines.pick_random())
	_save()


func _on_died() -> void:
	Corpse.leave(self)
	if kind == Kind.DEMON:
		GameState.killed_demons[id] = true
		GameState.add_threat(-2)
	else:
		GameState.npc_states[id] = {"dead": true}
	queue_free()


func _set_mood(value: String) -> void:
	mood = value
	_calm_down = 6.0
	queue_redraw()


func _save() -> void:
	if kind != Kind.DEMON or hp > 0.0:
		GameState.npc_states[id] = {"hp": hp, "mood": mood, "day": GameState.day}


func _physics_process(delta: float) -> void:
	if dead:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	_attack_cd -= delta
	velocity = Vector2.ZERO
	match mood:
		"hostile":
			if player and not player.dead:
				_chase(player)
			else:
				_wander(delta)
		"flee":
			if player:
				var away := global_position - player.global_position
				velocity = away.normalized() * chase_speed
				facing = _snap_dir(away)
				_calm_down -= delta if away.length() > 120.0 else 0.0
				if _calm_down <= 0.0:
					_set_mood("calm")
					_save()
		_:
			_wander(delta)
	# Standing still: don't let the physics nudge a seated NPC off the spot its
	# painted loop belongs to (Wendel's stool overlaps his table).
	if velocity == Vector2.ZERO and _knock == Vector2.ZERO:
		if _flash > 0.0 or _swing > 0.0:
			_flash -= delta
			_swing -= delta
			queue_redraw()
		return
	move(delta)
	queue_redraw()


func _chase(player: Player) -> void:
	var to_player := player.global_position - global_position
	face_toward(player.global_position)
	if to_player.length() > 14.0:
		velocity = to_player.normalized() * chase_speed
	elif _attack_cd <= 0.0:
		_attack_cd = 1.0
		strike(damage)


func _wander(delta: float) -> void:
	if not path.is_empty():
		_walk_path()
		return
	if wander_radius <= 0.0:
		_go_home()
		return
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(1.5, 4.0)
		_target = _home + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * wander_radius
		if randf() < 0.4:
			_target = position  # stand around a bit
	var to_target := _target - position
	if to_target.length() > 2.0:
		velocity = to_target.normalized() * speed
		facing = _snap_dir(to_target)
		if get_slide_collision_count() > 0 and get_last_slide_collision().get_collider() is Actor:
			_think = minf(_think, 0.3)  # someone is in the way: pick another spot soon


## A calm NPC with a fixed spot (Wendel's seat) walks back to it after being
## knocked or chased away, and settles into its painted loop again.
func _go_home() -> void:
	var to_home := _home - position
	if to_home.length() < 0.5:
		return
	if to_home.length() < 8.0 and (get_slide_collision_count() > 0 or to_home.length() < 3.0):
		position = _home  # the last step onto a seat that overlaps the table
		queue_redraw()
		return
	velocity = to_home.normalized() * speed
	facing = _snap_dir(to_home)


func _walk_path() -> void:
	var to_point: Vector2 = path[0] - position
	# Arrived, or blocked a few steps short (made no progress since last frame).
	if to_point.length() < 3.0 or (to_point.length() < 24.0 and get_slide_collision_count() > 0):
		_home = path.pop_front()
		_target = _home
		return
	velocity = to_point.normalized() * chase_speed
	facing = _snap_dir(to_point)


## The painted loop (Hilda wiping the bar, Wendel at his soup) only fits the spot it
## was painted for: anywhere else, or when upset, the placeholder body shows.
func _use_sprite() -> bool:
	return super() and mood == "calm" and position.distance_to(_home) < 3.0


func _draw() -> void:
	super._draw()
	if mood == "hostile" and kind != Kind.DEMON:  # angry mark over the head
		draw_rect(Rect2(-1, -body_size.y - 7, 2, 4), Color("e03c3c"))
		draw_rect(Rect2(-1, -body_size.y - 2, 2, 1), Color("e03c3c"))
