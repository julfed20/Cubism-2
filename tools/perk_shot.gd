extends Node
## Play-test harness: in-run perk choice cards after wave 3 (RU),
## hero already owns Tar Trail so the owned line shows.
## Usage: godot --resolution 2400x1080 res://tools/perk_shot.tscn -- out=/abs/prefix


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
	var player: GamePlayer = get_tree().get_first_node_in_group("player") \
			as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	game.set("wave_number", 3)
	game.set("match_status", "Wave 3 cleared — next wave in 7s")
	player.apply_perk("tar_trail")
	var hud: Node = game.get_node_or_null("HUD")
	if hud != null:
		hud.call("_on_perk_offer", ["ricochet", "echo_amp", "portal_blast"], 14.0, str(args.get("reason", "wave"))) # online countdown shown
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/perk")) + "-choice-2400x1080.png"
	print("SHOT saved ", out, " err=", img.save_png(out),
			" size=", img.get_size())
	get_tree().paused = false
	get_tree().quit()
