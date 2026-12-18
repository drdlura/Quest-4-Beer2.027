class_name Player
extends Actor
## The hero. Walks, runs, punches, talks, eats and drinks.
## Health and stamina are shown in the HUD. Fatigue is hidden: it grows with all
## stamina spent today and makes every action cost more, up to 10x. Sleep resets it.

signal stats_changed

const WALK_SPEED := 62.0
const RUN_SPEED := 108.0
const PUNCH_DAMAGE := 10.0
const SWORD_DAMAGE := 22.0  # with Bram's loaned sword
const PUNCH_COOLDOWN := 0.35
## Dodge roll (K or Ctrl): a short hop (about 2 body lengths) with no damage taken
## while it lasts. Cheap, so planting your feet (fast regen) and dodging each
## telegraphed swing beats walking or running out of reach.
const DODGE_SPEED := 150.0
const DODGE_TIME := 0.2
const DODGE_COOLDOWN := 0.3
const DODGE_COST := 4.0

## Base stamina costs, before the fatigue multiplier.
const PUNCH_COST := 6.0
const RUN_COST_PER_SEC := 9.0
## Stamina regen per second.
const REGEN_WALKING := 3.0
const REGEN_STILL := 12.0
const REGEN_EATING := 60.0
const REGEN_DELAY := 0.6  # pause after spending stamina before regen starts
## Fatigue at which costs reach the maximum multiplier. About 6 minutes of
## nonstop running from fresh, or a long day of brawling and jogging.
const FATIGUE_FULL := 2000.0
## Share of spent stamina that turns into fatigue (halved for balance, Derek).
const FATIGUE_GAIN := 0.5
const FATIGUE_MAX_MULT := 10.0

## Base stats. Demon soul points (hidden, GameState.soul_points) add to both.
const BASE_HP := 100.0
const BASE_STAMINA := 100.0
const HP_PER_SOUL := 4.0
const STAMINA_PER_SOUL := 2.0
const SOUL_HP_CAP := 200.0       # at most triple health
const SOUL_STAMINA_CAP := 120.0

var max_stamina := BASE_STAMINA
var stamina := BASE_STAMINA
## Hidden. Grows with (multiplied) stamina spent since the last sleep (FATIGUE_GAIN).
var fatigue := 0.0
var controls_locked := false
## Whoever hit the player last (the endings care whether it was a devil).
var last_attacker: Node2D

var _punch_cd := 0.0
var _regen_wait := 0.0
var _eat_time := 0.0
var _eat_heal_per_sec := 0.0
var _dodge := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector2.DOWN


func _init() -> void:
	max_hp = 100.0
	hp = 100.0
	body_color = Color("3f5f8a")
	head_color = Color("e0b890")


func _ready() -> void:
	super._ready()
	add_to_group("player")
	GameState.souls_changed.connect(apply_souls)
	apply_souls(GameState.soul_points)


## Recomputes max health and stamina from soul points. Gains also top up the
## current values by the same amount, so a kill mid-fight is felt at once.
func apply_souls(points: int) -> void:
	var new_hp := BASE_HP + minf(points * HP_PER_SOUL, SOUL_HP_CAP)
	var new_st := BASE_STAMINA + minf(points * STAMINA_PER_SOUL, SOUL_STAMINA_CAP)
	hp = clampf(hp + maxf(new_hp - max_hp, 0.0), 0.0, new_hp)
	stamina = clampf(stamina + maxf(new_st - max_stamina, 0.0), 0.0, new_st)
	max_hp = new_hp
	max_stamina = new_st
	stats_changed.emit()


func fatigue_multiplier() -> float:
	return lerpf(1.0, FATIGUE_MAX_MULT, clampf(fatigue / FATIGUE_FULL, 0.0, 1.0))


## Tries to spend `base` stamina (scaled by fatigue). Fails if there is not enough.
func spend(base: float) -> bool:
	var cost := base * fatigue_multiplier()
	if stamina < cost:
		return false
	stamina -= cost
	fatigue += cost * FATIGUE_GAIN
	_regen_wait = REGEN_DELAY
	stats_changed.emit()
	return true


## Eating or drinking: very fast stamina regen for `seconds`, plus some healing.
func consume(seconds: float, heal: float) -> void:
	_eat_time = seconds
	_eat_heal_per_sec = heal / seconds


func rest() -> void:
	fatigue = 0.0
	stamina = max_stamina
	hp = minf(max_hp, hp + max_hp * 0.5)
	stats_changed.emit()


func _physics_process(delta: float) -> void:
	if dead:
		return
	var input := Vector2.ZERO
	if not controls_locked:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var moving := input != Vector2.ZERO
	var running := false
	if moving:
		facing = _snap_dir(input)
		if Input.is_action_pressed("run"):
			var cost := RUN_COST_PER_SEC * delta * fatigue_multiplier()
			if stamina >= cost:
				stamina -= cost
				fatigue += cost * FATIGUE_GAIN
				_regen_wait = REGEN_DELAY
				running = true
	velocity = input * (RUN_SPEED if running else WALK_SPEED)
	_punch_cd -= delta
	_dodge_cd -= delta
	if _dodge > 0.0:
		_dodge -= delta
		velocity = _dodge_dir * DODGE_SPEED
	modulate.a = 0.55 if _dodge > 0.0 else 1.0
	_update_regen(delta, moving, running)
	move(delta)
	queue_redraw()


func _update_regen(delta: float, moving: bool, running: bool) -> void:
	var before := stamina + hp
	_regen_wait -= delta
	var rate := 0.0
	if _eat_time > 0.0:
		_eat_time -= delta
		rate = REGEN_EATING
		hp = minf(max_hp, hp + _eat_heal_per_sec * delta)
	elif _regen_wait <= 0.0 and not running:
		rate = REGEN_WALKING if moving else REGEN_STILL
	stamina = minf(max_stamina, stamina + rate * delta)
	if stamina + hp != before:
		stats_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if dead or controls_locked:
		return
	if event.is_action_pressed("attack") and _punch_cd <= 0.0:
		get_viewport().set_input_as_handled()
		if spend(PUNCH_COST):
			_punch_cd = PUNCH_COOLDOWN
			strike(SWORD_DAMAGE if GameState.has_flag("has_masters_sword") else PUNCH_DAMAGE)
			_cut_crops()
	elif event.is_action_pressed("dodge") and _dodge_cd <= 0.0:
		get_viewport().set_input_as_handled()
		if spend(DODGE_COST):
			var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
			_dodge_dir = input.normalized() if input != Vector2.ZERO else facing
			_dodge = DODGE_TIME
			_dodge_cd = DODGE_TIME + DODGE_COOLDOWN
	elif event.is_action_pressed("pick_up"):
		var food := nearest_interactable()
		if food is Pickup:
			get_viewport().set_input_as_handled()
			food.take()
	elif event.is_action_pressed("interact"):
		var target := nearest_interactable()
		if target:
			get_viewport().set_input_as_handled()
			target.interact(self)


## A swing through ripe wheat cuts a clump or two (each drops a bundle of wheat).
func _cut_crops() -> void:
	var c := global_position + Vector2(0, -6) + facing * 11.0
	var cut := 0
	for clump in Crops.in_rect(Rect2(c.x - 9, c.y - 6, 18, 20)):
		Horde.cut_crop(clump.id, clump.pos, true)
		cut += 1
		if cut >= 2:
			break


## The closest thing in front of the player that can be used (NPC, door, bed, food).
func nearest_interactable() -> Node2D:
	var probe := global_position + Vector2(0, -4) + facing * 10.0
	var best: Node2D = null
	var best_dist := 18.0
	for node in get_tree().get_nodes_in_group("interactable"):
		var n := node as Node2D
		if n == null or not n.is_visible_in_tree() or not n.has_method("interact"):
			continue
		if n.has_method("can_interact") and not n.can_interact():
			continue
		var d := probe.distance_to(n.global_position + Vector2(0, -4))
		if d < best_dist:
			best = n
			best_dist = d
	return best


func take_hit(damage: float, from: Node2D) -> void:
	if _dodge > 0.0:
		return  # rolled through it
	last_attacker = from
	super.take_hit(damage, from)
	stats_changed.emit()


func _on_died() -> void:
	pass  # Main handles blacking out and waking up.


func to_dict() -> Dictionary:
	return {"x": position.x, "y": position.y, "hp": hp, "stamina": stamina, "fatigue": fatigue}


func from_dict(data: Dictionary) -> void:
	position = Vector2(data.get("x", position.x), data.get("y", position.y))
	hp = data.get("hp", max_hp)
	stamina = data.get("stamina", max_stamina)
	fatigue = data.get("fatigue", 0.0)
	dead = false
	stats_changed.emit()
