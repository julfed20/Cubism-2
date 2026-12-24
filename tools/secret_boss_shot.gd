extends Node
## Play-test harness: the secret Chest Keeper awakened beside the
## hero, then defeated (secret payout + status).
## Usage: godot --resolution 2400x1080 res://tools/secret_boss_shot.tscn -- out=/abs/keeper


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
	var prefix := str(args.get("out", "/tmp/secret-boss"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	for tip_id: String in ["chest_move", "zone_move", "low_hp",
			"reload_empty", "dash_runner", "dash_spitter", "dash_boss"]:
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

	# Wake the keeper through the real chest-counter path.
	game.set("wave_number", 3)
	game.set("_chests_total", 4)
	for i: int in 4:
		game.call("notify_chest_opened", "chest_%d" % i)
	await get_tree().create_timer(0.5).timeout
	var keeper: GameZombie = null
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_secret_boss:
			keeper = node as GameZombie
	if keeper == null:
		print("SHOT ERROR: keeper did not spawn, status=",
				game.get("match_status"))
		get_tree().quit(1)
		return
	keeper.global_position = centre + Vector2(300, -30)
	keeper.speed = 0.0
	await get_tree().create_timer(1.2).timeout
	await _save(prefix + "-awakened.png")
	print("SHOT keeper at ", keeper.global_position,
			" hero at ", centre, " status=", game.get("match_status"))

	# Defeat it: secret payout drops + status.
	keeper.set("_invuln_timer", 0.0)
	keeper.take_damage(9999.0, centre, 100.0)
	await get_tree().create_timer(0.9).timeout
	await _save(prefix + "-defeated.png")
	print("SHOT status=", game.get("match_status"),
			" secret_found=", GameState.secret_found("chest_keeper"))
	get_tree().quit()
