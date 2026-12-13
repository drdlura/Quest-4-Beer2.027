extends Control
## Data-driven conversations (data/dialogue/<id>.json) and one-off messages.
## Pauses the game while open. Format:
## {
##   "name": "Old Wendel",
##   "start": [{"if": "heard_rumor", "goto": "again"}, {"goto": "hello"}],  # "goto": "start" re-picks
##   "nodes": {
##     "hello": {"text": "...", "options": [
##       {"text": "Main quest question", "goto": "rumor", "set": "heard_rumor"},
##       {"text": "Simulation question", "goto": "sim"},
##       {"text": "Goodbye.", "goto": "end"}]},
##     "sim": {"text_by_day": ["day 1", "day 2", "day 3", "day 4"], "options": [...]}
##   }
## }
## Conditions on start entries and options: "if" / "unless" (flag names), "min_day".
## Effects on nodes and options: "set" (flag name or list), "action" ("drink", "eat", or a
## story action Main handles: "demon_drop", "deal_accept").
## text_by_day is picked by town state, so lines escalate as the demons advance.
## Shorthand: an option can be ["text", "goto"] or ["text", "goto", {extra keys}].
## Nodes in data/dialogue/_common.json (e.g. "must") are shared by every NPC;
## an NPC's own node with the same id wins.
## Writing rules: chains go forward and end the talk; they don't loop back to "start".

## Emitted when the box closes (after a conversation or a message).
signal closed

const PATH := "res://data/dialogue/%s.json"
const COMMON := "_common"
const CHARS_PER_SEC := 70.0

var _cache := {}
var _data := {}
var _options: Array = []
var _selected := 0
var _typing := false
var _npc: Npc

var _name: Label
var _text: Label
var _option_box: VBoxContainer


func _ready() -> void:
	add_to_group("dialogue_ui")
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	var panel := Panel.new()
	panel.position = Vector2(8, 146)
	panel.size = Vector2(464, 120)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.08, 0.94)
	style.border_color = Color("8a7a5a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	_name = Label.new()
	_name.position = Vector2(8, 3)
	_name.add_theme_color_override("font_color", Color("e0c070"))
	panel.add_child(_name)
	_text = Label.new()
	_text.position = Vector2(8, 16)
	_text.size = Vector2(448, 48)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_text)
	_option_box = VBoxContainer.new()
	_option_box.position = Vector2(8, 66)
	_option_box.add_theme_constant_override("separation", 0)
	panel.add_child(_option_box)


## Starts the conversation of an NPC.
func open(npc: Npc) -> void:
	_npc = npc
	_data = _load(npc.dialogue_id)
	if _data.is_empty():
		return
	_name.text = _data.get("name", npc.display_name)
	_show()
	_goto("start")


## Shows a plain message (signs, sleeping, blacking out).
func message(text: String, title := "") -> void:
	_data = {"nodes": {"msg": {"text": text, "options": [{"text": "OK", "goto": "end"}]}}}
	_name.text = title
	_show()
	_goto("msg")


func is_open() -> bool:
	return visible


func _show() -> void:
	show()
	get_tree().paused = true


func _close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()


func _load(id: String) -> Dictionary:
	if not _cache.has(id):
		var parsed := _read(id)
		if parsed.is_empty():
			return {}
		var nodes: Dictionary = _read(COMMON).get("nodes", {}).duplicate(true)
		nodes.merge(parsed.get("nodes", {}), true)
		for node: Dictionary in nodes.values():
			if node.has("options"):
				node.options = node.options.map(_expand_option)
		parsed.nodes = nodes
		_cache[id] = parsed
	return _cache[id]


static func _read(id: String) -> Dictionary:
	var file := FileAccess.open(PATH % id, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Bad or missing dialogue file: " + id)
		return {}
	return parsed


## ["text", "goto", {extras}] -> {"text": ..., "goto": ..., extras...}
static func _expand_option(option: Variant) -> Dictionary:
	if option is Dictionary:
		return option
	var out := {"text": option[0], "goto": option[1] if option.size() > 1 else "end"}
	if option.size() > 2:
		out.merge(option[2])
	return out


func _passes(cond: Dictionary) -> bool:
	if cond.has("if") and not GameState.has_flag(cond["if"]):
		return false
	if cond.has("unless") and GameState.has_flag(cond["unless"]):
		return false
	return GameState.town_state() + 1 >= int(cond.get("min_day", 1))


func _apply(effects: Dictionary) -> void:
	var to_set: Variant = effects.get("set", [])
	for flag: String in (to_set if to_set is Array else [to_set]):
		GameState.set_flag(flag)
	var player := get_tree().get_first_node_in_group("player") as Player
	match effects.get("action", ""):
		"drink":
			player.consume(1.0, 4.0)
		"eat":
			player.consume(2.0, 20.0)
		"":
			pass
		var other:  # story actions (demons, devil deals) are handled by Main
			get_tree().call_group("main", "on_dialogue_action", other, _npc)


func _goto(node_id: String) -> void:
	if node_id == "start":  # re-pick the opening node from the "start" rules
		for entry in _data.get("start", [{"goto": "hello"}]):
			if _passes(entry):
				node_id = entry.goto
				break
	if node_id == "end" or not _data.nodes.has(node_id):
		_close()
		return
	var node: Dictionary = _data.nodes[node_id]
	_apply(node)
	var text: String = node.get("text", "")
	if node.has("text_by_day"):
		var lines: Array = node.text_by_day
		text = lines[clampi(GameState.town_state(), 0, lines.size() - 1)]
	_text.text = text
	_text.visible_ratio = 0.0
	_typing = true
	_options = node.get("options", [{"text": "Goodbye.", "goto": "end"}]).filter(_passes)
	_selected = 0
	_refresh_options()


func _refresh_options() -> void:
	for child in _option_box.get_children():
		child.queue_free()
	if _typing:
		return
	for i in _options.size():
		var label := Label.new()
		label.text = ("> " if i == _selected else "   ") + _options[i].text
		label.add_theme_color_override("font_color", Color("f0e0b0") if i == _selected else Color("9a9080"))
		_option_box.add_child(label)


func _process(delta: float) -> void:
	if _typing:
		var total := maxf(_text.get_total_character_count(), 1.0)
		_text.visible_ratio += CHARS_PER_SEC * delta / total
		if _text.visible_ratio >= 1.0:
			_finish_typing()


func _finish_typing() -> void:
	_text.visible_ratio = 1.0
	_typing = false
	_refresh_options()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		if event.is_action("interact") or event.is_action("ui_accept"):
			_finish_typing()
		return
	if event.is_action("move_up"):
		_selected = wrapi(_selected - 1, 0, _options.size())
		_refresh_options()
	elif event.is_action("move_down"):
		_selected = wrapi(_selected + 1, 0, _options.size())
		_refresh_options()
	elif event.is_action("interact") or event.is_action("ui_accept"):
		var choice: Dictionary = _options[_selected]
		_apply(choice)
		_goto(choice.get("goto", "end"))
	elif event.is_action("pause"):
		_close()
