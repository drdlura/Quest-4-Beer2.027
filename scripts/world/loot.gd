class_name Loot
extends Node2D
## Something a demon dropped: a sack of stolen supplies, or a major demon's weapon.
## Supplies go back to the town they came from. Weapons are trophies (for now).

var kind := "supplies"  # "supplies" or "weapon"
var town := ""
var weapon_name := "cleaver"


func _ready() -> void:
	add_to_group("interactable")


func hint() -> String:
	return "Pick up the stolen supplies" if kind == "supplies" else "Take the demon's " + weapon_name


func interact(_player: Player) -> void:
	var text := ""
	if kind == "supplies":
		Horde.return_supplies(town)
		text = "You haul the sack back toward %s's stores. Somebody will eat tonight." % town.capitalize()
	else:
		GameState.set_flag("trophies", int(GameState.flags.get("trophies", 0)) + 1)
		text = "You take the demon's %s. Far too heavy to swing, but it will look great over the tavern fireplace." % weapon_name
	get_tree().call_group("dialogue_ui", "message", text)
	queue_free()


func _draw() -> void:
	if kind == "supplies":
		draw_circle(Vector2(0, -4), 4.0, Color("a08458"))
		draw_rect(Rect2(-1, -9, 2, 2), Color("6a5438"))
	else:
		draw_line(Vector2(-6, -1), Vector2(4, -5), Color("5a4030"), 2.0)
		draw_rect(Rect2(3, -8, 6, 6), Color("9a9aa8"))
