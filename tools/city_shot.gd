extends Node
## City play-test screenshot harness (mobile resolution).
## Usage: godot --resolution 2400x1080 res://tools/city_shot.tscn -- \
##   phase=flight|landing|street out=/abs/shot.png
## flight: BR plane over City mid-route; landing: parachute descent
## near touchdown; street: classic combat in a district with zombies;
## preview: map-only aerial for sprites/maps/city_preview.png.

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "flight"))
	SettingsManager.control_mode = "mobile"
	GameState.current_level = 2  # City
	GameState.current_mode = "classic" if phase == "street" else "battle_royale"
	if phase == "preview":
		var city: Node = load("res://scenes/maps/City.tscn").instantiate()
		add_child(city)
		var camera := Camera2D.new()
		camera.position = Vector2(150, 0)
		camera.zoom = Vector2(0.3, 0.3)
		add_child(camera)
		camera.make_current()
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		var preview := get_viewport().get_texture().get_image()
		var preview_out := str(args.get("out", "/tmp/city-preview.png"))
		print("CITYSHOT preview draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		print("CITYSHOT preview ", preview_out, " err=", preview.save_png(preview_out),
				" size=", preview.get_size())
		get_tree().quit()
		return
	var load_start := Time.get_ticks_msec()
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(0.5).timeout
	print("CITYSHOT load_ms=", Time.get_ticks_msec() - load_start,
			" zone_center=", game.zone_center,
			" zone_start=", game.zone_start_radius)
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if phase == "street":
		# Teleport into the south-east commercial district and let the
		# placed zombies converge for a real combat frame.
		player.global_position = Vector2(1250, 625)
		player.camera.reset_smoothing()
		var zombies := get_tree().get_nodes_in_group("enemy")
		var offsets := [Vector2(330, -120), Vector2(430, 90), Vector2(-380, 160)]
		for i in mini(offsets.size(), zombies.size()):
			(zombies[i] as Node2D).global_position = player.global_position + offsets[i]
		await get_tree().create_timer(1.6).timeout
	else:
		var drop: Node = null
		for node in game.find_children("*", "Control", true, false):
			if node is BrDrop:
				drop = node
		if drop == null:
			push_error("BrDrop not found")
			get_tree().quit(1)
			return
		drop.call("_to_flight")
		if phase == "flight":
			drop.set("_elapsed", BrDrop.FLIGHT_SECONDS * 0.62)
			await get_tree().create_timer(0.4).timeout
		else:  # landing: jump, steer out to a district, near touchdown
			drop.set("_elapsed", BrDrop.FLIGHT_SECONDS * 0.85)
			await get_tree().process_frame
			drop.call("jump")
			player.global_position = Vector2(1050, 420)
			player.camera.reset_smoothing()
			drop.set("_elapsed", BrDrop.PARACHUTE_SECONDS * 0.82)
			await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/city-shot.png"))
	var err := img.save_png(out)
	print("CITYSHOT perf draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" objects=", Performance.get_monitor(Performance.OBJECT_COUNT),
			" nodes=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			" process_ms=", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			" physics_ms=", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	print("CITYSHOT saved ", out, " err=", err, " size=", img.get_size(),
			" fps=", Engine.get_frames_per_second(),
			" player=", player.global_position if is_instance_valid(player) else Vector2.ZERO)
	get_tree().quit()
