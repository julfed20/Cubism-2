extends SceneTree
## Screenshot helper for UI work (needs a display, e.g. xvfb-run):
##   xvfb-run godot --path . --resolution 2400x1080 \
##     --script res://tools/ui_shot.gd -- res://scenes/MainMenu.tscn /tmp/menu.png
## Optional 3rd user arg "mobile" forces mobile controls (HUD shots),
## 4th arg is how many frames to wait before capturing (default 90).

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: ui_shot.gd -- <scene> <out.png> [mobile] [frames]")
		quit(2)
		return
	var scene_path: String = args[0]
	var out_path: String = args[1]
	if args.size() > 2 and args[2] == "mobile":
		var settings: Node = root.get_node_or_null("SettingsManager")
		if settings != null:
			settings.call("set_control_mode", "mobile")
	var wait_frames: int = int(args[3]) if args.size() > 3 else 90
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_error("cannot load " + scene_path)
		quit(2)
		return
	root.add_child(scene.instantiate())
	for i in range(wait_frames):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var err: Error = image.save_png(out_path)
	print("ui_shot: %s -> %s (%dx%d, err %d)" % [scene_path, out_path, image.get_width(), image.get_height(), err])
	quit(0 if err == OK else 1)
