class_name Trigger
extends Node2D
## Something used with E that is not a character: doors, beds, signs.
## `action` is handled by Main ("door", "sleep" or "read").

var action := "door"
var label := ""
var data := {}  # door: {"level": id, "spawn": name}; read: {"text": ...}


func _ready() -> void:
	add_to_group("interactable")


func hint() -> String:
	return label


func interact(_player: Player) -> void:
	get_tree().call_group("main", "on_trigger", self)
