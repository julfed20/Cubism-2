extends Node
## Play-test harness: elite splitter -- bloated violet zombie with
## its three-dot ring next to the hero, then the burst into minis.
## Usage: godot --resolution 2400x1080 res://tools/splitter_shot.tscn -- out=/abs/splitter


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
	var prefix := str(args.get("out", "/tmp/splitter"))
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
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 8)
	game.set("_wave_kill_quota", 10)
	game.set("match_status", "Splitter zombie! It bursts into minis!")

	# Splitter close enough to read the ring dots, pack behind it.
	var splitter: GameZombie = game.call("_make_wave_zombie",
			"splitter_shot", centre + Vector2(280, 60), 400.0, 0.0,
			false, 10.0, false, false, false, false, false, false,
			true) as GameZombie
	entities.add_child(splitter)
	for offset: Vector2 in [Vector2(430, -180), Vector2(480, 40),
			Vector2(-560, -200)]:
		var zombie: GameZombie = game.call("_make_wave_zombie",
				"shot_pack_%d" % randi(), centre + offset, 200.0,
				0.0) as GameZombie
		entities.add_child(zombie)
	await get_tree().create_timer(0.7).timeout
	await _save(prefix + "-splitter.png")

	# Burst: kill it and catch the minis mid-scatter.
	splitter.last_attacker_id = 1
	splitter.take_damage(9999.0, centre, 100.0)
	await get_tree().create_timer(1.15).timeout
	await _save(prefix + "-minis.png")
	var minis: int = 0
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_split_mini:
			minis += 1
	print("SHOT minis=", minis, " quota=", game.get("_wave_kill_quota"))
	get_tree().quit()
