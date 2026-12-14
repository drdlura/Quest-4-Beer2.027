extends Level
## Barleyford, the home village: the west end of the overworld
## (scripts/levels/overworld.gd places it at BF and builds the rest around it).
## Art test: painted ground (assets/world/barleyford_ground.png) with painted
## buildings placed on its empty lots. Coordinates are local, 1008x567 units.
## The East Road leaves the east edge at y 367.

const GRASS := Color("3d5233")
const ROAD := Color("6b5a44")
const COBBLE := Color("5c5850")
const SIZE := Vector2(1008, 567)
const EAST_ROAD_Y := 367.0
## Where raiders come for supplies (overworld.gd puts the stockpile here).
const STOCKPILE := Vector2(560, 392)
## Fires when the town is overrun.
const FIRE_SPOTS := [Vector2(128, 172), Vector2(300, 345), Vector2(710, 352), Vector2(508, 532), Vector2(904, 172)]
const TAVERN := "res://assets/world/tavern.png"
const COTTAGE := "res://assets/world/cottage.png"
const SMITHY := "res://assets/world/smithy.png"
const PORTER_HOUSE := "res://assets/world/porter_house.png"
## Osric's spot outside his yard once he is back from Gallowport. Keep it below his
## house's base line (y 492), or y-sorting draws him behind the painted house.
const OSRIC_HOME := Vector2(519, 510)
## His walk in: off the road, down the lane past the square, round to his yard gate
## on the south side.
const OSRIC_PATH := [Vector2(367, EAST_ROAD_Y), Vector2(367, 556), Vector2(OSRIC_HOME.x, 556), OSRIC_HOME]

var _town := Vector2.ZERO  # Barleyford's offset in the overworld


func build() -> void:
	level_id = "village"
	_town = origin
	size = SIZE
	outdoor = true
	spawns = {
		"start": Vector2(136, 168),
		"home_door": Vector2(136, 168),
		"tavern_door": Vector2(261, 344),
	}
	art_ground("res://assets/world/barleyford_ground.png")

	# Buildings, each on its lot in the painted ground.
	art_building(TAVERN, Vector2(261, 330), 136, 0, "Enter the Empty Tankard", {"level": "tavern", "spawn": "door"})
	art_building(COTTAGE, Vector2(128, 156), 112, 8, "Enter your house", {"level": "home", "spawn": "door"})
	art_building(COTTAGE, Vector2(480, 159), 112)
	trigger(Vector2(488, 165), "read", "Knock at the cottage door",
		{"text": "Nobody answers. Someone has scratched 'NOT REAL' into the wood."})
	art_building(COTTAGE, Vector2(714, 175), 112)
	art_building(COTTAGE, Vector2(904, 155), 112)
	art_building(SMITHY, Vector2(712, 338), 140)
	art_building(COTTAGE, Vector2(909, 335), 112)
	art_building(COTTAGE, Vector2(223, 510), 120)
	art_building(PORTER_HOUSE, Vector2(515, 492), 170, 0, "", {}, 0.7, 43)  # Osric's house, stables and yard
	art_building(COTTAGE, Vector2(871, 495), 76)  # shed
	block(Rect2(357, 360, 20, 12), Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, "invisible")  # well

	if not GameState.has_flag("porter_back"):
		GameState.porter_returned.connect(_porter_arrives)

	# The stream: solid except at the two bridges.
	for r in [Rect2(793, 0, 28, 176), Rect2(793, 223, 28, 126), Rect2(793, 396, 28, 171)]:
		wall(r)

	trigger(Vector2(995, 400), "read", "Read the signpost", {"text":
		"EAST ROAD - Gallowport, a day's walk.\nBelow, freshly painted: 'BEWARE OF DEMONS. And bandits. Mostly demons.'"})
	trigger(Vector2(310, 350), "read", "Read the notice board", {"text":
		"NOTICE: The beer delivery is LATE. Complaints to the distributor, not the barkeep. - Management"})

	# Breakables.
	crate(Vector2(450, 505), "crate1", "bread")
	crate(Vector2(466, 505), "crate2")
	crate(Vector2(450, 520), "crate3")
	crate(Vector2(482, 520), "barrel1", "water", true)
	crate(Vector2(498, 520), "barrel2", "", true)
	crate(Vector2(176, 152), "home_crate", "bread")

	# People.
	npc({"id": "mara", "display_name": "Mara", "dialogue_id": "mara", "position": Vector2(330, 400),
		"temper": "flee", "wander_radius": 50.0, "body_color": Color("6a5a7a")})
	npc({"id": "bram", "display_name": "Bram the Smith", "dialogue_id": "bram", "position": Vector2(760, 356),
		"temper": "fight", "damage": 9.0, "max_hp": 60.0, "body_color": Color("4a4a4a"),
		"angry_lines": ["Wrong smith to punch, friend.", "Come here!"]})
	if GameState.has_flag("porter_back"):
		_osric(OSRIC_HOME)
	npc({"id": "aldous", "display_name": "Corporal Aldous", "dialogue_id": "aldous", "position": Vector2(970, 382),
		"temper": "fight", "damage": 8.0, "body_color": Color("5a5a6a"),
		"angry_lines": ["Stop right there, criminal scum!", "You've violated the law!"]})
	npc({"id": "ambrose", "display_name": "Brother Ambrose", "dialogue_id": "ambrose", "position": Vector2(480, 200),
		"temper": "flee", "wander_radius": 20.0, "body_color": Color("5a4630"),
		"flee_lines": ["Wololo!", "Have mercy!"]})
	# Low-level mobs: rats in the vegetable patch. Passive until punched.
	for i in 3:
		npc({"id": "rat_%d" % i, "kind": Npc.Kind.MOB, "look": "rat", "position": Vector2(240 + i * 40, 80 + i * 25),
			"max_hp": 20.0, "damage": 4.0, "speed": 22.0, "chase_speed": 66.0, "wander_radius": 30.0,
			"body_size": Vector2(9, 5), "body_color": Color("5a4a3e"), "head_color": Color("7a6656")})


# --- The porter -------------------------------------------------------------------
## Osric starts the game away on an extra run to Gallowport (the hero and Wendel
## drank the Tankard dry). He turns back when he sees the portal's light, is jumped
## at the crossroads (his wagon lies there, see overworld.gd) and runs home on foot
## at 10:00, rattled. He asks the hero to save his animals in the pasture.

func _osric(pos: Vector2) -> Npc:
	return npc({"id": "osric", "display_name": "Osric Dray", "dialogue_id": "osric", "position": pos,
		"temper": "flee", "body_color": Color("2e4a3a"), "flee_lines": ["Not the face!", "I bruise like fruit!"]})


## Runs while this area is loaded: he runs in off the East Road and home to his yard.
func _porter_arrives() -> void:
	var saved := origin
	origin = _town
	var osric := _osric(Vector2(995, EAST_ROAD_Y))
	osric.path = OSRIC_PATH.map(func(p): return p + _town)
	origin = saved
	osric.say("DEMONS! At the crossroads! DEMONS!", 3.0)
