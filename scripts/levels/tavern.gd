extends Level
## The Empty Tankard, Barleyford's tavern. Out of beer, which is the whole problem.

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
	crate(Vector2(286, 190), "keg1", "", true)
	crate(Vector2(286, 206), "keg2", "", true)
	crate(Vector2(270, 206), "keg3", "water", true)
	# Tables (placeholders until there is table art).
	block(Rect2(205, 150, 36, 16), Color("5a3a22"), Color("7a5232"), 6)
	block(Rect2(100, 180, 36, 16), Color("5a3a22"), Color("7a5232"), 6)
	pickup(Vector2(223, 172), "stew", "stew1")
	pickup(Vector2(118, 202), "bread", "bread1")
	pickup(Vector2(60, 200), "water", "water1")
	trigger(Vector2(157, 213), "door", "Leave the tavern", {"level": "village", "spawn": "tavern_door"})

	npc({"id": "hilda", "display_name": "Hilda the Barkeep", "dialogue_id": "hilda", "position": Vector2(136, 84),
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("7a3a3a"),
		"angry_lines": ["OUT. Now.", "I've thrown out bigger than you!"]})
	npc({"id": "wendel", "display_name": "Old Wendel", "dialogue_id": "wendel", "position": Vector2(200, 130),
		"temper": "flee", "max_hp": 25.0, "body_color": Color("5a5a3a"),
		"flee_lines": ["Not again!", "I'm too sober for this!"]})
