extends Level
## The Empty Tankard, Barleyford's tavern. Out of beer, which is the whole problem.

const WENDEL_TABLE := Vector2(223, 166)
const WENDEL_ART := Vector2(0, -13)  # his bowl rests on the table top
const HILDA_ART := Vector2(0, 31)  # her hands rest on the counter


func build() -> void:
	level_id = "tavern"
	size = Vector2(320, 274)
	outdoor = false
	spawns = {"door": Vector2(157, 204)}
	art_ground("res://assets/world/tavern_interior.png")
	# Walls, stairs, fireplace and bar, traced from the painting (320x274 units).
	for r in [Rect2(0, 0, 320, 72), Rect2(0, 0, 18, 274), Rect2(303, 0, 17, 274), Rect2(0, 217, 320, 57),
			Rect2(0, 0, 72, 169), Rect2(189, 53, 89, 60), Rect2(87, 92, 98, 42)]:
		wall(r)
	_keg(Vector2(286, 190), "keg1", "", "barrel")
	_keg(Vector2(286, 206), "keg2", "", "barrel_small")
	_keg(Vector2(268, 206), "keg3", "water", "barrel_small")
	# Tables and stools (interior sheet). Wendel sits at the first one.
	art_prop("interior/table_long", WENDEL_TABLE, Vector2(30, 8))
	art_prop("interior/stool_low", WENDEL_TABLE + Vector2(24, 2), Vector2(8, 4))
	art_prop("interior/table_long", Vector2(118, 196), Vector2(30, 8))
	art_prop("interior/stool_low", Vector2(96, 198), Vector2(8, 4))
	art_prop("interior/stool_small", Vector2(140, 198), Vector2(8, 4))
	art_prop("interior/barrel_stack", Vector2(288, 160), Vector2(26, 8))
	pickup(Vector2(246, 178), "stew", "stew1")
	pickup(Vector2(118, 202), "bread", "bread1")
	pickup(Vector2(60, 200), "water", "water1")
	trigger(Vector2(157, 213), "door", "Leave the tavern", {"level": "village", "spawn": "tavern_door"})

	# Hilda wipes the bar (placeholder art: a barkeep's wiping loop, drawn up on the counter).
	npc({"id": "hilda", "display_name": "Hilda the Barkeep", "dialogue_id": "hilda", "position": Vector2(136, 84),
		"frames": _frames("barkeep"), "frame_fps": 4.0, "sprite_offset": HILDA_ART,
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("7a3a3a"),
		"angry_lines": ["OUT. Now.", "I've thrown out bigger than you!"]})
	# Wendel over his soup, behind the table (sorted just in front of it, drawn up on it).
	npc({"id": "wendel", "display_name": "Old Wendel", "dialogue_id": "wendel", "position": WENDEL_TABLE + Vector2(0, 1),
		"frames": _frames("wendel"), "frame_fps": 3.0, "sprite_offset": WENDEL_ART,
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
	b.size = Vector2(14, 12)
	b.texture = load("res://assets/world/interior/%s.png" % art)
	entities.add_child(b)
