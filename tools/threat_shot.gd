extends Node
## Play-test harness: classic match -> orange runner zombie closing in
## + normal zombie mid-windup telegraph next to the hero, screenshot.
## Usage: godot --resolution 2400x1080 res://tools/threat_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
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
	# Runner charging from the left, shambler winding up on the right.
	var runner: GameZombie = game.call("_make_wave_zombie", "shot_runner",
			player.global_position + Vector2(-300, 40), 24.0, 130.0, true)
	game.get("entities").add_child(runner, true)
	var shambler: GameZombie = game.call("_make_wave_zombie", "shot_shambler",
			player.global_position + Vector2(66, -10), 38.0, 84.0, false)
	game.get("entities").add_child(shambler, true)
	var guard: int = 0
	while not shambler.is_winding_up and guard < 180:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.18).timeout
	await RenderingServer.frame_post_draw
	print("SHOT winding=", shambler.is_winding_up, " runner_tint=", runner.modulate,
			" player_hp=", player.hp)
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/threat.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
