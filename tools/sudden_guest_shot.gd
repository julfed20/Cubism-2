extends Node
## Play-test harness: Sudden Guest -- unstable portals event live,
## hero next to a crackling magenta portal with the pack closing
## in. Usage:
## godot --resolution 2400x1080 res://tools/sudden_guest_shot.tscn -- out=/abs/guest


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
	var prefix := str(args.get("out", "/tmp/guest"))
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
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 8)
	game.set("_wave_kill_quota", 50)
	game.call("_start_unstable_portals")
	# Stand the hero beside a portal end so the magenta unstable
	# state reads in frame; pull the pack in around him.
	var pairs: Dictionary = game.get("_portal_pairs")
	if not pairs.is_empty():
		var pair: PortalPair = pairs.values()[0] as PortalPair
		player.global_position = pair.to_global(pair.point_a) \
				+ Vector2(150, 60)
	var entities: Node = game.get_node("MapContainer/Entities")
	var slot: int = 0
	for node: Node in entities.get_children():
		if node is GameZombie and not (node as GameZombie).dead:
			var angle: float = float(slot) * 0.9
			(node as GameZombie).global_position = \
					player.global_position \
					+ Vector2(cos(angle), sin(angle)) * 330.0
			slot += 1
			if slot >= 7:
				break
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-unstable-portals.png")
	print("SHOT sudden_guest done")
	get_tree().quit()
