extends Node
## Play-test harness: elite thief -- snatch next to the hero,
## then the flee chase with the sack. Usage:
## godot --resolution 2400x1080 res://tools/thief_shot.tscn -- out=/abs/thief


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
	var prefix := str(args.get("out", "/tmp/thief"))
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
	player.coins = 40
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 15)
	game.set("_wave_kill_quota", 50)
	game.set("match_status", "Thief zombie! Guard your coins!")

	# Thief at the hero's pocket, pack behind for context.
	var thief: GameZombie = game.call("_make_wave_zombie",
			"thief_shot", centre + Vector2(-64, 0), 600.0, 0.0,
			false, 10.0, false, false, false, false, false, false,
			false, false, "", false, false, false, false, false,
			false, true) as GameZombie
	entities.add_child(thief)
	for i: int in 5:
		var zombie: GameZombie = game.call("_make_wave_zombie",
				"thief_shot_pack_%d" % i,
				centre + Vector2(220.0 + 45.0 * float(i),
						-70.0 + 35.0 * float(i % 3)),
				200.0, 0.0) as GameZombie
		entities.add_child(zombie)
	thief.set("_steal_cooldown", 0.0)
	thief.call("_thief_steal_attack", player)
	await get_tree().create_timer(0.25).timeout
	await _save(prefix + "-snatch.png")
	# Chase frame: thief bolting right with the sack.
	var waited: float = 0.0
	while thief.special_action_code != GameZombie.SPECIAL_THIEF_FLEE \
			and waited < 3.0:
		await get_tree().create_timer(0.05).timeout
		waited += 0.05
	await get_tree().create_timer(0.7).timeout
	print("SHOT thief state code=", thief.special_action_code,
			" coins=", player.coins, " stolen=", thief.stolen_coins,
			" interrupted=", thief.get("_windup_interrupted"),
			" hidden=", player.is_hidden, " dist=",
			thief.global_position.distance_to(player.global_position))
	await _save(prefix + "-flee.png")
	print("SHOT thief done coins=", player.coins,
			" stolen=", thief.stolen_coins)
	get_tree().quit()
