extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (included in run_all)
# Guards the 2026-12-23 optimization sprint: generated sheets must stay
# near their on-screen size (portal frame was 443 px shown at ~76 world
# px, lobby background a 2.8 MB PNG), dev-only trees must stay out of
# exports, and rendering stays capped at the 60 fps the game is tuned
# for (uncapped 120 Hz rendering only heats phones).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _check_texture(path: String, max_width: int, max_height: int,
		max_kb: int) -> void:
	var texture: Texture2D = load(path) as Texture2D
	_check(texture != null, path + " missing")
	if texture != null:
		_check(texture.get_width() <= max_width
				and texture.get_height() <= max_height,
				"%s is %dx%d, cap %dx%d (tools/optimize_assets.py)"
				% [path, texture.get_width(), texture.get_height(),
				max_width, max_height])
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_check(file != null, path + " unreadable")
	if file != null:
		_check(file.get_length() <= max_kb * 1024,
				"%s is %d KB, cap %d KB"
				% [path, file.get_length() / 1024, max_kb])


func _run() -> void:
	_check_texture("res://sprites/effects/portal_animation.png",
			1024, 512, 800)
	_check_texture("res://sprites/ui/mobile_controls_icons.png",
			1024, 512, 500)
	_check_texture("res://sprites/effects/melee_slash_sheet.png",
			1086, 362, 120)
	_check_texture("res://sprites/maps/city_preview.png", 800, 360, 650)
	_check_texture("res://sprites/lobby_bg.jpg", 1600, 900, 500)
	_check(not FileAccess.file_exists("res://sprites/lobby_bg.png"),
			"lobby_bg.png is back; the JPG is the shipped backdrop")

	# Every export preset excludes dev-only trees.
	var presets: String = FileAccess.get_file_as_string(
			"res://export_presets.cfg")
	var preset_count: int = presets.count("exclude_filter=")
	_check(preset_count >= 3, "export presets missing")
	for excluded: String in ["tests/**", "tools/**", "gdtoolkit/**"]:
		_check(presets.count(excluded) >= preset_count,
				"some export preset ships " + excluded)

	_check(int(ProjectSettings.get_setting(
			"application/run/max_fps", 0)) == 60,
			"max_fps must stay 60 (battery/heat on 120 Hz phones)")

	print("perf_assets failures: ", failures)
	quit(0 if failures == 0 else 1)
