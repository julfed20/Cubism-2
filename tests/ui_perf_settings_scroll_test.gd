extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (included in run_all)
# Guards the 2026-12-23 playtest fixes: the Settings screen must scroll
# (lower options were cut off and unreachable), and the living menu
# background must stay cheap (cached gradient textures, no per-frame
# allocations) so the menu animation can run at a full 60 fps.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	await _check_settings_scrolls()
	await _check_menu_background_cheap()
	_check_glow_quantized()
	get_root().size = Vector2i(1366, 768)
	print("UI perf/settings-scroll failures: %d" % failures)
	quit(0 if failures == 0 else 1)


func _check_settings_scrolls() -> void:
	get_root().size = Vector2i(1366, 768) # base viewport; form is taller
	var scene: PackedScene = load("res://scenes/Settings.tscn") as PackedScene
	_check(scene != null, "Settings scene failed to load")
	if scene == null:
		return
	var settings: Node = scene.instantiate()
	get_root().add_child(settings)
	await process_frame
	await process_frame
	var scroll: ScrollContainer = settings.get_node_or_null("Scroll") as ScrollContainer
	_check(scroll != null, "Settings has no ScrollContainer (options unreachable)")
	if scroll != null:
		_check(scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED,
			"Settings vertical scrolling is disabled")
		_check(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,
			"Settings must not scroll sideways")
		var form: Control = scroll.find_child("Form", true, false) as Control
		_check(form != null, "Settings form is not inside the ScrollContainer")
		var back: Control = settings.get_node_or_null("Back") as Control
		_check(back != null and not scroll.is_ancestor_of(back),
			"Back button must stay fixed outside the scroll area")
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		_check(bar.max_value > bar.page,
			"Settings content fits without scrolling at 1366x768 (max %.0f page %.0f)"
			% [bar.max_value, bar.page])
		# Scroll to the very bottom: the last option must be fully visible.
		scroll.scroll_vertical = int(bar.max_value)
		await process_frame
		await process_frame
		var language: Control = settings.find_child("LanguageOption", true, false) as Control
		_check(language != null, "LanguageOption missing")
		if language != null:
			var rect: Rect2 = language.get_global_rect()
			_check(rect.end.y <= 769.0 and rect.position.y >= 0.0,
				"LanguageOption not fully reachable by scrolling: %s" % rect)
	settings.queue_free()
	await process_frame


func _check_menu_background_cheap() -> void:
	get_root().size = Vector2i(1366, 768)
	var scene: PackedScene = load("res://scenes/MainMenu.tscn") as PackedScene
	_check(scene != null, "MainMenu scene failed to load")
	if scene == null:
		return
	var menu: Node = scene.instantiate()
	get_root().add_child(menu)
	await process_frame
	await process_frame
	var background: Control = menu.get_node_or_null("Background") as Control
	_check(background != null, "menu Background missing")
	if background != null:
		var constants: Dictionary = background.get_script().get_script_constant_map()
		_check(constants.has("REDRAW_INTERVAL")
			and float(constants["REDRAW_INTERVAL"]) <= 1.0 / 60.0,
			"menu background does not redraw every frame (no 60 fps)")
		_check(background.get("_sky_texture") != null,
			"menu sky is not a cached gradient texture")
		_check(background.get("_vignette_texture") != null,
			"menu vignette is not a cached gradient texture")
	var source: String = FileAccess.get_file_as_string("res://scripts/menu_background.gd")
	_check(not source.contains("strips := 200") and not source.contains("bands := 48"),
		"menu background went back to hundreds of alpha rects per frame")
	menu.queue_free()
	await process_frame


func _check_glow_quantized() -> void:
	var face_script: GDScript = load("res://scripts/candy_face.gd") as GDScript
	var face: Control = face_script.new() as Control
	face.call("set_glow_strength", 0.513)
	_check(is_equal_approx(float(face.get("glow_strength")), 0.52),
		"breathing glow is not quantized (redraw every tween step)")
	face.free()
