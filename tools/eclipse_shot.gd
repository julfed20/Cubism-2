extends Node
## Play-test harness: eclipse dark wave around the hero, then sunrise.
## Usage: godot --resolution 2400x1080 res://tools/eclipse_shot.tscn -- out=/abs/eclipse


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/eclipse"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	for tip_id: String in ["chest_move", "zone_move", "low_hp",
			"reload_empty", "dash_runner", "dash_spitter", "eclipse"]:
		GameState.mark_context_tip_done(tip_id)
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	var entities: Node = game.get_node("MapContainer/Entities")
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	var centre: Vector2 = player.global_position
	player.set("_invuln_timer", 60.0)

	# A ring of wave-6 zombies closing in, then the sun goes out.
	game.set("wave_number", 6)
	for i: int in 10:
		var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
				.instantiate() as GameZombie
		zombie.name = "EclipseShot%d" % i
		zombie.zombie_id = "wave6_shot%d" % i
		zombie.hunts_always = true
		zombie.speed = 55.0
		zombie.get_node("Health").set("max_health", 400.0)
		zombie.get_node("Health").set("current_health", 400.0)
		entities.add_child(zombie)
		var angle: float = TAU * float(i) / 10.0
		zombie.global_position = centre + Vector2(cos(angle) * 430.0,
				sin(angle) * 270.0)
	game.call("_start_eclipse")
	await get_tree().create_timer(1.6).timeout
	await _save(prefix + "-dark.png")
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie:
			print("SHOT zombie eclipse=", (node as GameZombie).eclipse_active,
					" modulate=", (node as GameZombie).modulate)
			break
	print("SHOT eclipse_left=", game.get("eclipse_time_left"),
			" status=", game.get("match_status"))

	# Sunrise: daylight back, status announces it.
	game.call("_end_eclipse")
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-sunrise.png")
	print("SHOT status=", game.get("match_status"))
	get_tree().quit()
