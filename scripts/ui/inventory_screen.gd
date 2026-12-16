extends Control
## The character screen (I or Tab): stats on the left, the pack on the right, and
## the selected item's description underneath. The game pauses while it is open.
## Fatigue and the clock stay hidden here too. Look and colors come from UiSkin.
## The hero's journal (data/journal.json) is always in the pack; [E] on it opens
## a page reader over the screen, [A]/[D] turn pages.

signal closed

const SIZE := Vector2(400, 214)
const JOURNAL_PATH := "res://data/journal.json"

var player: Player
var main: Node  # for the current objective
var _stats: VBoxContainer
var _list: VBoxContainer
var _desc: Label
var _quest: Label
var _items: Array = []  # [name, description]
var _selected := 0
var _journal := {}
var _reader: Panel
var _panel: Panel
var _page_title: Label
var _page_text: Label
var _page_no: Label
var _page := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	hide()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)
	var panel := Panel.new()
	panel.position = (Vector2(480, 270) - SIZE) / 2
	panel.size = SIZE
	panel.add_theme_stylebox_override("panel", UiSkin.panel_style())
	panel.draw.connect(func(): UiSkin.draw_corners(panel, Rect2(Vector2.ZERO, SIZE)))
	add_child(panel)
	_panel = panel

	var title := UiSkin.heading("THE HERO")
	title.position = Vector2(10, 4)
	panel.add_child(title)
	_stats = _column(panel, Vector2(10, 20), 170)
	var pack := UiSkin.heading("PACK")
	pack.position = Vector2(200, 4)
	panel.add_child(pack)
	_list = _column(panel, Vector2(200, 20), 190)
	panel.add_child(_rule(Vector2(10, 110), SIZE.x - 20))
	_desc = _wrapped(panel, Vector2(10, 115), Vector2(SIZE.x - 20, 50))
	panel.add_child(_rule(Vector2(10, 166), SIZE.x - 20))
	_quest = _wrapped(panel, Vector2(10, 170), Vector2(SIZE.x - 20, 30))
	_quest.add_theme_color_override("font_color", UiSkin.MUTED)
	var keys := Label.new()
	keys.text = "[W/S] Choose    [E] Read / Use    [I] Close"
	keys.position = Vector2(10, SIZE.y - 15)
	keys.size = Vector2(SIZE.x - 20, 12)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	keys.add_theme_font_size_override("font_size", 8)
	keys.add_theme_color_override("font_color", UiSkin.MUTED)
	panel.add_child(keys)
	_build_reader()


func _build_reader() -> void:
	var file := FileAccess.open(JOURNAL_PATH, FileAccess.READ)
	_journal = JSON.parse_string(file.get_as_text()) if file else {}
	_reader = Panel.new()
	_reader.position = (Vector2(480, 270) - SIZE) / 2
	_reader.size = SIZE
	_reader.add_theme_stylebox_override("panel", UiSkin.panel_style())
	_reader.draw.connect(func(): UiSkin.draw_corners(_reader, Rect2(Vector2.ZERO, SIZE)))
	_reader.hide()
	add_child(_reader)
	_page_title = UiSkin.heading("")
	_page_title.position = Vector2(10, 4)
	_reader.add_child(_page_title)
	_reader.add_child(_rule(Vector2(10, 18), SIZE.x - 20))
	_page_text = _wrapped(_reader, Vector2(10, 22), Vector2(SIZE.x - 20, SIZE.y - 42))
	_page_no = Label.new()
	_page_no.position = Vector2(10, SIZE.y - 15)
	_page_no.size = Vector2(SIZE.x - 20, 12)
	_page_no.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_page_no.add_theme_font_size_override("font_size", 8)
	_page_no.add_theme_color_override("font_color", UiSkin.MUTED)
	_reader.add_child(_page_no)


## Opens or closes the journal over the character screen.
func _read(on: bool) -> void:
	if on:
		_show_page()
	_reader.visible = on
	_panel.visible = not on


func _show_page() -> void:
	var pages: Array = _journal.get("pages", [])
	_page_title.text = str(pages[_page][0]).to_upper()
	_page_text.text = pages[_page][1]
	_page_no.text = "Page %d of %d    [A/D] Turn page    [E] Close journal" % [_page + 1, pages.size()]


func open() -> void:
	_read(false)
	_build_items()
	_selected = 0
	_fill_stats()
	_refresh()
	if main and main.has_method("objective"):
		_quest.text = "Quest: " + main.objective()
	show()


func _build_items() -> void:
	_items.clear()
	if _journal.has("pages"):
		_items.append([_journal.title, _journal.description, "journal"])
	for key in GameState.ITEMS:
		if GameState.has_flag(key):
			_items.append(GameState.ITEMS[key])
	var trophies := int(GameState.flags.get("trophies", 0))
	if trophies > 0:
		_items.append(["Demon weapons (%d)" % trophies,
			"Too heavy to swing, too ugly to sell. They will look great over the tavern fireplace."])
	var food := GameState.food()
	for kind in Pickup.KINDS:
		if int(food.get(kind, 0)) > 0:
			var info: Dictionary = Pickup.KINDS[kind]
			_items.append(["%s x%d" % [info.name, int(food[kind])],
				info.desc + ("\n[E] " + ("Drink" if kind == "water" else "Eat") if Pickup.edible(kind) else ""),
				"food:" + kind if Pickup.edible(kind) else "carried"])


## Eats or drinks one carried item (the effect starts when the game resumes).
func _eat(kind: String) -> void:
	var info: Dictionary = Pickup.KINDS[kind]
	player.consume(info.seconds, info.heal)
	GameState.add_food(kind, -1)
	_build_items()
	_selected = mini(_selected, _items.size() - 1)
	_refresh()


func close() -> void:
	_read(false)
	hide()
	closed.emit()


func is_open() -> bool:
	return visible


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if _reader.visible:
		var pages: int = _journal.pages.size()
		if event.is_action("move_left") or event.is_action("move_up"):
			_page = maxi(_page - 1, 0)
			_show_page()
		elif event.is_action("move_right") or event.is_action("move_down"):
			_page = mini(_page + 1, pages - 1)
			_show_page()
		elif event.is_action("interact") or event.is_action("ui_accept") or event.is_action("pause"):
			_read(false)
		elif event.is_action("inventory"):
			close()
		get_viewport().set_input_as_handled()
		return
	if event.is_action("inventory") or event.is_action("pause"):
		close()
	elif event.is_action("move_up") and _items:
		_selected = wrapi(_selected - 1, 0, _items.size())
		_refresh()
	elif event.is_action("move_down") and _items:
		_selected = wrapi(_selected + 1, 0, _items.size())
		_refresh()
	elif (event.is_action("interact") or event.is_action("ui_accept")) and _items \
			and _items[_selected].size() > 2 and _items[_selected][2] == "journal":
		_read(true)
	elif (event.is_action("interact") or event.is_action("ui_accept")) and _items \
			and _items[_selected].size() > 2 and str(_items[_selected][2]).begins_with("food:"):
		_eat(str(_items[_selected][2]).trim_prefix("food:"))
	else:
		return
	get_viewport().set_input_as_handled()


func _fill_stats() -> void:
	for c in _stats.get_children():
		c.queue_free()
	var sword := GameState.has_flag("has_masters_sword")
	var rows := [
		["Health", "%d / %d" % [ceili(player.hp), int(player.max_hp)]],
		["Stamina", "%d / %d" % [int(player.stamina), int(player.max_stamina)]],
		["Weapon", "Master's sword" if sword else "Bare fists"],
		["Attack", str(int(Player.SWORD_DAMAGE if sword else Player.PUNCH_DAMAGE))],
		["Demons bested", str(GameState.killed_demons.size())],  # soul points stay hidden
	]
	for r in rows:
		var line := HBoxContainer.new()
		var name := Label.new()
		name.text = r[0]
		name.custom_minimum_size.x = 76
		name.add_theme_color_override("font_color", UiSkin.MUTED)
		var value := Label.new()
		value.text = r[1]
		value.add_theme_color_override("font_color", UiSkin.TEXT)
		line.add_child(name)
		line.add_child(value)
		_stats.add_child(line)


func _refresh() -> void:
	for c in _list.get_children():
		c.queue_free()
	if _items.is_empty():
		var none := Label.new()
		none.text = "Nothing but pocket lint."
		none.add_theme_color_override("font_color", UiSkin.MUTED)
		_list.add_child(none)
		_desc.text = ""
		return
	for i in _items.size():
		var l := Label.new()
		l.text = ("> " if i == _selected else "  ") + str(_items[i][0])
		l.add_theme_color_override("font_color", UiSkin.SELECTED if i == _selected else UiSkin.MUTED)
		_list.add_child(l)
	_desc.text = str(_items[_selected][1])


func _column(parent: Control, pos: Vector2, width: float) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = pos
	box.custom_minimum_size.x = width
	box.add_theme_constant_override("separation", 0)
	parent.add_child(box)
	return box


func _wrapped(parent: Control, pos: Vector2, size_: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size_
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", UiSkin.TEXT)
	parent.add_child(l)
	return l


func _rule(pos: Vector2, width: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = UiSkin.FRAME_DARK
	r.position = pos
	r.size = Vector2(width, 1)
	return r
