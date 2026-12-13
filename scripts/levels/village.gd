extends Level
## Barleyford, the home village: the northwest corner of the overworld
## (scripts/levels/overworld.gd builds the rest on top of this).
## Placeholder layout: tavern and square in the middle, the hero's house to the
## west, the smithy and fields to the east, the distributor's yard to the southeast,
## and the East Road leaving the map on the right.

const GRASS := Color("3d5233")
const ROAD := Color("6b5a44")
const COBBLE := Color("5c5850")

var _town := Vector2.ZERO  # Barleyford's offset in the overworld


func build() -> void:
	level_id = "village"
	_town = origin
	size = Vector2(960, 640)
	outdoor = true
	spawns = {
		"start": Vector2(160, 300),
		"home_door": Vector2(160, 296),
		"tavern_door": Vector2(456, 262),
	}
	ground(Rect2(Vector2.ZERO, size), GRASS)
	speckle(Rect2(Vector2.ZERO, size), GRASS.darkened(0.2), 900, 3)
	speckle(Rect2(Vector2.ZERO, size), GRASS.lightened(0.12), 400, 4)
	# Fields to the northeast.
	ground(Rect2(700, 90, 230, 180), Color("4a4630"))
	for y in range(98, 262, 12):
		ground(Rect2(708, y, 214, 3), Color("3a3624"))
	# Roads.
	ground(Rect2(0, 300, 960, 32), ROAD)
	ground(Rect2(440, 112, 32, 190), ROAD)
	ground(Rect2(560, 330, 32, 90), ROAD)
	ground(Rect2(380, 252, 160, 120), COBBLE)
	speckle(Rect2(380, 252, 160, 120), COBBLE.darkened(0.25), 160, 5)
	speckle(Rect2(0, 300, 960, 32), ROAD.darkened(0.2), 200, 6)
	# Distributor's yard.
	ground(Rect2(690, 400, 220, 170), Color("57483a"))

	# Buildings.
	building(Rect2(400, 178, 112, 64), Color("4a3a30"), Color("5c2a2a"), 56,
		"Enter the Empty Tankard", {"level": "tavern", "spawn": "door"})
	building(Rect2(120, 222, 80, 56), Color("4c4640"), Color("3a3a4c"), 40,
		"Enter your house", {"level": "home", "spawn": "door"})
	var chapel := building(Rect2(424, 30, 64, 72), Color("6a6a72"), Color("2c2c38"), 32)
	chapel.windows = false
	trigger(Vector2(456, 108), "read", "Try the chapel door",
		{"text": "The chapel door is locked. Someone has scratched 'NOT REAL' into the wood."})
	building(Rect2(600, 204, 80, 56), Color("4a3e34"), Color("3a3028"), 40)
	block(Rect2(604, 268, 20, 10), Color("3a3a3a"), Color("5a5a5a"), 6)  # anvil
	building(Rect2(240, 380, 72, 52), Color("4c4640"), Color("44323a"), 36)
	building(Rect2(120, 430, 72, 52), Color("4c4640"), Color("3a3a4c"), 36)
	building(Rect2(450, 420, 72, 52), Color("4c4640"), Color("4a3030"), 36)
	building(Rect2(740, 408, 96, 56), Color("4a3a2c"), Color("3c2e24"), 48)
	block(Rect2(452, 332, 16, 12), Color("4a4a50"), Color("22303a"), 6)  # well
	if GameState.has_flag("porter_back"):
		_wagon()
	else:
		GameState.porter_returned.connect(_porter_arrives)
	trigger(Vector2(930, 296), "read", "Read the signpost", {"text":
		"EAST ROAD - Gallowport, a day's walk.\nBelow, freshly painted: 'BEWARE OF DEMONS. And bandits. Mostly demons.'"})
	trigger(Vector2(420, 296), "read", "Read the notice board", {"text":
		"NOTICE: The beer delivery is LATE. Complaints to the distributor, not the barkeep. - Management"})

	# Breakables.
	crate(Vector2(712, 530), "crate1", "bread")
	crate(Vector2(728, 530), "crate2")
	crate(Vector2(712, 548), "crate3")
	crate(Vector2(880, 470), "barrel1", "water", true)
	crate(Vector2(896, 470), "barrel2", "", true)
	crate(Vector2(520, 250), "tavern_barrel", "", true)
	crate(Vector2(214, 282), "home_crate", "bread")

	# Trees along the edges and scattered.
	for x in range(8, 960, 26):
		tree(Vector2(x + (x % 3) * 3, 20 + (x % 5) * 2))
		tree(Vector2(x + (x % 4) * 2, 628 - (x % 3) * 3))
	for y in range(50, 600, 28):
		if y < 280 or y > 350:
			tree(Vector2(10 + (y % 4) * 3, y))
	for p in [Vector2(60, 140), Vector2(300, 120), Vector2(330, 160), Vector2(260, 520),
			Vector2(360, 560), Vector2(620, 540), Vector2(560, 120), Vector2(640, 150),
			Vector2(60, 560), Vector2(380, 460), Vector2(940, 600), Vector2(940, 560)]:
		tree(p)
	for x in range(690, 930, 16):  # yard fence (gap for the gate)
		if x < 760 or x > 800:
			block(Rect2(x, 394, 16, 4), Color("5a4230"), Color("6e5038"), 6)

	# People.
	npc({"id": "mara", "display_name": "Mara", "dialogue_id": "mara", "position": Vector2(340, 330),
		"temper": "flee", "wander_radius": 50.0, "body_color": Color("6a5a7a")})
	npc({"id": "bram", "display_name": "Bram the Smith", "dialogue_id": "bram", "position": Vector2(650, 284),
		"temper": "fight", "damage": 9.0, "max_hp": 60.0, "body_color": Color("4a4a4a"),
		"angry_lines": ["Wrong smith to punch, friend.", "Come here!"]})
	if GameState.has_flag("porter_back"):
		_osric(Vector2(780, 486))
	npc({"id": "aldous", "display_name": "Corporal Aldous", "dialogue_id": "aldous", "position": Vector2(912, 272),
		"temper": "fight", "damage": 8.0, "body_color": Color("5a5a6a"),
		"angry_lines": ["Stop right there, criminal scum!", "You've violated the law!"]})
	npc({"id": "ambrose", "display_name": "Brother Ambrose", "dialogue_id": "ambrose", "position": Vector2(490, 128),
		"temper": "flee", "wander_radius": 20.0, "body_color": Color("5a4630"),
		"flee_lines": ["Wololo!", "Have mercy!"]})
	# Low-level mobs: rats in the field. Passive until punched.
	for i in 3:
		npc({"id": "rat_%d" % i, "kind": Npc.Kind.MOB, "look": "rat", "position": Vector2(740 + i * 60, 140 + i * 30),
			"max_hp": 20.0, "damage": 4.0, "speed": 22.0, "chase_speed": 66.0, "wander_radius": 40.0,
			"body_size": Vector2(9, 5), "body_color": Color("5a4a3e"), "head_color": Color("7a6656")})


# --- The porter -------------------------------------------------------------------
## Osric starts the game away on an extra run to Gallowport (the hero and Wendel
## drank the Tankard dry) and comes back at midday, empty-handed and rattled.

func _osric(pos: Vector2) -> Npc:
	return npc({"id": "osric", "display_name": "Osric Dray", "dialogue_id": "osric", "position": pos,
		"temper": "flee", "body_color": Color("2e4a3a"), "flee_lines": ["Not the face!", "I bruise like fruit!"]})


func _wagon() -> void:
	block(Rect2(790, 500, 44, 16), Color("5a3c22"), Color("7a5432"), 8)


## Runs while this area is loaded: he hurries in off the East Road and home to his yard.
func _porter_arrives() -> void:
	var saved := origin
	origin = _town
	_wagon()
	var osric := _osric(Vector2(950, 316))
	osric.path = [Vector2(780, 316) + _town, Vector2(780, 486) + _town]
	origin = saved
	osric.say("Make way! MAKE WAY!", 3.0)
