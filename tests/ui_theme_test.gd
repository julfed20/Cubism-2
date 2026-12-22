extends SceneTree
# godot --headless --path . --script res://tests/ui_theme_test.gd
# Regression: menu UI must stay juicy — rounded chunky buttons with a 3D
# bottom lip, white outlined text, per-button accents in the main menu and
# readable labels on dark screens (never white squares with black text).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var theme: Theme = load("res://scenes/MenuTheme.tres") as Theme
	_check(theme != null, "MenuTheme failed to load")
	if theme != null:
		var normal := theme.get_stylebox("normal", "Button") as StyleBoxFlat
		_check(normal != null, "Button normal style is not a StyleBoxFlat")
		if normal != null:
			_check(normal.corner_radius_top_left >= 16, "Buttons lost rounded corners")
			_check(normal.border_width_bottom > normal.border_width_top,
				"Buttons lost the 3D bottom lip")
			_check(normal.bg_color != Color.WHITE, "Buttons are white squares again")
		var pressed := theme.get_stylebox("pressed", "Button") as StyleBoxFlat
		_check(pressed != null and normal != null and pressed.bg_color != normal.bg_color,
			"Pressed state looks identical to normal")
		_check(theme.get_color("font_color", "Button") == Color.WHITE,
			"Button text is not white")
		_check(theme.get_color("font_color", "Label") == Color.WHITE,
			"Label text is not white on dark screens")
		_check(theme.has_stylebox("normal", "LineEdit"), "LineEdit has no themed style")
		_check(theme.has_stylebox("slider", "HSlider"), "HSlider has no themed track")

	var scene: PackedScene = load("res://scenes/MainMenu.tscn") as PackedScene
	_check(scene != null, "MainMenu scene failed to load")
	if scene != null:
		var menu: Control = scene.instantiate() as Control
		root.add_child(menu)
		await process_frame
		await process_frame
		var play: Button = menu.find_child("Compaign", true, false) as Button
		var contracts: Button = menu.find_child("Contracts", true, false) as Button
		_check(play != null and contracts != null, "Main menu buttons missing")
		if play != null and contracts != null:
			var play_style := play.get_theme_stylebox("normal") as StyleBoxFlat
			var contracts_style := contracts.get_theme_stylebox("normal") as StyleBoxFlat
			_check(play_style != null and contracts_style != null
				and play_style.bg_color != contracts_style.bg_color,
				"Play and Contracts lost their distinct accent colors")
			_check(play.custom_minimum_size.x >= 560.0 and play.custom_minimum_size.y >= 104.0,
				"Play shrank below the huge primary-action size")
		_check(menu.get_node_or_null("Center/Buttons/Subtitle") != null,
			"Main menu subtitle missing")
		menu.queue_free()
	print("UI theme regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
