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
##
## NPC memory (townsfolk only, kept in GameState.npc_memory and saved):
## - Every node the player has seen is remembered. A greeting never offers a branch
##   the player has already been down (mark an option "repeat": true to keep it, e.g.
##   asking for a drink). Inside a chain, options already heard are drawn dimmer.
## - Coming back to a greeting you've heard (text_by_day greetings: heard today) gives
##   "You're back?" plus the last main-quest line this NPC said under this greeting
##   (the last node with a NO -> "must" option), or else the last thing they said. Its options are OK (ends
##   the talk) and the branches not yet used. Once every branch is used: OK or NO,
##   and NO is the "But thou must!" loop.
## - A greeting picked by "start" that you haven't heard (the story moved on) plays
##   in full, minus the branches already used.
## - Leaving mid-chain (Esc) is remembered, and the next greeting offers to pick up
##   where you left off.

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
var _mem := {}          # this NPC's memory (empty for demons, devils and messages)
var _greeting := false  # the next node shown is the opening line
var _resume := ""       # node to offer picking up from
var _greeting_id := ""  # the greeting this talk opened with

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
	panel.add_theme_stylebox_override("panel", UiSkin.panel_style())
	panel.draw.connect(func(): UiSkin.draw_corners(panel, Rect2(Vector2.ZERO, panel.size)))
	add_child(panel)
	_name = Label.new()
	_name.position = Vector2(8, 3)
	_name.add_theme_color_override("font_color", UiSkin.TITLE)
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
	_mem = _memory(npc)
	_resume = _mem.get("resume", "")
	_greeting = true
	_show()
	_goto("start")
	if not _mem.is_empty():
		_mem.talks = int(_mem.get("talks", 0)) + 1
		_mem.day = GameState.day


## Shows a plain message (signs, sleeping, blacking out).
func message(text: String, title := "") -> void:
	_data = {"nodes": {"msg": {"text": text, "options": [{"text": "OK", "goto": "end"}]}}}
	_name.text = title
	_mem = {}
	_greeting = false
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
	var greeting := _greeting
	_greeting = false
	if not _mem.is_empty():
		var seen: Dictionary = _mem.get("seen", {})
		if greeting:
			_greeting_id = node_id
			node = _greeting_node(node_id, node, seen)
		else:
			if _mid_chain(node):  # remember a chain left halfway, forget it once one is finished
				_mem.resume = node_id
			else:
				_mem.erase("resume")
			if node_id != "must":
				_mem.last = node_id
				if node.get("options", []).any(func(o): return o.goto == "must"):
					_mem.last_main = node_id
					_mem.last_main_greeting = _greeting_id
		seen[node_id] = true
		_mem.seen = seen
	_apply(node)
	_show_node(node)
	if greeting and _resume != "" and _resume != node_id and _data.nodes.has(_resume) and _options.size() > 1:
		_options.insert(_options.size() - 1, {"text": "About what you were saying before...", "goto": _resume})
		_refresh_options()


## The opening line for someone the player has talked to before (see the header).
func _greeting_node(node_id: String, node: Dictionary, seen: Dictionary) -> Dictionary:
	var greeted: Dictionary = _mem.get("greeted", {})
	var heard := greeted.has(node_id) and (not node.has("text_by_day") or int(greeted[node_id]) == GameState.day)
	greeted[node_id] = GameState.day
	_mem.greeted = greeted
	var options: Array = node.get("options", [])
	var unused := options.filter(func(o): return o.goto != "end" and o.goto != "must" \
		and not o.get("repeat", false) and not seen.has(o.goto))
	var repeat := options.filter(func(o): return o.get("repeat", false))
	# The last main-quest line, if it was said since the story last moved on
	# (same greeting); else the last thing said; else the greeting itself.
	var last: String = _mem.get("last", node_id)
	if _mem.get("last_main_greeting", "") == node_id:
		last = _mem.last_main
	if not heard or not _data.nodes.has(last):
		var fresh := node.duplicate()
		fresh.options = options.filter(func(o): return o.goto == "end" or o.get("repeat", false) or not seen.has(o.goto))
		return fresh
	var back := [{"text": "OK", "goto": "end"}] + unused + repeat
	if unused.filter(_passes).is_empty():
		back.append({"text": "NO", "goto": "must"})
	return {"text": "You're back? " + _node_text(_data.nodes[last]), "options": back}


static func _node_text(node: Dictionary) -> String:
	return _by_day(node.text_by_day) if node.has("text_by_day") else str(node.get("text", ""))


func _show_node(node: Dictionary) -> void:
	_text.text = _node_text(node)
	_text.visible_ratio = 0.0
	_typing = true
	_options = node.get("options", [{"text": "Goodbye.", "goto": "end"}]).filter(_passes)
	_selected = 0
	_refresh_options()


## A string, or a list picked by town state.
static func _by_day(lines: Variant) -> String:
	if lines is Array:
		return lines[clampi(GameState.town_state(), 0, lines.size() - 1)]
	return str(lines)


## A node in the middle of a chain: it has choices, and none of them ends the talk.
static func _mid_chain(node: Dictionary) -> bool:
	var options: Array = node.get("options", [])
	return not options.is_empty() and options.all(func(o): return o.goto != "end" and o.goto != "must")


static func _memory(npc: Npc) -> Dictionary:
	if npc.kind != Npc.Kind.HUMAN or npc.dialogue_id == "":
		return {}
	if not GameState.npc_memory.has(npc.dialogue_id):
		GameState.npc_memory[npc.dialogue_id] = {"seen": {}}
	return GameState.npc_memory[npc.dialogue_id]


func _refresh_options() -> void:
	for child in _option_box.get_children():
		child.queue_free()
	if _typing:
		return
	var seen: Dictionary = _mem.get("seen", {})
	for i in _options.size():
		var label := Label.new()
		label.text = ("> " if i == _selected else "   ") + _options[i].text
		var color := UiSkin.MUTED.darkened(0.3) if seen.has(_options[i].goto) else UiSkin.MUTED
		label.add_theme_color_override("font_color", UiSkin.SELECTED if i == _selected else color)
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
