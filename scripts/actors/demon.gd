class_name Demon
extends Npc
## A lesser or major demon in the overworld, driving a Horde record.
##
## Lesser demons (raiders): thin, ragged, long claws, purple, grey or green skin.
## They walk to a town stockpile, take supplies and carry them to the portal.
## They ignore the player unless attacked. When hit they drop their load and fight,
## and below 35% health they run home. They can be talked to unless fighting.
##
## War party members (rec.party, see Horde.PARTIES) walk slowly in a group and prowl
## the farms. Hit one and the rest of the party joins in.
##
## Major demons: big, armed, hostile on sight. Their swing is telegraphed (red area):
## dodge it, then punch them while they recover. Punches outside the recovery
## window mostly glance off. At 25% health they drop their weapon and run, and
## can be talked to while running.

const LESSER_SKINS := [Color("6a4a7a"), Color("5e6066"), Color("4a6a44")]
const MAJOR_NAMES := ["Demon brute", "Demon reaver"]
const MAJOR_WEAPONS := ["cleaver", "glaive"]
const AGGRO_RANGE := 110.0
const LEASH_RANGE := 280.0
## Lesser demons: slow on their feet, and every claw swipe is telegraphed (arms up and
## a red mark where it lands) so standing your ground and dodging beats running.
const LESSER_CHASE := 28.0
const LESSER_WINDUP := 0.6
const LESSER_RECOVER := 0.5
const LESSER_REACH := 11.0
const LESSER_BOX := Vector2(16, 16)

var rec: Dictionary
var major := false

var _fight := ""        # major: "", "chase", "windup", "swing", "recover"; lesser: "", "windup", "recover"
var _fight_time := 0.0
var _stuck := 0.0
var _detour := 0.0
var _detour_dir := Vector2.ZERO
var _last_pos := Vector2.ZERO


func setup(r: Dictionary) -> Demon:
	rec = r
	id = r.id
	kind = Kind.HUMAN  # set to DEMON in _ready: the Horde record decides if it exists
	major = r.type == "major"
	position = r.pos
	if major:
		look = "major"
		max_hp = 90.0
		damage = 18.0
		speed = 24.0
		chase_speed = 46.0
		wander_radius = 36.0
		if r.has("party"):
			speed = Horde.PARTY_SPEED
		body_size = Vector2(14, 22)
		display_name = MAJOR_NAMES[r.persona]
		dialogue_id = "demon_major_%d" % (r.persona + 1)
		body_color = [Color("4a2626"), Color("2e2e3a")][r.persona]
		head_color = [Color("8a3030"), Color("6a3a6a")][r.persona]
	else:
		look = "lesser"
		max_hp = Horde.LESSER_HP
		damage = 6.0
		speed = Horde.speed_of(r)
		chase_speed = LESSER_CHASE
		body_size = Vector2(9, 15)
		display_name = "Lesser demon"
		dialogue_id = "demon_lesser_%d" % (r.persona + 1)
		body_color = Color("4a3c30")  # rags
		head_color = LESSER_SKINS[r.persona]
	return self


func _ready() -> void:
	super._ready()
	kind = Kind.DEMON
	hp = rec.hp
	_home = rec.get("post", position)
	mood = "flee" if rec.state == "flee" else ("hostile" if rec.state == "hostile" else "calm")
	_last_pos = position


func _enter_tree() -> void:
	Horde.live[id] = true
	add_to_group("demon")


func _exit_tree() -> void:
	Horde.live.erase(id)


func can_interact() -> bool:
	if dead:
		return false
	return rec.state == "flee" or (not major and rec.state in ["raid", "return", "march", "prowl", "harvest"])


func interact(player: Player) -> void:
	GameState.set_flag("_talk_fleeing", rec.state == "flee")
	GameState.set_flag("_talk_carrying", rec.get("carrying", false))
	super.interact(player)


## Dialogue action: the raider hands over its load and goes home.
func drop_and_leave() -> void:
	if rec.get("carrying", false):
		_drop_load()
		Horde.send_home(rec, "flee")
	elif rec.state == "raid":
		Horde.send_home(rec, "flee")
	mood = "flee"


func take_hit(amount: float, from: Node2D) -> void:
	var glancing: bool = major and rec.state != "flee" and _fight != "recover" and from is Player
	if glancing:
		amount *= 0.25
		if randf() < 0.35:
			say(["*CLANG*", "Hah!", "Too slow."].pick_random(), 1.0)
	super.take_hit(amount, from)
	if major and rec.state != "flee":
		_knock *= 0.25  # big demons barely budge


func _on_hit(from: Node2D) -> void:
	rec.hp = hp
	if hp <= 0.0:
		return
	if from is Player:
		_alert_party()
	if major:
		if rec.state != "flee" and hp <= max_hp * 0.25:
			_defeat_major()
		elif _fight == "":
			_engage()
		return
	if rec.get("carrying", false):
		_drop_load()
	elif int(rec.get("units", 0)) > 0 and from is Player:  # drops the wheat it has reaped so far
		rec.units = 0
		var w := Pickup.new()
		w.kind = "wheat"
		w.id = "village:%s_wheat_%d" % [rec.id, Time.get_ticks_msec()]
		w.position = position + Vector2(-6, 2)
		get_parent().add_child.call_deferred(w)
	if rec.has("units"):  # stops reaping to fight or flee
		Horde._claimed.erase(rec.get("crop", ""))
		rec.crop = ""
		rec.cutting = false
	if _fight == "windup":  # a punch knocks the swipe out of it
		_fight = "recover"
		_fight_time = LESSER_RECOVER
	if hp <= max_hp * 0.35:
		if rec.state != "flee":
			say(["Not the face!", "I yield! I yield!", "Mum!"].pick_random())
			Horde.send_home(rec, "flee")
			mood = "flee"
	elif rec.state != "hostile" and rec.state != "flee" and from is Player:
		rec.wait = 0.0
		rec.looting = false
		say(["Mine!", "Hands off!", "Oi!"].pick_random())
		rec.state = "hostile"
		mood = "hostile"


## Hit one member of a war party and the others come for you.
func _alert_party() -> void:
	if not rec.has("party"):
		return
	for d in get_tree().get_nodes_in_group("demon"):
		if d != self and not d.dead and d.rec.get("party", "") == rec.party:
			d._join_fight()


func _join_fight() -> void:
	if rec.state == "flee":
		return
	if major:
		if _fight == "":
			rec.wait = 0.0
			_fight = "chase"
			mood = "hostile"
			say("RRAAAGH!")
	elif rec.state != "hostile":
		rec.wait = 0.0
		rec.looting = false
		if rec.get("carrying", false):
			_drop_load()
		rec.state = "hostile"
		mood = "hostile"
		say(["Get 'em!", "Oi! That's my mate!", "Together, lads!"].pick_random())


func _on_died() -> void:
	Corpse.leave(self)
	if not GameState.killed_demons.has(id):  # a beaten major already paid out
		GameState.add_souls("major" if major else "lesser")
	GameState.killed_demons[id] = true
	GameState.add_threat(-2)
	if rec.get("carrying", false):
		_drop_load()
	Horde.remove(id)
	queue_free()


func _save() -> void:
	pass  # the Horde record is the saved state


func _drop_load() -> void:
	rec.carrying = false
	var loot := Loot.new()
	loot.kind = "supplies"
	loot.town = rec.get("town", rec.route)
	loot.position = position + Vector2(6, 2)
	get_parent().add_child.call_deferred(loot)


func _engage() -> void:
	rec.wait = 0.0
	rec.looting = false
	_fight = "chase"
	mood = "hostile"
	say(["RRAAAGH!", "Fresh meat!", "You'll do."].pick_random())
	_alert_party()


func _defeat_major() -> void:
	if not GameState.killed_demons.has(id):
		GameState.add_souls("major")
	GameState.killed_demons[id] = true
	GameState.add_threat(-3)
	_fight = ""
	mood = "flee"
	Horde.send_home(rec, "flee")
	say(["Enough! ENOUGH!", "Keep it! Keep the stupid thing!"].pick_random(), 2.5)
	var loot := Loot.new()
	loot.kind = "weapon"
	loot.weapon_name = MAJOR_WEAPONS[rec.persona]
	loot.position = position + Vector2(-8, 2)
	get_parent().add_child.call_deferred(loot)


# --- Movement and fighting ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if dead:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	_attack_cd -= delta
	velocity = Vector2.ZERO
	if rec.get("wait", 0.0) > 0.0:
		rec.wait -= delta
	elif major:
		_major_ai(delta, player)
	else:
		_lesser_ai(player)
	move(delta)
	rec.pos = position
	queue_redraw()


func _lesser_ai(player: Player) -> void:
	match rec.state:
		"hostile":
			if player == null or player.dead or player.global_position.distance_to(global_position) > LEASH_RANGE:
				if rec.has("party"):
					Horde.resume(rec)
				else:
					Horde.send_home(rec, "return")
				mood = "calm"
				_fight = ""
			else:
				_chase(player)
		"flee":
			_follow(chase_speed)
		"prowl":
			_prowl(speed)
		"harvest":
			if _walk_to(Horde.harvest_target(rec), speed):
				Horde.harvest_reached(rec)
		_:
			_follow(speed)


func _major_ai(delta: float, player: Player) -> void:
	if rec.state == "flee":
		_follow(chase_speed)
		return
	var alive := player != null and not player.dead
	var dist := player.global_position.distance_to(global_position) if alive else 9999.0
	if _fight == "":
		if dist < AGGRO_RANGE:
			_engage()
		elif rec.state == "prowl":
			_prowl(speed)
		elif rec.state == "march":
			_follow(speed)
		else:
			_wander(delta)
		return
	_fight_time -= delta
	match _fight:
		"chase":
			if dist > LEASH_RANGE:
				_fight = ""
				mood = "calm"
				if rec.has("party"):
					Horde.resume(rec)
				return
			face_toward(player.global_position)
			if dist > 20.0:
				velocity = (player.global_position - global_position).normalized() * chase_speed
			elif _attack_cd <= 0.0:
				_fight = "windup"
				_fight_time = 0.65
		"windup":
			if _fight_time <= 0.0:
				_fight = "swing"
				_fight_time = 0.15
				strike(damage, 16.0, Vector2(28, 24))
		"swing":
			if _fight_time <= 0.0:
				_fight = "recover"
				_fight_time = 1.1
		"recover":
			if _fight_time <= 0.0:
				_fight = "chase"
				_attack_cd = 0.4


## Lesser demons close in, wind up (a clear tell), then swipe.
func _chase(player: Player) -> void:
	var dt := get_physics_process_delta_time()
	match _fight:
		"windup":
			_fight_time -= dt
			if _fight_time <= 0.0:
				strike(damage, LESSER_REACH, LESSER_BOX)
				_fight = "recover"
				_fight_time = LESSER_RECOVER
		"recover":
			_fight_time -= dt
			if _fight_time <= 0.0:
				_fight = ""
				_attack_cd = 0.5
		_:
			face_toward(player.global_position)
			var to_player := player.global_position - global_position
			if to_player.length() > 14.0:
				velocity = to_player.normalized() * chase_speed
			elif _attack_cd <= 0.0:
				_fight = "windup"
				_fight_time = LESSER_WINDUP


## Walks the record's route. Sidesteps for a moment if something blocks the way.
func _follow(spd: float) -> void:
	if _walk_to(Horde.waypoint(rec), spd):
		Horde.reached(rec)


## War parties: walks between the party's spots in the farms, pillaging hay bales.
func _prowl(spd: float) -> void:
	if _walk_to(Horde.prowl_target(rec), spd):
		Horde.prowl_reached(rec)


## Steps toward a point. Returns true once there.
func _walk_to(point: Vector2, spd: float) -> bool:
	var to := point - position
	if to.length() < 6.0:
		return true
	var dir := (to.normalized() + _separation() * 1.2).normalized()
	if _detour > 0.0:
		_detour -= get_physics_process_delta_time()
		dir = (dir + _detour_dir * 1.5).normalized()
	velocity = dir * spd
	facing = _snap_dir(dir)
	if position.distance_to(_last_pos) < spd * get_physics_process_delta_time() * 0.3:
		_stuck += get_physics_process_delta_time()
		if _stuck > 0.6:
			_stuck = 0.0
			_detour = 0.8
			_detour_dir = dir.orthogonal() * (1.0 if randf() < 0.5 else -1.0)
	else:
		_stuck = 0.0
	_last_pos = position
	return false


## Steering away from other demons and the player close by, so a crowd flows
## around them instead of jamming. The route still pulls it along.
func _separation() -> Vector2:
	var push := Vector2.ZERO
	for n in get_tree().get_nodes_in_group("demon"):
		if n == self:
			continue
		var away: Vector2 = position - n.position
		var d := away.length()
		if d < 14.0 and d > 0.01:
			push += away / d * (1.0 - d / 14.0)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		var away := position - player.global_position
		if away.length() < 18.0 and away.length() > 0.01:
			push += away.normalized() * 1.5 * (1.0 - away.length() / 18.0)
	return push


# --- Placeholder art -----------------------------------------------------------------

func _draw() -> void:
	var w := body_size.x
	var h := body_size.y
	var white := _flash > 0.0
	draw_rect(Rect2(-w / 2 - 1, -2, w + 2, 3), Color(0, 0, 0, 0.35))
	if major:
		_draw_major(w, h, white)
	else:
		_draw_lesser(w, h, white)


func _draw_lesser(w: float, h: float, white: bool) -> void:
	var skin := Color.WHITE if white else head_color
	var rag := Color.WHITE if white else body_color
	var winding := _fight == "windup"
	if winding:  # telegraph: where the swipe will land, pulsing faster as it comes
		var t := 1.0 - _fight_time / LESSER_WINDUP
		var center := Vector2(0, -6) + facing * LESSER_REACH
		var pulse := 0.15 + 0.3 * t + 0.1 * sin(Time.get_ticks_msec() / 35.0)
		draw_rect(Rect2(center - LESSER_BOX / 2, LESSER_BOX), Color(0.9, 0.1, 0.1, pulse))
	draw_rect(Rect2(-w / 2 + 1, -4, 2, 4), skin.darkened(0.3))  # legs
	draw_rect(Rect2(w / 2 - 3, -4, 2, 4), skin.darkened(0.3))
	draw_rect(Rect2(-w / 2, -h + 6, w, h - 9), rag)  # tattered tunic
	for x in range(int(-w / 2), int(w / 2), 3):
		draw_rect(Rect2(x, -4, 2, 2), rag)
	draw_rect(Rect2(-w / 2 + 2, -h + 9, 2, 2), rag.darkened(0.4))  # holes
	draw_rect(Rect2(1, -h + 12, 2, 1), rag.darkened(0.4))
	for side in [-1.0, 1.0]:  # long arms and claws (raised over the head while winding up)
		var x: float = side * (w / 2 + 1)
		if winding:
			draw_rect(Rect2(x - 1, -h - 3, 2, 9), skin)
			draw_line(Vector2(x, -h - 3), Vector2(x + side * 2, -h - 7), Color("e8e0c8"), 1.0)
			draw_line(Vector2(x - side, -h - 3), Vector2(x - side, -h - 7), Color("e8e0c8"), 1.0)
			continue
		draw_rect(Rect2(x - 1, -h + 7, 2, 8), skin)
		draw_line(Vector2(x, -h + 15), Vector2(x + side * 2, -h + 19), Color("e8e0c8"), 1.0)
		draw_line(Vector2(x - side, -h + 15), Vector2(x - side, -h + 19), Color("e8e0c8"), 1.0)
	draw_rect(Rect2(-3, -h, 6, 6), skin)  # head and pointed ears
	draw_rect(Rect2(-5, -h + 1, 2, 2), skin)
	draw_rect(Rect2(3, -h + 1, 2, 2), skin)
	if facing.y >= 0.0:
		draw_rect(Rect2(facing.x * 2 - 2, -h + 2, 1, 1), Color("f0d040"))
		draw_rect(Rect2(facing.x * 2 + 1, -h + 2, 1, 1), Color("f0d040"))
	if int(rec.get("units", 0)) > 0 and not rec.get("carrying", false):  # an armful of wheat
		var n := mini(int(rec.units) / 4 + 1, 5)
		for i in n:
			draw_line(Vector2(-facing.x * 4 - 3 + i, -h + 2), Vector2(-facing.x * 4 - 1 + i, -h + 10), Color("d8b060"), 1.0)
	if rec.get("carrying", false):  # sack over the shoulder
		draw_circle(Vector2(-facing.x * 4 - 2, -h + 4), 4.0, Color("a08458"))
		draw_rect(Rect2(-facing.x * 4 - 3, -h, 2, 2), Color("6a5438"))


func _draw_major(w: float, h: float, white: bool) -> void:
	var body := Color.WHITE if white else body_color
	var skin := Color.WHITE if white else head_color
	if _fight == "windup":  # telegraph: where the swing will land
		var center := Vector2(0, -6) + facing * 16.0
		var pulse := 0.25 + 0.25 * sin(Time.get_ticks_msec() / 40.0)
		draw_rect(Rect2(center - Vector2(14, 12), Vector2(28, 24)), Color(0.9, 0.1, 0.1, pulse))
	draw_rect(Rect2(-w / 2 + 1, -5, 4, 5), skin.darkened(0.3))
	draw_rect(Rect2(w / 2 - 5, -5, 4, 5), skin.darkened(0.3))
	draw_rect(Rect2(-w / 2, -h + 7, w, h - 11), body)  # armour
	draw_rect(Rect2(-w / 2, -h + 13, w, 2), body.lightened(0.2))
	draw_rect(Rect2(-w / 2 - 3, -h + 8, 3, 9), skin)  # arms
	draw_rect(Rect2(w / 2, -h + 8, 3, 9), skin)
	draw_rect(Rect2(-4, -h, 8, 8), skin)  # head and horns
	draw_rect(Rect2(-6, -h - 3, 2, 4), Color("e8d8a0"))
	draw_rect(Rect2(4, -h - 3, 2, 4), Color("e8d8a0"))
	if facing.y >= 0.0:
		draw_rect(Rect2(facing.x * 2 - 3, -h + 3, 2, 1), Color("ffb030"))
		draw_rect(Rect2(facing.x * 2 + 1, -h + 3, 2, 1), Color("ffb030"))
	if rec.state != "flee":  # weapon, raised while winding up
		var hand := Vector2((w / 2 + 2) * (facing.x if facing.x != 0.0 else 1.0), -h + 14)
		var tip := hand + (Vector2(0, -14) if _fight == "windup" else facing * 12.0 + Vector2(0, -2))
		draw_line(hand, tip, Color("5a4030"), 2.0)
		draw_rect(Rect2(tip - Vector2(3, 3), Vector2(6, 6)), Color("9a9aa8"))
	if _fight == "recover":  # winded: an opening
		draw_rect(Rect2(-1, -h - 9, 2, 2), Color("f0f0a0"))
		draw_rect(Rect2(3, -h - 11, 2, 2), Color("f0f0a0"))
