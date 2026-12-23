extends Node
## Perf probe for the scenes the user called laggy: BR flight over City,
## parachute, walking City streets, main menu.
## Usage: xvfb-run godot --path . --resolution 2400x1080 \
##   res://tools/perf_scenes.tscn -- phase=menu|flight|parachute|street
## Prints mean/p95 frame ms (wall), process/physics ms, draw calls,
## primitives, nodes over a measured window after warmup.

const MEASURE_FRAMES := 30


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "menu"))
	SettingsManager.control_mode = "mobile"
	if phase == "menu":
		add_child(load("res://scenes/MainMenu.tscn").instantiate())
	else:
		GameState.current_level = 2  # City
		GameState.current_mode = "classic" if phase == "street" else "battle_royale"
		var game: Node = load("res://scenes/Game.tscn").instantiate()
		add_child(game)
		get_tree().current_scene = game
		await get_tree().create_timer(0.8).timeout
		var player: Node2D = get_tree().get_first_node_in_group("player")
		if phase == "street":
			player.global_position = Vector2(1250, 625)
			player.camera.reset_smoothing()
			Input.action_press("ui_right")
		else:
			var drop: Node = null
			for node in game.find_children("*", "Control", true, false):
				if node is BrDrop:
					drop = node
			drop.call("_to_flight")
			if phase == "parachute":
				await get_tree().create_timer(0.3).timeout
				drop.call("jump")
				Input.action_press("ui_right")
	var hide := str(args.get("hide", ""))
	if hide == "hud":
		for n in find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	elif hide in ["joystick", "slots", "labels", "buttons", "panels"]:
		var types := {"joystick": "ScreenJoystick", "labels": "Label",
				"buttons": "Button", "panels": "Panel"}
		if hide == "slots":
			for n in find_children("SlotContainer", "", true, false):
				(n as CanvasItem).visible = false
		else:
			for n in find_children("*", types[hide], true, false):
				(n as CanvasItem).visible = false
	elif hide == "map":
		for n in get_tree().get_nodes_in_group("ground_tiles"):
			(n as CanvasItem).visible = false
	elif hide == "entities":
		for g in ["enemy", "player"]:
			for n in get_tree().get_nodes_in_group(g):
				(n as CanvasItem).visible = false
	# Warmup, then measure wall frame times.
	for i in range(60):
		await get_tree().process_frame
	var times: Array[float] = []
	var prev := Time.get_ticks_usec()
	for i in range(MEASURE_FRAMES):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - prev) / 1000.0)
		prev = now
	Input.action_release("ui_right")
	times.sort()
	var total := 0.0
	for t in times:
		total += t
	var mean := total / times.size()
	print("PERF phase=", phase, " hide=", str(args.get("hide", "")),
			" frame_ms_mean=%.2f" % mean,
			" p50=%.2f" % times[times.size() / 2],
			" p95=%.2f" % times[int(times.size() * 0.95)],
			" fps=%.1f" % (1000.0 / mean),
			" draw_calls=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			" primitives=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			" process_ms=%.2f" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0),
			" physics_ms=%.2f" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0),
			" nodes=", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			" objects=", int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	get_tree().quit()
