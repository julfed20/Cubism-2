extends Node
## Play-test harness: endless classic -- HUD hearts/kills/survival
## clock mid-run, or the out-of-lives defeat panel with the score.
## Usage: godot --resolution 2400x1080 res://tools/endless_shot.tscn -- out=/abs/shot.png [mode=defeat]

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	GameState.current_level = 1
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	# A run in progress: wave 6, 41 kills, one life already spent.
	game.set("wave_number", 6)
	game.set("zombies_defeated", 41)
	game.set("match_elapsed", 754.0)
	game.set("_lives_by_player", {1: 2})
	game.set("_progress_saved", true)
	for i in 5:
		game.call("_spawn_wave_zombie")
	await get_tree().create_timer(0.3).timeout
	var placed := 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and placed < 5:
			var angle: float = TAU * float(placed) / 5.0 + 0.4
			(node as GameZombie).global_position = player.global_position \
				+ Vector2.RIGHT.rotated(angle) * 330.0
			placed += 1
	# Keep the counters line (hearts) on screen for the HUD shot.
	game.set("_wave_kills_baseline", 41)
	game.set("match_status", "Classic battle")
	if str(args.get("mode", "")) == "defeat":
		game.set("_lives_by_player", {1: 0})
		game.set("_classic_new_record", true)
		game.call("_finish_match", false, "Out of lives", -1)
		var panel: Node = game.get_node_or_null("UI/DeathPanel")
		if panel != null:
			panel.call("show_defeat", game.call("get_classic_defeat_text"))
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/endless.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size(),
		" counters=", game.call("get_zone_text"), " clock=", game.call("get_match_time_text"))
	get_tree().quit()
