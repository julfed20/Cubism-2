extends Node
## Play-test harness: spotlight tutorial over the opening action
## scene, one step per shot.
## Usage: godot --resolution 2400x1080 res://tools/tutorial_shot.tscn -- out=/abs/shot.png [step=move|aim|dash|reload] [locale=ru]

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false
	GameState._instant_action_pending = true
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	# Let the HUD start the tutorial (it pauses the fight).
	await get_tree().create_timer(0.6).timeout
	var hud: Node = game.get_node_or_null("HUD")
	if hud == null or not bool(hud.call("is_tutorial_active")):
		print("SHOT ERROR: tutorial not active")
		get_tree().quit(1)
		return
	var wanted: String = str(args.get("step", "move"))
	for action: String in ["move", "aim", "dash", "reload"]:
		if action == wanted:
			break
		hud.call("_tutorial_action_done", action)
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/tutorial.png"))
	print("SHOT saved ", out, " err=", img.save_png(out),
			" size=", img.get_size(),
			" step=", hud.call("tutorial_step_name"),
			" paused=", get_tree().paused)
	get_tree().quit()
