extends Node
## Play-test harness: BR match -> skip cutscene -> JUMP -> steer hard
## right under the parachute, then screenshot and print the hero's
## screen position (must stay at screen centre; camera-drift bug).
## Usage: godot --resolution 2400x1080 res://tools/parachute_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "battle_royale"
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(1.0).timeout
	var drop: BrDrop = _find_drop(game)
	if drop == null:
		print("SHOT ERROR: BrDrop not found")
		get_tree().quit(1)
		return
	drop._to_flight()
	await get_tree().create_timer(0.5).timeout
	drop.jump()
	Input.action_press("ui_right")
	await get_tree().create_timer(1.6).timeout
	Input.action_release("ui_right")
	await RenderingServer.frame_post_draw
	var player: GamePlayer = drop._player
	var screen_pos: Vector2 = get_viewport().get_canvas_transform() * player.global_position
	var vp: Vector2 = get_viewport().get_visible_rect().size
	print("SHOT hero_screen=", screen_pos, " viewport=", vp,
		" centre_offset=", screen_pos - vp * 0.5,
		" smoothing=", player.camera.position_smoothing_enabled)
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/parachute.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()


func _find_drop(node: Node) -> BrDrop:
	if node is BrDrop:
		return node as BrDrop
	for child: Node in node.get_children():
		var found: BrDrop = _find_drop(child)
		if found != null:
			return found
	return null
