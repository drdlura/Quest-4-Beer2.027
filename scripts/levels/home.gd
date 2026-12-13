extends Level
## The hero's small house. The bed is where you sleep (8 hours) and save.

func build() -> void:
	level_id = "home"
	size = Vector2(192, 144)
	outdoor = false
	spawns = {"door": Vector2(96, 126), "bed": Vector2(30, 76)}
	ground(Rect2(Vector2.ZERO, size), Color("4e3e32"))
	for y in range(26, 144, 10):
		ground(Rect2(0, y, 192, 1), Color("40322a"))
	block(Rect2(0, 0, 192, 12), Color("3a3430"), Color("2a2420"), 12)  # back wall
	block(Rect2(14, 30, 28, 34), Color("5a3a2a"), Color("7a2a2a"), 6)  # bed
	block(Rect2(16, 30, 24, 8), Color("5a3a2a"), Color("d8d0c0"), 0)   # pillow
	trigger(Vector2(28, 70), "sleep", "Sleep (8 hours) and save")
	block(Rect2(110, 50, 32, 16), Color("5a3a22"), Color("7a5232"), 6)  # table
	crate(Vector2(170, 40), "crate", "bread")
	block(Rect2(66, 12, 4, 10), Color("5a4630"), Color("6a5438"), 0)  # empty tool hook
	trigger(Vector2(68, 30), "read", "Look at the tool hooks", {"text":
		"Three hooks, all empty. Grandpa's letter promised a fresh start in the country. " +
		"It said nothing about a hoe, a watering can or a single square foot of field to use them on."})
	pickup(Vector2(126, 76), "water", "water")
	trigger(Vector2(96, 138), "door", "Go outside", {"level": "village", "spawn": "home_door"})
