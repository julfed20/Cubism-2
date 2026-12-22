extends Node
## Temporary layout play-test harness: loads a scene at the current window
## resolution, waits, dumps visible Control rects and saves a screenshot.
## Usage: godot --resolution WxH res://tools/mobile_shot.tscn -- \
##   scene=res://scenes/MainMenu.tscn out=/abs/shot.png wait=2.0 mode=mobile game_mode=classic

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = str(args.get("mode", "mobile"))
	GameState.current_mode = str(args.get("game_mode", "classic"))
	var scene_path := str(args.get("scene", "res://scenes/MainMenu.tscn"))
	var packed: PackedScene = load(scene_path)
	var inst: Node = packed.instantiate()
	add_child(inst)
	get_tree().current_scene = inst
	if args.has("safe"):
		var parts := str(args["safe"]).split(",")
		var insets := Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
		if inst is Control:
			# Stop the scene's own safe-area hook from recomputing the
			# simulated insets back to the desktop's zero.
			for conn: Dictionary in (inst as Control).resized.get_connections():
				(inst as Control).resized.disconnect(conn["callable"])
			SafeArea.apply_insets(inst as Control, insets)
		var hud: Node = inst.get_node_or_null("HUD")
		if hud != null and hud.has_method("apply_safe_area_insets"):
			hud.call("apply_safe_area_insets", insets)
	var wait := float(args.get("wait", "2.0"))
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var vp := get_viewport().get_visible_rect()
	print("SHOT window=", DisplayServer.window_get_size(), " viewport=", vp.size)
	_dump(inst, 0)
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/shot.png"))
	var err := img.save_png(out)
	print("SHOT saved ", out, " err=", err, " size=", img.get_size())
	get_tree().quit()

func _dump(node: Node, depth: int) -> void:
	if depth > 4:
		return
	if node is Control:
		var c := node as Control
		if c.is_visible_in_tree() and c.size.x > 1.0 and c.size.y > 1.0:
			var r := c.get_global_rect()
			print("RECT ", c.name, " x=", int(r.position.x), " y=", int(r.position.y),
				" w=", int(r.size.x), " h=", int(r.size.y))
	for child in node.get_children():
		_dump(child, depth + 1)
