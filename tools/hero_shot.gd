extends Node
## Hero animation play-test harness: loads the real Game scene (classic,
## mobile controls), captures idle, then walks right capturing a frame
## sequence for a GIF, then a dash still. Screenshots land in out_dir.
## Usage: godot --resolution 2400x1080 res://tools/hero_shot.tscn -- \
##   out_dir=/abs/dir

var _out_dir: String = "/tmp/hero_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	var inst: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(inst)
	get_tree().current_scene = inst
	await get_tree().create_timer(1.6).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	if player == null:
		push_error("hero_shot: local player not found")
		get_tree().quit(1)
		return
	# Aim to the right so the body faces the walk direction.
	get_viewport().warp_mouse(Vector2(1900, 540))
	await _shot("hero-walk-idle-2400x1080.png")
	# Walk right for ~2.4 s, capturing every 3rd frame (~20 fps GIF).
	Input.action_press("ui_right")
	var captured: int = 0
	for i in 144:
		await get_tree().process_frame
		if i % 3 == 0:
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/seq-%03d.png" % [_out_dir, captured])
			captured += 1
		if i == 72:
			await _shot("hero-walk-mid-2400x1080.png")
	Input.action_release("ui_right")
	print("hero_shot captured ", captured, " sequence frames, hero frame=",
			(player.get_node("Sprite2D") as Sprite2D).frame)
	# Settle to idle, then dash still.
	await get_tree().create_timer(0.8).timeout
	player.try_dash(Vector2.RIGHT)
	await get_tree().create_timer(0.07).timeout
	await _shot("hero-walk-dash-2400x1080.png")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("hero_shot saved ", path, " size=", img.get_size())
