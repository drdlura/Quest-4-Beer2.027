extends Node
## Headless smoke test for the vertical slice:
##   godot --headless --path . res://tests/smoke_test.tscn
## Exits with code 1 if any check fails.

var _fails := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	get_tree().create_timer(60.0, true, false, true).timeout.connect(func(): print("TIMEOUT"); get_tree().quit(2))
	_run.call_deferred()


func _run() -> void:
	var gs: Node = GameState
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await _frames(2)
	main._start(false)
	await _frames(30)
	var player: Player = main.player
	_check(main.level.level_id == "village", "new game starts in the village")

	# Day/night: four 6-hour phases and a darker tint at night.
	gs.hour = 7.0
	_check(gs.phase() == gs.Phase.MORNING, "07:00 is morning")
	gs.hour = 13.0
	_check(gs.phase() == gs.Phase.DAY, "13:00 is day")
	gs.hour = 19.0
	_check(gs.phase() == gs.Phase.EVENING, "19:00 is evening")
	gs.hour = 26.0
	_check(gs.phase() == gs.Phase.NIGHT, "02:00 is night")
	_check(Daylight.outdoor_tint(2.0).v < Daylight.outdoor_tint(7.0).v
		and Daylight.outdoor_tint(7.0).v < Daylight.outdoor_tint(10.0).v
		and Daylight.outdoor_tint(10.0).v < Daylight.outdoor_tint(14.0).v, "night < early morning < late morning < day")
	gs.hour = 8.0

	# Stamina and hidden fatigue.
	var before := player.stamina
	_check(player.spend(Player.PUNCH_COST) and player.stamina < before, "punching costs stamina")
	player.fatigue = Player.FATIGUE_FULL * 5.0
	_check(is_equal_approx(player.fatigue_multiplier(), 10.0), "fatigue caps costs at 10x")
	player.rest()
	_check(player.fatigue == 0.0 and player.stamina == player.max_stamina, "sleeping resets fatigue")

	# Punching a rat makes it hostile.
	var rat: Npc
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "rat_0":
			rat = n
	_check(rat != null and rat.mood == "calm", "rats start passive")
	player.position = rat.position + Vector2(-10, 0)
	player.facing = Vector2.RIGHT
	await _frames(2)
	player.strike(Player.PUNCH_DAMAGE)
	_check(rat.mood == "hostile", "punched rat turns hostile")

	# A human who flees, and a demon that starts hostile.
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "mara":
			n.take_hit(5.0, player)
			_check(n.mood == "flee", "Mara flees when hit")
		if n is Npc and n.id == "bram":
			n.take_hit(5.0, player)
			_check(n.mood == "hostile", "Bram fights back when hit")
		if n is Npc and n.id == "imp_east_0":
			_check(n.mood == "hostile", "imps start hostile")
			n.take_hit(100.0, player)
	_check(gs.killed_demons.has("imp_east_0"), "killed demon is remembered")

	# Tavern and the main-quest dialogue chain.
	main._go_through_door("tavern", "door")
	await _frames(60)
	_check(main.level.level_id == "tavern", "door leads into the tavern")
	var dlg: Control = main._dialogue
	var wendel: Npc
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "wendel":
			wendel = n
	dlg.open(wendel)
	_check(dlg.is_open() and get_tree().paused, "talking opens the dialogue and pauses the game")
	dlg._finish_typing()
	_check(dlg._options[0].goto == "rumor", "patron's first option is the main quest")
	_check(dlg._options[1].goto == "sim", "patron's second option is the simulation thread")
	dlg._apply(dlg._options[0])
	dlg._goto(dlg._options[0].goto)
	_check(gs.has_flag("heard_rumor"), "patron passes on the rumor")
	dlg._close()
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "hilda":
			dlg.open(n)
	dlg._finish_typing()
	dlg._apply(dlg._options[0])
	dlg._goto(dlg._options[0].goto)
	_check(gs.has_flag("knows_distributor"), "barkeep names the distributor")
	dlg._close()

	# Every dialogue file: options resolve, chains never loop back to "start",
	# and the smith lends the sword.
	for file in DirAccess.get_files_at("res://data/dialogue"):
		if not file.ends_with(".json") or file.begins_with("_"):
			continue
		var d: Dictionary = dlg._load(file.get_basename())
		var ok := not d.is_empty()
		for node: Dictionary in d.get("nodes", {}).values():
			for o: Dictionary in node.get("options", []):
				ok = ok and o.goto != "start" and (o.goto == "end" or d.nodes.has(o.goto))
		_check(ok, "dialogue %s is well formed and doesn't loop to start" % file)
	var bram: Dictionary = dlg._load("bram")
	_check(bram.nodes.b_sword.options[0].get("set") == "has_masters_sword", "smith lends the sword")
	gs.set_flag("has_masters_sword")
	_check(gs.carried_items() == ["My master's sword"], "sword shows as carried")

	# Save and load round trip.
	main._save()
	gs.reset()
	var data: Dictionary = SaveManager.load_game()
	_check(data.get("level") == "tavern" and gs.has_flag("knows_distributor"), "save and load keep level and flags")

	# Sleeping skips 8 hours and crosses into the next day.
	gs.hour = 23.0
	main._sleep()
	await _frames(120)
	_check(gs.day == 2 and absf(gs.hour - 7.0) < 0.2, "sleeping at 23:00 wakes on day 2 at 07:00")

	print("\n%s (%d failed)" % ["OK" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)
