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
	var dlg: Control = main._dialogue
	_check(main.level.level_id == "home" and dlg.is_open(), "a new game wakes at home, hungover, with a hint about the journal")
	dlg._close()
	main._go_through_door("village", "home_door")
	await _frames(60)
	_check(main.level.level_id == "village", "the cottage door leads out into the village")
	await _frames(2)
	_check(main._hud._clock.visible and main._hud._clock.text.begins_with("Day 1  06:"), "the debug clock shows the day and time")
	var osric_here := func() -> bool:
		return main.level.entities.get_children().any(func(n): return n is Npc and n.id == "osric")
	_check(not gs.has_flag("porter_back") and not osric_here.call(), "the porter is out of town at the start")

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

	# Someone walking into the player must not get carried along when the player moves.
	var walker := Actor.new()
	main.level.entities.add_child(walker)
	await _frames(1)
	player.controls_locked = false
	player.position = Vector2(3100, 2664)  # open road, far from the townsfolk
	walker.position = player.position + Vector2(0, -8)
	var start_x := walker.position.x
	Input.action_press("move_right")
	for i in 40:
		walker.velocity = Vector2(0, 40)
		walker.move(1.0 / 60.0)
		await _frames(1)
	Input.action_release("move_right")
	_check(player.position.x > 3120.0 and walker.position.x - start_x < 6.0,
		"actors don't stick to the player (walker moved %.0f px sideways)" % (walker.position.x - start_x))
	walker.queue_free()

	# A human who flees, and a demon that starts hostile.
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "mara":
			n.take_hit(5.0, player)
			_check(n.mood == "flee", "Mara flees when hit")
		if n is Npc and n.id == "bram":
			n.take_hit(5.0, player)
			_check(n.mood == "hostile", "Bram fights back when hit")

	# Open world, demons and devils.
	var lvl: Level = main.level
	_check(lvl.size.x >= 4000.0, "the overworld spans Barleyford to Gallowport")
	_check(Horde.records.has("major_pass"), "day 1 posts a major demon at the pass")
	var devils := lvl.entities.get_children().filter(func(n): return n is Devil)
	_check(devils.size() == 2, "both devils are in the world")
	var rec: Dictionary = Horde.spawn_lesser(player.position + Vector2(10, 0), "barleyford", "return")
	rec.carrying = true
	await _frames(2)
	var raider: Demon
	var brute: Demon
	for n in lvl.entities.get_children():
		if n is Demon and n.id == rec.id:
			raider = n
		if n is Demon and n.id == "major_pass":
			brute = n
	_check(raider != null and raider.can_interact(), "a raider walks in the world and can be talked to")
	raider.take_hit(5.0, player)
	_check(not rec.carrying and rec.state == "hostile", "a hit raider drops its load and fights")
	main._hud._process(0.0)
	_check(main._hud._clock.text.contains("Fatigue x") and main._hud._clock.text.contains("Souls"),
		"the debug overlay shows HP, stamina, the fatigue multiplier and soul points")
	player.position = raider.position + Vector2(10, 0)
	var hp0 := player.hp
	await _frames(10)
	_check(raider._fight == "windup" and player.hp == hp0, "a lesser demon winds up before it swipes")
	await _frames(40)
	_check(player.hp < hp0, "the swipe lands if you stand in it")
	await _frames(2)
	_check(lvl.entities.get_children().any(func(n): return n is Loot), "the dropped supplies can be picked up")
	raider.take_hit(40.0, player)
	_check(rec.state == "flee" and raider.can_interact(), "a badly hurt raider runs and can be talked to")
	brute.take_hit(10.0, player)
	_check(is_equal_approx(brute.hp, 87.5), "punches glance off a major demon outside its opening")
	brute._fight = "recover"
	brute.take_hit(10.0, player)
	_check(is_equal_approx(brute.hp, 77.5), "punches land fully while it recovers")
	brute.take_hit(60.0, player)
	_check(Horde.records.major_pass.state == "flee" and gs.killed_demons.has("major_pass")
		and brute.can_interact(), "a beaten major demon drops its weapon and runs")
	_check(gs.soul_points == gs.SOULS.major and player.max_hp == Player.BASE_HP + gs.SOULS.major * Player.HP_PER_SOUL
		and player.max_stamina > Player.BASE_STAMINA, "beating a major demon gives soul points that raise max health and stamina")
	brute.die()
	_check(gs.soul_points == gs.SOULS.major, "finishing off a beaten major demon doesn't pay twice")
	raider.die()
	_check(gs.soul_points == gs.SOULS.major + gs.SOULS.lesser, "killing a raider gives a soul point")

	# The porter runs in at 10:00 and walks to his yard.
	gs.hour = 10.01
	await _frames(2)
	var osric: Npc
	for n in lvl.entities.get_children():
		if n is Npc and n.id == "osric":
			osric = n
	_check(gs.has_flag("porter_back") and osric != null and not osric.path.is_empty(), "the porter comes home at 10:00")
	for i in 2400:
		if osric.path.is_empty():
			break
		await _frames(1)
	var home: Vector2 = lvl.OSRIC_HOME + lvl._town
	_check(osric.path.is_empty() and osric.position.distance_to(home) < 12.0,
		"the porter walks all the way to his yard (ended %.0f px away)" % osric.position.distance_to(home))
	_check(osric.position.y > lvl._town.y + 492.0, "the porter stands in front of his house, not hidden behind it")
	gs.flags.erase("porter_back")

	# Farms: Osric's animals, hay bales, and the demon war parties from the portal.
	var animals := lvl.entities.get_children().filter(func(n): return n is Npc and n.id.begins_with("osric_"))
	_check(animals.size() == 6 and lvl.PASTURE.has_point(animals[0].position), "Osric's animals graze in his pasture")
	var bale_spots := 0
	for id in Horde.PARTIES:
		bale_spots += Horde.PARTIES[id].spots.filter(func(sp): return sp.has("bale")).size()
	_check(lvl.entities.get_children().filter(func(n): return n is Breakable and n.id.contains("bale_")).size() == bale_spots
		and bale_spots >= 15, "hay bales sit in the farms (%d)" % bale_spots)
	_check(Horde.PARTIES.size() >= 6, "more war parties spread over the farms in the afternoon")
	var souls_before: int = gs.soul_points
	var party := func(id: String) -> Array: return Horde._party_members(id)
	# The harvest wave: pairs leave the portal 10 real seconds apart, one plot each.
	_check(Crops.fields().size() >= 40 and Crops.clumps().size() == Crops.fields().size() * 36,
		"every farm plot has a 6x6 grid of ripe wheat (%d plots)" % Crops.fields().size())
	Horde.from_dict({})
	var leave: float = Horde._harvest_leave()
	var sec: float = gs.HOURS_PER_DAY / gs.REAL_SECONDS_PER_DAY  # in-game hours per real second
	gs.hour = leave + 0.5 * sec
	Horde._send_harvest()
	var near_portal := func(r): return r.state == "march" and r.pos.distance_to(Horde.TRAIL[0]) < 30.0
	_check(party.call("harvest").size() == 2 and party.call("harvest").all(near_portal),
		"the first pair of harvesters leaves the portal")
	gs.hour = leave + 10.5 * sec
	Horde._send_harvest()
	_check(party.call("harvest").size() == 4, "the next pair follows 10 seconds later")
	var plots := {}
	for r in party.call("harvest"):
		plots[r.field] = true
	_check(plots.size() == 4 and Horde.plot_order()[0] == party.call("harvest")[0].field,
		"each harvester is given its own plot, the nearest free one first")
	var towns := {}
	for k in Horde.HARVEST_WAVE:
		towns[Horde.harvest_town(k)] = towns.get(Horde.harvest_town(k), 0) + 1
	var bf_plot: Rect2 = Crops.fields()[Horde.plot_order()[0]]
	var gp_plot: Rect2 = Crops.fields()[Horde.plot_order()[2]]
	_check(towns.barleyford == Horde.HARVEST_WAVE / 2 and towns.gallowport == Horde.HARVEST_WAVE / 2
		and bf_plot.get_center().x < 3700.0 and gp_plot.get_center().x > 3700.0,
		"half the wave raids Barleyford's farms and half Gallowport's")
	var rt: Array = Horde.route_points("harvest_%d" % Horde.plot_order()[0])
	var on_road := rt.filter(func(p): return MapLayout.terrain_at(p) in [MapLayout.DIRT, MapLayout.COBBLE, MapLayout.PASS]).size()
	_check(on_road * 2 > rt.size() and Crops.fields()[Horde.plot_order()[0]].grow(4).has_point(rt[-1]),
		"a harvester's route keeps to the roads and ends at the edge of its plot")
	Horde.from_dict({})
	gs.hour = 12.6
	Horde._send_parties()
	Horde._send_harvest()
	_check(party.call("harvest").size() == Horde.HARVEST_WAVE, "the whole wave is out by midday (%d)" % party.call("harvest").size())
	_check(party.call("pasture").size() == 3 and party.call("fields").size() == 4,
		"war parties of 3 and 4 come down from the portal")
	_check(party.call("harvest")[0].state == "harvest" and party.call("pasture").all(func(r): return r.state == "prowl")
		and party.call("fields").all(func(r): return r.state == "prowl") and party.call("corner").all(func(r): return r.state == "march"),
		"the parties reach the farms after Osric is back, one after another")
	# The harvesters reap their own plots.
	var hv: Array = party.call("harvest").filter(func(r): return r.state == "harvest")
	var targets := {}
	for r in hv:
		targets[Horde.harvest_target(r)] = true
	_check(targets.size() == hv.size() and hv.size() >= 2, "each harvester goes for a different clump of wheat")
	var h0: Dictionary = hv[0]
	var crop_id: String = h0.crop
	_check(Crops.by_id(crop_id).field == h0.field, "the clump is in the harvester's own plot")
	h0.pos = Horde.harvest_target(h0)
	Horde.harvest_reached(h0)
	h0.wait = 0.0
	Horde.harvest_reached(h0)
	_check(gs.broken_objects.has("village:" + crop_id) and h0.units == 1, "a harvester reaps a clump and carries the wheat")
	for c in Crops.clumps():
		if c.field == h0.field:
			gs.broken_objects["village:" + c.id] = true
	Horde.harvest_target(h0)
	_check(h0.state == "return" and h0.carrying, "with its plot bare it heads back to the portal")
	# The player can cut ripe wheat too: it drops a bundle.
	var clump: Dictionary = Crops.nearest_free(Vector2(2340, 1520), Crops.clumps()[-1].field, Horde._claimed)
	player.position = clump.pos + Vector2(0, 12)
	player.facing = Vector2.UP
	player._cut_crops()
	await _frames(2)
	_check(Crops.is_cut(clump) and lvl.entities.get_children().any(func(n): return n is Pickup and n.kind == "wheat"),
		"swinging at ripe wheat cuts it and drops a bundle of wheat")
	_check(Demon.new().setup(hv[1]).max_hp == 60.0, "lesser demons take 3 sword hits or 6 punches")
	# Pillaging a bale.
	var r0: Dictionary = party.call("fields")[0]
	r0.spot = 0
	var bale_id := "village:" + Horde.PARTIES.fields.spots[0].bale
	var supplies_before: int = Horde.supplies.barleyford
	Horde.prowl_reached(r0)
	Horde.prowl_reached(r0)
	await _frames(2)
	_check(gs.broken_objects.has(bale_id) and r0.carrying and Horde.supplies.barleyford == supplies_before - 1
		and not lvl.entities.get_children().any(func(n): return n is Breakable and n.id == bale_id and not n.is_queued_for_deletion()),
		"a demon pillages a hay bale and carries it off")
	# Hit one, and the party turns on you.
	var members := lvl.entities.get_children().filter(func(n): return n is Demon and n.rec.get("party", "") == "pasture")
	for m in members:
		m.position = player.position + Vector2(30, 0)
		m.rec.pos = m.position
	members[0].take_hit(2.0, player)
	_check(members.all(func(m): return m.rec.state == "hostile"), "hitting one party member brings the others")
	# Bodies stay where they fell.
	var corpses_before: int = gs.corpses.size()
	var spot: Vector2 = members[0].position
	members[0].die()
	await _frames(2)
	_check(gs.corpses.size() == corpses_before + 1 and lvl.entities.get_children().any(func(n): return n is Corpse and n.position.distance_to(spot) < 4.0),
		"a dead demon leaves a body")
	_check(not gs.has_flag("pasture_cleared"), "the pasture isn't safe while one is left")
	for m in members.slice(1):
		m.die()
	_check(gs.has_flag("pasture_cleared"), "beating the pasture party saves Osric's animals")
	gs.flags.erase("pasture_cleared")
	gs.soul_points = souls_before
	Horde.from_dict({})
	gs.hour = 8.0
	main._load_level("village", "start")
	await _frames(2)
	gs.flags.erase("porter_back")
	lvl = main.level
	_check(lvl.entities.get_children().filter(func(n): return n is Corpse).size() == gs.corpses.size(), "bodies are still there when you come back")
	player = main.player
	for file in ["demon_lesser_1", "demon_lesser_2", "demon_lesser_3", "demon_major_1", "demon_major_2",
			"devil_gorvax", "devil_baron"]:
		_check(not dlg._load(file).is_empty(), "dialogue file %s loads" % file)
	gs.hour = 8.0

	# Tavern and the main-quest dialogue chain.
	main._go_through_door("tavern", "door")
	await _frames(60)
	_check(main.level.level_id == "tavern", "door leads into the tavern")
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
	await _frames(30)
	_check(wendel._use_sprite() and wendel.position.distance_to(wendel._home) < 0.5,
		"Wendel keeps his seat (and his painted loop) after a talk")
	# Hilda is behind the bar: you talk to her from the stool on the customer side.
	main.player.position = main.level.BAR_STOOLS[1] + Vector2(0, 10)
	main.player.facing = Vector2.UP
	var seat: Node2D = main.player.nearest_interactable()
	_check(seat != null and seat.has_method("hint") and seat.hint().contains("Hilda"),
		"the bar stool across from Hilda starts her dialogue")
	_check(main._camera.zoom == Vector2(2, 2),
		"the tavern is shown at the player's scale (2x zoom)")
	# Food: eat it there, or take it along and eat it from the pack.
	var bread: Pickup
	for n in main.level.entities.get_children():
		if n is Pickup and n.kind == "bread":
			bread = n
	bread.take()
	await _frames(2)
	_check(int(gs.food().get("bread", 0)) == 1 and not is_instance_valid(bread), "bread can be taken into the pack")
	var pack = main._inventory
	pack.open()
	var row: int = pack._items.find_custom(func(it): return it.size() > 2 and it[2] == "food:bread")
	_check(row >= 0, "carried bread shows in the pack")
	pack._selected = row
	pack._eat("bread")
	pack.close()
	_check(int(gs.food().get("bread", 0)) == 0 and main.player._eat_time > 0.0, "bread from the pack can be eaten")

	# NPC memory: "You're back?", no repeated branches, resume, then "But thou must!".
	dlg.open(wendel)
	_check(dlg._text.text.begins_with("You're back?") and dlg._options[0].text == "OK", "coming back gives \"You're back?\" and OK")
	_check(not dlg._options.any(func(o): return o.text == "When's the beer coming back?") and dlg._options.any(func(o): return o.goto == "sim"),
		"used branches aren't offered again, unused ones are")
	dlg._goto("r_who")
	dlg._close()  # walked off mid-chain
	_check(gs.npc_memory.wendel.get("resume") == "r_who", "a talk left halfway is remembered")
	dlg.open(wendel)
	_check(dlg._options.any(func(o): return o.goto == "r_who"), "the next greeting offers to pick up where you left off")
	dlg._goto("advice")
	_check(not gs.npc_memory.wendel.has("resume"), "finishing a chain forgets the resume point")
	dlg._close()
	dlg.open(wendel)
	_check(dlg._text.text == "You're back? " + dlg._data.nodes.advice.text, "the return line repeats the last main-quest answer")
	_check(not dlg._options.any(func(o): return o.goto == "must"), "no NO option while branches are left")
	dlg._close()
	gs.npc_memory.wendel.seen.sim = true
	gs.npc_memory.wendel.seen.stew = true
	dlg.open(wendel)
	_check(dlg._options.map(func(o): return o.text) == ["OK", "NO"], "with every branch used it's OK or NO")
	dlg._goto("must")
	_check(dlg._text.text == "But thou must!", "NO loops on \"But thou must!\"")
	dlg._close()
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "hilda":
			dlg.open(n)
	_check(dlg._text.text.begins_with("Osric's not back yet"), "the barkeep says the porter is due back while he's away")
	dlg._close()
	gs.set_flag("porter_back")
	for n in main.level.entities.get_children():
		if n is Npc and n.id == "hilda":
			dlg.open(n)
	_check(dlg._text.text.begins_with("Heard Osric come running in"), "the barkeep knows once the porter is back")
	dlg._close()
	dlg.open(wendel)
	_check(dlg._text.text.begins_with("Osric's back, isn't he?"), "the drunkard gloats once the porter is back")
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
	_check(bram.nodes.beer_wait2.options[0].goto == "b_go" and bram.nodes.weapon_wait.options[0].goto == "b_go",
		"the smith lends the sword before the porter is back")
	_check(bram.nodes.b_sword.options[0].get("set") == "has_masters_sword", "smith lends the sword")
	gs.set_flag("has_masters_sword")
	_check(gs.carried_items() == ["My master's sword"], "sword shows as carried")
	var was_paused := get_tree().paused
	main._state = "play"
	get_tree().paused = false
	main._open_inventory()
	var inv: Control = main._inventory
	_check(inv.is_open() and get_tree().paused, "the inventory opens and pauses the game")
	_check(inv._items[0][2] == "journal", "the journal is always in the pack")
	_check(inv._items[1][0] == "My master's sword", "the sword is in the pack")
	inv._selected = 1
	inv._refresh()
	_check(inv._desc.text.contains("Well, that's what it says on the tag"), "the inventory shows the sword's tag text")
	inv._selected = 0
	inv._read(true)
	var all_text := ""
	for page in inv._journal.pages:
		all_text += page[1]
	_check(all_text.contains("cottage") and all_text.contains("drank the Tankard dry") and all_text.contains("extra load"),
		"the journal covers the cottage, the dry Tankard and Osric's extra run")
	inv._read(false)
	inv.close()
	_check(main._state == "play" and not get_tree().paused, "closing the inventory resumes play")
	get_tree().paused = was_paused

	# Save and load round trip.
	main._save()
	gs.reset()
	var data: Dictionary = SaveManager.load_game()
	_check(data.get("level") == "tavern" and gs.has_flag("knows_distributor"), "save and load keep level and flags")
	_check(gs.soul_points == 5 and gs.npc_memory.has("wendel"), "save and load keep soul points and NPC memory")

	# Sleeping skips 8 hours and crosses into the next day.
	gs.hour = 23.0
	main._sleep()
	await _frames(120)
	_check(gs.day == 2 and absf(gs.hour - 7.0) < 0.2, "sleeping at 23:00 wakes on day 2 at 07:00 (day %d, %.2f h, %s)" % [gs.day, gs.hour, main._state])

	# Raids go on while the player is indoors or asleep.
	var plunder_before: int = Horde.plunder
	Horde.fast_forward(900.0)
	_check(Horde.plunder > plunder_before, "raiders deliver plunder while the player is away")

	# Endings: losing to a devil and taking the deal, then the stores being sealed.
	main._go_through_door("village", "tavern_door")
	await _frames(60)
	var gorvax: Devil
	for n in main.level.entities.get_children():
		if n is Devil and not n.greater:
			gorvax = n
	main._devil_talk(gorvax, "death")
	_check(dlg.is_open() and dlg._options.any(func(o): return o.get("action") == "deal_accept"), "losing to a devil brings a deal")
	dlg._apply(dlg._options.filter(func(o): return o.get("action") == "deal_accept")[0])
	dlg._close()
	await _frames(40)
	_check(main._state == "ending" and main._screen.text.begins_with("MIDDLE MANAGEMENT"), "taking the deal after losing is the servant ending")
	main._start(false)
	await _frames(10)
	Horde.plunder = 98
	Horde.deliver()
	await _frames(40)
	_check(main._state == "ending" and main._screen.text.begins_with("LAST CALL"), "100 plunder seals the stores and ends the game")

	print("\n%s (%d failed)" % ["OK" if _fails == 0 else "FAILED", _fails])
	get_tree().quit(1 if _fails else 0)
