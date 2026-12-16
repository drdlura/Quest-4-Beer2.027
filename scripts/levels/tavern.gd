extends Level
## The Empty Tankard, Barleyford's tavern. Out of beer, which is the whole problem.
## The room is painted at twice the outdoor scale, so it is built at half size (8 px
## of art per unit) and shown with a 2x camera zoom: the player, the furniture and
## the inn folk all keep the same scale as outdoors.

const WENDEL_TABLE := Vector2(112, 84)
const WENDEL_ART := Vector2(0, -10.5)  # his bowl rests on the table top
const HILDA := Vector2(68, 42)
const HILDA_ART := Vector2(0, 15.5)  # her hands rest on the counter
## The customer side of the bar, where you talk to Hilda (the bar is in the way).
const BAR_STOOLS := [Vector2(55, 74), Vector2(68, 74), Vector2(81, 74)]


func build() -> void:
	level_id = "tavern"
	art_px = 8.0
	zoom = 2.0
	size = Vector2(160, 137)
	outdoor = false
	spawns = {"door": Vector2(78, 102)}
	art_ground("res://assets/world/tavern_interior.png")
	# Walls, stairs, fireplace and bar, traced from the painting.
	for r in [Rect2(0, 0, 160, 36), Rect2(0, 0, 9, 137), Rect2(151, 0, 9, 137), Rect2(0, 108, 160, 29),
			Rect2(0, 0, 36, 84), Rect2(94, 26, 45, 30), Rect2(43, 46, 50, 21)]:
		wall(r)
	# Bar stools on the customer side. The middle one is where you get Hilda's attention.
	for p in BAR_STOOLS:
		art_prop("interior/stool_tall", p, Vector2(0.6, 0.25))
	var seat := BarSeat.new()
	seat.position = BAR_STOOLS[1] + Vector2(0, 4)
	entities.add_child(seat)
	# Wendel's table by the fire, and a second table for four near the door.
	art_prop("interior/table_long", WENDEL_TABLE, Vector2(0.9, 0.3))
	art_prop("interior/stool_low", WENDEL_TABLE + Vector2(17, 1), Vector2(0.7, 0.25))
	art_prop("interior/bench2", WENDEL_TABLE + Vector2(0, 9))
	art_prop("interior/table_long", Vector2(64, 96), Vector2(0.9, 0.3))
	art_prop("interior/stool_low", Vector2(48, 97), Vector2(0.7, 0.25))
	art_prop("interior/stool_small", Vector2(80, 97), Vector2(0.7, 0.25))
	# Barrels by the east wall (two can be punched open: Hilda keeps water in one).
	art_prop("interior/barrel_stack", Vector2(142, 80), Vector2(0.9, 0.3))
	_keg(Vector2(144, 95), "keg1", "", "barrel")
	_keg(Vector2(144, 104), "keg2", "", "barrel_small")
	_keg(Vector2(135, 104), "keg3", "water", "barrel_small")
	art_prop("interior/firewood", Vector2(128, 60))
	# Food on the table tops (sorted in front of the table, drawn up on it).
	pickup(WENDEL_TABLE + Vector2(-8, 1), "stew", "stew1", 7.0)
	pickup(Vector2(58, 97), "bread", "bread1", 8.0)
	pickup(Vector2(70, 97), "water", "water1", 8.0)
	trigger(Vector2(78, 106), "door", "Leave the tavern", {"level": "village", "spawn": "tavern_door"})

	# Hilda wipes the bar (placeholder art: a barkeep's wiping loop, drawn up on the counter).
	seat.npc = npc({"id": "hilda", "display_name": "Hilda the Barkeep", "dialogue_id": "hilda", "position": HILDA,
		"frames": _frames("barkeep"), "frame_fps": 4.0, "sprite_offset": HILDA_ART, "art_px": art_px,
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("7a3a3a"),
		"angry_lines": ["OUT. Now.", "I've thrown out bigger than you!"]})
	# Wendel over his soup, behind the table (sorted just in front of it, drawn up on it).
	npc({"id": "wendel", "display_name": "Old Wendel", "dialogue_id": "wendel", "position": WENDEL_TABLE + Vector2(0, 1),
		"frames": _frames("wendel"), "frame_fps": 3.0, "sprite_offset": WENDEL_ART, "art_px": art_px,
		"temper": "flee", "max_hp": 25.0, "body_color": Color("5a5a3a"),
		"flee_lines": ["Not again!", "I'm too sober for this!"]})


func _frames(who: String) -> Array:
	return range(5).map(func(i): return "res://assets/world/inn_people/%s_%d.png" % [who, i])


## A keg that can be punched apart (and may hold something).
func _keg(pos: Vector2, id: String, drop: String, art: String) -> void:
	var b := Breakable.new()
	b.position = pos
	b.id = level_id + ":" + id
	b.drop = drop
	b.size = Vector2(8, 6)
	b.art_width = prop_width("interior/" + art)
	b.texture = load("res://assets/world/interior/%s.png" % art)
	entities.add_child(b)


## The bar stool facing Hilda: using it talks to her across the counter.
class BarSeat extends Node2D:
	var npc: Npc

	func _ready() -> void:
		add_to_group("interactable")

	func can_interact() -> bool:
		return npc != null and is_instance_valid(npc) and npc.can_interact()

	func hint() -> String:
		return "Talk to " + npc.display_name

	func interact(player: Player) -> void:
		npc.interact(player)
