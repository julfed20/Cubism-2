extends Node
## Play-test harness: First to the Crate -- landed supply crate with
## its gold secret-window ring closing. Usage:
## godot --resolution 2400x1080 res://tools/first_to_crate_shot.tscn -- out=/abs/crate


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
	var prefix := str(args.get("out", "/tmp/crate"))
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
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 11)
	game.set("_wave_kill_quota", 50)
	# Crate landed 2 s ago: gold secret ring still wide open.
	var crate: Node2D = game.call("_spawn_supply_drop",
			player.global_position + Vector2(-260, 40)) as Node2D
	crate.set("landed", true)
	crate.set("_age", GameSupplyDrop.FALL_SECONDS + 2.0)
	game.set("match_status", "Supply drop! Race to the crate!")
	await get_tree().create_timer(0.6).timeout
	await _save(prefix + "-gold-ring.png")
	print("SHOT first_to_crate done")
	get_tree().quit()
