extends Node
## Mode-card play-test harness: captures LevelSelect in RU and SAH,
## where long card titles used to widen only one grid column.
## Usage: godot --resolution 2400x1080 res://tools/level_select_shot.tscn
##   -- out_dir=/abs/dir

var _out_dir: String = "/tmp/level_select_frames"


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	await get_tree().process_frame
	for language: String in ["ru", "sah"]:
		LanguageManager.set_language(language)
		var screen: Node = load("res://scenes/LevelSelect.tscn").instantiate()
		get_tree().root.add_child(screen)
		get_tree().current_scene = screen
		await get_tree().create_timer(1.2).timeout
		await _shot("level-select-%s-2400x1080.png" % language)
		screen.queue_free()
		await get_tree().process_frame
	get_tree().quit(0)


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("level_select_shot saved ", path, " size=", img.get_size())
