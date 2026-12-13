extends Level
## The Empty Tankard, Barleyford's tavern. Out of beer, which is the whole problem.

func build() -> void:
	level_id = "tavern"
	size = Vector2(320, 208)
	outdoor = false
	spawns = {"door": Vector2(160, 188)}
	ground(Rect2(Vector2.ZERO, size), Color("5a4030"))
	for y in range(28, 208, 10):
		ground(Rect2(0, y, 320, 1), Color("4a3226"))
	ground(Rect2(144, 196, 32, 12), Color("3a2a1e"))  # doormat
	block(Rect2(0, 0, 320, 14), Color("3a2a22"), Color("2a1e18"), 14)  # back wall
	block(Rect2(268, 14, 36, 10), Color("4a4a4a"), Color("d0702a"), 10)  # fireplace
	# Bar counter with the barkeep behind it.
	block(Rect2(30, 60, 132, 12), Color("6a4628"), Color("8a5a32"), 8)
	crate(Vector2(46, 34), "keg1", "", true)
	crate(Vector2(62, 34), "keg2", "", true)
	crate(Vector2(78, 34), "keg3", "water", true)
	# Tables.
	block(Rect2(200, 86, 36, 16), Color("5a3a22"), Color("7a5232"), 6)
	block(Rect2(220, 140, 36, 16), Color("5a3a22"), Color("7a5232"), 6)
	block(Rect2(60, 130, 36, 16), Color("5a3a22"), Color("7a5232"), 6)
	pickup(Vector2(244, 160), "stew", "stew1")
	pickup(Vector2(100, 150), "bread", "bread1")
	pickup(Vector2(52, 150), "water", "water1")
	trigger(Vector2(160, 202), "door", "Leave the tavern", {"level": "village", "spawn": "tavern_door"})

	npc({"id": "hilda", "display_name": "Hilda the Barkeep", "dialogue_id": "hilda", "position": Vector2(100, 58),
		"temper": "fight", "damage": 8.0, "max_hp": 50.0, "body_color": Color("7a3a3a"),
		"angry_lines": ["OUT. Now.", "I've thrown out bigger than you!"]})
	npc({"id": "wendel", "display_name": "Old Wendel", "dialogue_id": "wendel", "position": Vector2(192, 108),
		"temper": "flee", "max_hp": 25.0, "body_color": Color("5a5a3a"),
		"flee_lines": ["Not again!", "I'm too sober for this!"]})
