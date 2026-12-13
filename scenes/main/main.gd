extends Node2D
## Placeholder entry scene. Shows the day clock so the project runs out of the box.
## Replaced by the title screen and overworld in the vertical slice.

const TOWN_STATE_NAMES := ["Normal", "Alarmed", "Overrun", "Destroyed"]

@onready var _label: Label = $UI/Label


func _ready() -> void:
	GameState.time_changed.connect(_on_time_changed)


func _on_time_changed(day: int, hour: float) -> void:
	_label.text = "Quest for Beer 2.027\nDay %d  %02d:%02d\nTown: %s" % [
		day, int(hour), int(fmod(hour, 1.0) * 60.0),
		TOWN_STATE_NAMES[GameState.town_state()],
	]
