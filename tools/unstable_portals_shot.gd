extends Node
## Play-test harness: unstable portals crackle magenta, hero steps
## in and is thrown aside from the exit.
## Usage: godot --resolution 2400x1080 res://tools/unstable_portals_shot.tscn -- out=/abs/unstable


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
	var prefix := str(args.get("out", "/tmp/unstable"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	for tip_id: String in ["chest_move", "zone_move", "low_hp",
			"reload_empty", "dash_runner", "dash_spitter", "eclipse",
			"unstable_portals"]:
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
	player.set("_invuln_timer", 60.0)
	var pairs: Dictionary = game.get("_portal_pairs")
	if pairs.is_empty():
		print("SHOT ERROR: no portal pairs")
		get_tree().quit(1)
		return
	var pair: PortalPair = pairs.values().front() as PortalPair
	var a: Vector2 = pair.to_global(pair.point_a)
	var b: Vector2 = pair.to_global(pair.point_b)
	print("SHOT portal a=", a, " b=", b)

	game.set("wave_number", 8)
	game.call("_start_unstable_portals")
	player.global_position = a + Vector2(190, 130)
	await get_tree().create_timer(1.2).timeout
	await _save(prefix + "-crackle.png")
	print("SHOT open=", pair.is_open, " unstable=", pair.unstable,
			" status=", game.get("match_status"))

	# Step in: exit throws the hero aside from the other end.
	player.global_position = a
	await get_tree().create_timer(0.7).timeout
	await _save(prefix + "-thrown.png")
	print("SHOT hero=", player.global_position,
			" dist_from_exit=", player.global_position.distance_to(b))
	get_tree().quit()
