extends Node
## Takes screenshots of places in the game, for PRs and art checks:
##   godot --path . --rendering-driver opengl3 res://tools/screenshot.tscn -- <level> <x> <y> <out.png> [<hour>] ...
## Each group of four or five arguments is one shot (the hour defaults to 9:00).
## Needs a display (run Xvfb :99 and set DISPLAY=:99 in a cloud session).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main._start(false)
	for i in 30:
		await get_tree().process_frame
	main._dialogue._close()
	var i := 0
	while i + 3 < args.size():
		var hour := 9.0
		var step := 4
		if i + 4 < args.size() and args[i + 4].is_valid_float():
			hour = float(args[i + 4])
			step = 5
		GameState.hour = hour
		main._load_level(args[i], "")
		main.player.position = Vector2(float(args[i + 1]), float(args[i + 2]))
		main._camera.reset_smoothing()
		for f in 20:
			await get_tree().process_frame
			if main._dialogue.is_open():
				main._dialogue._close()
		get_viewport().get_texture().get_image().save_png(args[i + 3])
		print("saved ", args[i + 3])
		i += step
	get_tree().quit()
