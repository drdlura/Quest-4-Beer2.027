extends Node
## Saves and loads the game as JSON in user:// (on Windows:
## %APPDATA%/Godot/app_userdata/Quest for Beer 2.027/). Autoloaded as `SaveManager`.

const SAVE_PATH := "user://save_%d.json"
const SAVE_VERSION := 1


func save_game(slot: int = 0) -> bool:
	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"game": GameState.to_dict(),
		# Player position, inventory and scene are added in the vertical slice.
	}
	var file := FileAccess.open(SAVE_PATH % slot, FileAccess.WRITE)
	if file == null:
		push_error("Could not save: %s" % FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


func load_game(slot: int = 0) -> bool:
	if not has_save(slot):
		return false
	var file := FileAccess.open(SAVE_PATH % slot, FileAccess.READ)
	var data = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Save file is corrupt.")
		return false
	GameState.from_dict(data.get("game", {}))
	return true


func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists(SAVE_PATH % slot)
