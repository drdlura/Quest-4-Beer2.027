class_name Devil
extends Npc
## The two bosses. Both have bat wings and a pointed tail.
##
## Gorvax, lesser devil (Gallowport docks): stares you down (a red line shows his
## aim), then dashes along it. After every dash he is dazed, for longer if he hits
## a wall. That is the opening. At half health he calls in two raiders.
##
## Baron Malgrith, a devil but not THE Devil (by the portal): a tail sweep (ring
## around him), then he takes off and cannot be touched while he rains fire on
## where you stand, then slams down on your last spot and is winded. That is the
## opening. A ward makes him immune until Gorvax is beaten. At half health he
## calls in a major demon and two raiders, and everything speeds up.
##
## Neither one dies: when beaten they kneel and talk (see the endings in Main).

const AGGRO_RANGE := 110.0
const LEASH_RANGE := 420.0

var greater := false
var state := "idle"

var _t := 0.0
var _aim := Vector2.DOWN
var _dash_hit := false
var _summoned := false
var _drop_t := 0.0
var _slam_at := Vector2.ZERO
var _flying := false


func setup(as_greater: bool) -> Devil:
	greater = as_greater
	kind = Kind.DEMON
	look = "devil"
	if greater:
		id = "baron"
		display_name = "Baron Malgrith"
		dialogue_id = "devil_baron"
		max_hp = 360.0
		body_size = Vector2(16, 28)
		body_color = Color("5a1418")
		head_color = Color("8a2a2a")
		speed = 36.0
	else:
		id = "gorvax"
		display_name = "Gorvax"
		dialogue_id = "devil_gorvax"
		max_hp = 220.0
		body_size = Vector2(13, 22)
		body_color = Color("6a2a3a")
		head_color = Color("a04050")
		speed = 42.0
	hp = max_hp
	return self


func defeated_flag() -> String:
	return "devil_defeated" if greater else "lesser_devil_defeated"


func _ready() -> void:
	super._ready()
	hp = max_hp
	mood = "calm"


func _save() -> void:
	pass  # progress is kept as story flags


func can_interact() -> bool:
	return state == "idle"


func interact(_player: Player) -> void:
	_talk_then_fight()


func _talk_then_fight() -> void:
	state = "talking"
	var dialogue := get_tree().get_first_node_in_group("dialogue_ui")
	dialogue.open(self)
	await dialogue.closed
	GameState.set_flag(id + "_met")
	_begin()


func _begin() -> void:
	state = "walk"
	mood = "hostile"
	_t = 0.8


# --- Taking hits -----------------------------------------------------------------------

func take_hit(amount: float, from: Node2D) -> void:
	if _flying or state in ["idle", "talking", "beaten"]:
		return
	if greater and not GameState.has_flag("lesser_devil_defeated"):
		if randf() < 0.4:
			say(["My lieutenant's ward holds.", "Tickles.", "Go bother Gorvax."].pick_random())
		return
	var open := state == ("tired" if greater else "stagger")
	if not open:
		amount *= 0.35 if greater else 0.25
	super.take_hit(amount, from)
	_knock *= 0.2


func _on_hit(_from: Node2D) -> void:
	if not _summoned and hp <= max_hp * 0.5 and hp > 0.0:
		_summoned = true
		_summon()


func _summon() -> void:
	if greater:
		say("Guards! Earn your gruel!", 2.5)
		Horde.spawn_major("baron_guard", position + Vector2(50, -20))
	else:
		say("You two! Get him!", 2.5)
	var town := "barleyford" if greater else "gallowport"
	Horde.spawn_lesser(position + Vector2(-30, 10), town, "hostile")
	Horde.spawn_lesser(position + Vector2(30, 10), town, "hostile")


## Devils don't die here. They kneel, and the talk decides the ending.
func die() -> void:
	hp = 1.0
	state = "beaten"
	mood = "calm"
	_set_flying(false)
	if not GameState.has_flag(defeated_flag()):
		GameState.add_souls("greater_devil" if greater else "lesser_devil")
	GameState.set_flag(defeated_flag())
	if greater:
		get_tree().call_group("main", "on_devil_beaten", self)
		return
	var dialogue := get_tree().get_first_node_in_group("dialogue_ui")
	dialogue.open(self)
	await dialogue.closed
	queue_free()  # Gorvax limps off through a puff of smoke


# --- Fighting ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	velocity = Vector2.ZERO
	var player := get_tree().get_first_node_in_group("player") as Player
	var alive := player != null and not player.dead
	var dist := player.global_position.distance_to(global_position) if alive else 9999.0
	_t -= delta
	match state:
		"talking", "beaten":
			pass
		"idle":
			if dist < AGGRO_RANGE:
				if GameState.has_flag(id + "_met"):
					say("Back for more?")
					_begin()
				else:
					_talk_then_fight()
		"home":
			var to := _home - position
			if to.length() < 6.0:
				state = "idle"
				hp = minf(max_hp, hp + max_hp * 0.25)
			else:
				velocity = to.normalized() * speed * 1.5
		_:
			if not alive or dist > LEASH_RANGE:
				_set_flying(false)
				state = "home"
			elif greater:
				_baron(delta, player)
			else:
				_gorvax(player)
	move(delta)
	queue_redraw()


func _gorvax(player: Player) -> void:
	var fast := _summoned
	match state:
		"walk":
			face_toward(player.global_position)
			velocity = (player.global_position - global_position).normalized() * speed
			if _t <= 0.0:
				state = "aim"
				_t = 0.5 if fast else 0.8
		"aim":
			face_toward(player.global_position)
			_aim = (player.global_position - global_position).normalized()
			if _t <= 0.0:
				state = "dash"
				_t = 0.6
				_dash_hit = false
		"dash":
			velocity = _aim * 250.0
			if not _dash_hit and player.global_position.distance_to(global_position) < 14.0:
				_dash_hit = true
				player.take_hit(16.0, self)
			if get_slide_collision_count() > 0 and _t < 0.5:
				say(["Ow. My horns.", "Who put a wall there?!"].pick_random())
				state = "stagger"
				_t = 2.2
			elif _t <= 0.0:
				state = "stagger"
				_t = 1.3
		"stagger":
			if _t <= 0.0:
				state = "walk"
				_t = 0.6 if fast else 0.9


func _baron(delta: float, player: Player) -> void:
	var fast := _summoned
	match state:
		"walk":
			face_toward(player.global_position)
			velocity = (player.global_position - global_position).normalized() * speed
			if _t <= 0.0 or position.distance_to(player.global_position) < 28.0:
				state = "tail"
				_t = _hazard(position, 36.0, 0.55 if fast else 0.8, 16.0) + 0.2
		"tail":
			if _t <= 0.0:
				state = "fly"
				_t = 2.6
				_drop_t = 0.2
				_set_flying(true)
				say(["Stay a while... and BURN.", "Look up, hero!"].pick_random())
		"fly":
			velocity = (player.global_position - global_position).normalized() * 55.0
			_drop_t -= delta
			if _drop_t <= 0.0:
				_drop_t = 0.5 if fast else 0.75
				_hazard(player.global_position, 14.0, 0.9, 12.0)
			if _t <= 0.0:
				state = "slam"
				_slam_at = player.global_position
				_t = _hazard(_slam_at, 28.0, 0.6 if fast else 0.8, 22.0)
		"slam":
			velocity = (_slam_at - position) / maxf(_t, delta)
			if _t <= 0.0:
				_set_flying(false)
				state = "tired"
				_t = 1.8
		"tired":
			if _t <= 0.0:
				state = "walk"
				_t = 1.2 if fast else 1.6


## Drops a telegraphed area attack on the ground. Returns its delay.
func _hazard(at: Vector2, radius: float, delay: float, dmg: float) -> float:
	var h := Hazard.new()
	h.position = at
	h.radius = radius
	h.delay = delay
	h.damage = dmg
	h.source = self
	var level := get_parent().get_parent()
	level.add_child(h)
	level.move_child(h, 0)
	return delay


func _set_flying(on: bool) -> void:
	_flying = on
	collision_layer = 0 if on else 1
	collision_mask = 0 if on else 1


# --- Placeholder art -----------------------------------------------------------------------

func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var white := _flash > 0.0
	var body := Color.WHITE if white else body_color
	var skin := Color.WHITE if white else head_color
	draw_rect(Rect2(-w / 2 - 2, -2, w + 4, 3), Color(0, 0, 0, 0.4))  # shadow stays on the ground
	var lift := Vector2(0, -16 if _flying else 0)
	if state == "aim":
		draw_line(Vector2(0, -6), Vector2(0, -6) + _aim * 90.0, Color(1, 0.1, 0.1, 0.6), 3.0)
	draw_set_transform(lift)
	var flap := sin(Time.get_ticks_msec() / (60.0 if _flying else 220.0)) * 3.0
	var wing := Color("2a0a10") if not white else Color.WHITE
	for side in [-1.0, 1.0]:  # bat wings
		var root := Vector2(side * w / 2, -h + 8)
		draw_colored_polygon(PackedVector2Array([root, root + Vector2(side * 14, -10 + flap),
			root + Vector2(side * 12, 2 + flap), root + Vector2(side * 6, 6)]), wing)
	var tail_dir := -facing.x if facing.x != 0.0 else 1.0  # tail behind
	var tail := PackedVector2Array([Vector2(0, -6), Vector2(tail_dir * 6, -3),
		Vector2(tail_dir * 11, -6 + flap * 0.5), Vector2(tail_dir * 14, -10)])
	draw_polyline(tail, body.darkened(0.2), 2.0)
	draw_colored_polygon(PackedVector2Array([tail[3] + Vector2(0, -3), tail[3] + Vector2(tail_dir * 4, 0),
		tail[3] + Vector2(0, 3)]), body.darkened(0.2))
	draw_rect(Rect2(-w / 2 + 2, -5, 3, 5), body.darkened(0.4))  # legs
	draw_rect(Rect2(w / 2 - 5, -5, 3, 5), body.darkened(0.4))
	draw_rect(Rect2(-w / 2, -h + 8, w, h - 12), body)
	draw_rect(Rect2(-4, -h, 8, 8), skin)
	draw_line(Vector2(-4, -h + 1), Vector2(-7, -h - 5), Color("e8d8a0"), 2.0)  # horns
	draw_line(Vector2(4, -h + 1), Vector2(7, -h - 5), Color("e8d8a0"), 2.0)
	if greater:  # a little crown of extra horns
		draw_rect(Rect2(-1, -h - 4, 2, 4), Color("e8d8a0"))
	if facing.y >= 0.0:
		draw_rect(Rect2(facing.x * 2 - 3, -h + 3, 2, 1), Color("ffe060"))
		draw_rect(Rect2(facing.x * 2 + 1, -h + 3, 2, 1), Color("ffe060"))
	if state in ["stagger", "tired"]:  # dazed: the opening
		var a := Time.get_ticks_msec() / 150.0
		for i in 3:
			var p := Vector2(cos(a + i * TAU / 3) * 7, -h - 6 + sin(a + i * TAU / 3) * 2)
			draw_rect(Rect2(p, Vector2(2, 2)), Color("f0f0a0"))
	draw_set_transform(Vector2.ZERO)
