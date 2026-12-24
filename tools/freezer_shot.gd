extends Node
## Play-test harness: elite freezer -- frost ring channel with
## the pack inside it, then the nova's frozen statues. Usage:
## godot --resolution 2400x1080 res://tools/freezer_shot.tscn -- out=/abs/freezer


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
	var prefix := str(args.get("out", "/tmp/freezer"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group(
			"player") as GamePlayer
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
	for dx: float in range(-900.0, 901.0, 100.0):
		var found: bool = false
		for dy: float in range(-600.0, 601.0, 100.0):
			var cand: Vector2 = player.global_position + Vector2(dx, dy)
			var clear: bool = true
			for step: int in 10:
				if not game.call("_is_spawn_point_clear",
						cand + Vector2(55.0 * float(step) - 460.0, 0.0)):
					clear = false
					break
			if clear:
				centre = cand
				found = true
				break
		if found:
			break
	player.global_position = centre
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 17)
	game.set("_wave_kill_quota", 50)
	game.set("match_status", "Freezer zombie! Mind the ring!")

	# Freezer left of the hero, pack crowding its frost ring.
	var freezer: GameZombie = game.call("_make_wave_zombie",
			"freezer_shot", centre + Vector2(-300, 60), 900.0, 0.0,
			false, 10.0, false, false, false, false, false, false,
			false, false, "", false, false, false, false, false,
			false, false, false, true) as GameZombie
	entities.add_child(freezer)
	for i: int in 6:
		var zombie: GameZombie = game.call("_make_wave_zombie",
				"freezer_shot_pack_%d" % i,
				centre + Vector2(-300.0 + 130.0 * cos(TAU * float(i) / 6.0),
						60.0 + 130.0 * sin(TAU * float(i) / 6.0)),
				400.0, 0.0) as GameZombie
		entities.add_child(zombie)
	freezer.set("_frost_cooldown", 0.0)
	freezer.call("_freezer_frost_attack", player)
	await get_tree().create_timer(0.5).timeout
	await _save(prefix + "-channel.png")
	# Nova landed: pack frozen into statues, hero stepped out.
	var waited: float = 0.0
	while freezer.special_action_code != GameZombie.SPECIAL_NONE \
			and waited < 3.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	player.global_position = centre + Vector2(90.0, 60.0)
	await get_tree().create_timer(0.35).timeout
	print("SHOT freezer state code=", freezer.special_action_code)
	await _save(prefix + "-nova.png")
	print("SHOT freezer done")
	get_tree().quit()
