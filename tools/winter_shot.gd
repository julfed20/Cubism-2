extends Node
## Winter event screenshot harness.
## Usage: xvfb-run godot --path . --resolution 2400x1080 \
##   res://tools/winter_shot.tscn -- phase=menu|island|city|join \
##   out=/abs/shot.png
## Menu/join go through a real scene change (ui_shot's add_child leaves
## the menu column off-centre); island/city are real classic gameplay
## standing at spawn with a few zombies herded into frame.


func _ready() -> void:
	# change_scene_to_file frees the current scene (this harness), so
	# the work runs on a runner node parented to the root, which
	# survives the scene change.
	if name != "WinterShotRunner":
		var runner: Node = get_script().new()
		runner.name = "WinterShotRunner"
		get_tree().root.add_child.call_deferred(runner)
		return
	_run()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "menu"))
	var out := str(args.get("out", "/tmp/winter-shot.png"))
	match phase:
		"menu", "join", "settings":
			var scene_path := "res://scenes/MainMenu.tscn"
			if phase == "join":
				scene_path = "res://scenes/JoinRoom.tscn"
			elif phase == "settings":
				scene_path = "res://scenes/Settings.tscn"
			get_tree().change_scene_to_file(scene_path)
			await get_tree().create_timer(2.2).timeout
		"island", "city":
			SettingsManager.control_mode = "mobile"
			GameState.current_level = 2 if phase == "city" else 1
			GameState.current_mode = "classic"
			var game: Node = load("res://scenes/Game.tscn").instantiate()
			get_tree().root.add_child(game)
			get_tree().current_scene = game
			await get_tree().create_timer(1.2).timeout
			# Herd a few zombies near the hero so Santa hats are in frame.
			var player: Node2D = get_tree().get_first_node_in_group("player")
			if player != null:
				var offsets := [Vector2(-260, -120), Vector2(240, -160),
					Vector2(300, 90), Vector2(-300, 110)]
				var i: int = 0
				for zombie: Node in get_tree().get_nodes_in_group("enemy"):
					if i >= offsets.size():
						break
					if zombie is Node2D:
						(zombie as Node2D).global_position = \
							player.global_position + offsets[i]
						i += 1
				player.camera.reset_smoothing()
			await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out)
	print("WINTERSHOT ", phase, " saved ", out, " err=", err,
		" size=", img.get_size(),
		" draw_calls=",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
