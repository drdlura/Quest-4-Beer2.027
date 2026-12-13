class_name Pickup
extends Node2D
## Food or drink. Use it (E) to eat or drink on the spot, which gives a burst of
## very fast stamina regen and a little healing.

const KINDS := {
	"bread": {"name": "Bread", "seconds": 1.5, "heal": 10.0, "color": Color("c8964a")},
	"water": {"name": "Mug of water", "seconds": 1.0, "heal": 4.0, "color": Color("7aa6c8")},
	"stew": {"name": "Bowl of stew", "seconds": 2.0, "heal": 25.0, "color": Color("8a4a2a")},
}

var id := ""
var kind := "bread"


func _ready() -> void:
	if GameState.broken_objects.has(id):
		queue_free()
		return
	add_to_group("interactable")


func hint() -> String:
	return ("Drink " if kind == "water" else "Eat ") + KINDS[kind].name.to_lower()


func interact(player: Player) -> void:
	var info: Dictionary = KINDS[kind]
	player.consume(info.seconds, info.heal)
	GameState.broken_objects[id] = true
	queue_free()


func _draw() -> void:
	var c: Color = KINDS[kind].color
	draw_rect(Rect2(-3, -5, 6, 5), c)
	draw_rect(Rect2(-3, -5, 6, 5), c.darkened(0.5), false, 1.0)
