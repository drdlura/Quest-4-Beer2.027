class_name Pickup
extends Node2D
## Food or drink. Use it (E) to eat or drink on the spot, which gives a burst of
## very fast stamina regen and a little healing, or take it (F) to carry it and use
## it later from the pack (I). Carried food is GameState.food.

const KINDS := {
	"bread": {"name": "Bread", "seconds": 1.5, "heal": 10.0, "art": "interior/bread_plate", "width": 10.0,
		"desc": "A heel of brown bread. Chewy enough to count as exercise."},
	"water": {"name": "Mug of water", "seconds": 1.0, "heal": 4.0, "art": "interior/tankard_pewter", "width": 6.0,
		"desc": "Water. In a beer mug. It feels like an insult to the mug."},
	"stew": {"name": "Bowl of stew", "seconds": 2.0, "heal": 25.0, "art": "interior/bowls_plates", "width": 12.0,
		"desc": "Hilda's stew. Nobody asks what is in it, and it still isn't beer."},
	"wheat": {"name": "Bundle of wheat", "art": "farm/sheaf", "width": 10.0, "edible": false,
		"desc": "Barley would have been more on theme. Still, somebody brews with this. Somewhere."},
}

var id := ""
var kind := "bread"
## Drawn this far up from its spot (food on a table top sorts in front of the table).
var lift := 0.0
var _tex: Texture2D


func _ready() -> void:
	if GameState.broken_objects.has(id):
		queue_free()
		return
	add_to_group("interactable")
	_tex = load("res://assets/world/%s.png" % KINDS[kind].art)


func hint() -> String:
	if not edible(kind):
		return "Take the " + KINDS[kind].name.to_lower()
	return ("Drink " if kind == "water" else "Eat ") + KINDS[kind].name.to_lower() + "    [F] Take"


static func edible(k: String) -> bool:
	return KINDS[k].get("edible", true)


func interact(player: Player) -> void:
	if not edible(kind):
		take()
		return
	var info: Dictionary = KINDS[kind]
	player.consume(info.seconds, info.heal)
	_gone()


## Puts it in the pack instead.
func take() -> void:
	GameState.add_food(kind)
	get_tree().call_group("hud", "toast", "Took the " + KINDS[kind].name.to_lower() + ".")
	_gone()


func _gone() -> void:
	GameState.broken_objects[id] = true
	queue_free()


func _draw() -> void:
	var w: float = KINDS[kind].width
	var size := _tex.get_size() * w / _tex.get_width()
	draw_texture_rect(_tex, Rect2(Vector2(-size.x / 2, -size.y - lift), size), false)
