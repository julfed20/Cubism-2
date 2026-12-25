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

	# VRAM compression (ETC2/ASTC on Android, S3TC/BPTC on desktop)
	# only where it shrinks the shipped package: opaque photo-like
	# backdrops/cards/previews and the glowing portal sheet. Flat
	# pixel-art atlases, the plane and UI icons stay lossless --
	# measured 2026-12-23, ASTC made tileset.png 161 KB -> 1.29 MB
	# in the package because block compression ignores flat colour.
	for vram_path: String in [
			"res://sprites/lobby_bg.jpg",
			"res://sprites/winter/lobby_bg.jpg",
			"res://sprites/maps/city_preview.png",
			"res://sprites/winter/city_preview.png",
			"res://sprites/maps/island_preview.png",
			"res://sprites/winter/island_preview.png",
			"res://sprites/modes/classic.png",
			"res://sprites/modes/battle_royale.png",
			"res://sprites/winter/classic.png",
			"res://sprites/winter/battle_royale.png",
			"res://sprites/effects/portal_animation.png"]:
		var import_text: String = FileAccess.get_file_as_string(
				vram_path + ".import")
		_check(import_text.contains("compress/mode=2"),
				vram_path + " must stay VRAM-compressed (mode=2)")
	for lossless_path: String in [
			"res://sprites/tileset.png",
			"res://sprites/city_tiles.png",
			"res://sprites/island_tiles.png",
			"res://sprites/plane_top.png",
			"res://sprites/ui/mobile_controls_icons.png",
			"res://sprites/hero_sheet.png"]:
		var import_text: String = FileAccess.get_file_as_string(
				lossless_path + ".import")
		_check(import_text.contains("compress/mode=0"),
				lossless_path + " must stay lossless (mode=0)")
	# Full-screen menu backdrops and the desert card are photographic:
	# lossless import shipped them at 2.93 + 2.77 MB in the web .pck
	# (source JPGs are 0.7 MB), the biggest single chunk of the
	# 37 MB package CrazyGames wants slim. Lossy (mode=1, q0.85/0.8)
	# keeps them behind UI/cards where WebP artifacts do not read.
	for lossy_path: String in [
			"res://sprites/ui/menu_bg_warm.jpg",
			"res://sprites/ui/menu_bg_winter.jpg",
			"res://sprites/maps/desert_preview.png"]:
		var import_text: String = FileAccess.get_file_as_string(
				lossy_path + ".import")
		_check(import_text.contains("compress/mode=1"),
				lossy_path + " must stay lossy (mode=1, web package size)")
	# Web ships both VRAM variants: mobile browsers often lack S3TC.
	_check(presets.contains(
			"vram_texture_compression/for_mobile=true"),
			"web preset must ship the mobile VRAM variant")
	_check(presets.count("sprites/menu_screen_default1.jpg")
			>= preset_count,
			"unused menu_screen_default1.jpg must stay out of exports")

	print("perf_assets failures: ", failures)
	quit(0 if failures == 0 else 1)
