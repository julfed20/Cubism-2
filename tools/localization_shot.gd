extends Node
## Localization play-test harness: captures the Settings screen in RU
## (the "Now playing:" label) and the in-game HUD in SAH (the dash
## button), the two surfaces that shipped with English fallbacks.
## Usage: godot --resolution 2400x1080 res://tools/localization_shot.tscn
##   -- out_dir=/abs/dir

var _out_dir: String = "/tmp/localization_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	# Settings in Russian.
	LanguageManager.set_language("ru")
	var settings: Node = load("res://scenes/Settings.tscn").instantiate()
	add_child(settings)
	get_tree().current_scene = settings
	await get_tree().create_timer(1.2).timeout
	await _shot("settings-ru-2400x1080.png")
	settings.queue_free()
	await get_tree().process_frame
	# HUD in Sakha: dash button must read ЫСТАНЫЫ, not DASH.
	LanguageManager.set_language("sah")
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	await _shot("hud-sah-2400x1080.png")
	get_tree().quit(0)


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("localization_shot saved ", path, " size=", img.get_size())
