extends Node
## Play-test harness: mode cards (2x2, incl. Desert Royale).
## Usage: godot --resolution 2400x1080 res://tools/level_select_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	TranslationServer.set_locale("ru")
	var level_select: Node = load("res://scenes/LevelSelect.tscn").instantiate()
	add_child(level_select)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/level_select.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
