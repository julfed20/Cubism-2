extends SceneTree
# godot --headless --path . --script res://tests/main_menu_test.gd
# Regression: main menu must show the game title and keep the Contracts
# button inside the grouped menu buttons (not floating at the right edge).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/MainMenu.tscn") as PackedScene
	_check(scene != null, "MainMenu scene failed to load")
	if scene != null:
		var menu: Control = scene.instantiate() as Control
		root.add_child(menu)
		await process_frame
		var title: Label = menu.get_node_or_null("Center/Buttons/Title") as Label
		_check(title != null, "Main menu has no title label")
		if title != null:
			_check(title.text == "CUBISM 2", "Main menu title is not CUBISM 2")
			_check(title.visible, "Main menu title is not visible")
		var contracts: Button = menu.find_child("Contracts", true, false) as Button
		_check(contracts != null, "Contracts button is not in the grouped menu buttons")
		if contracts != null:
			_check(contracts.visible, "Contracts button is not visible")
			_check(contracts.text == "Contracts", "Contracts button text changed")
			_check(contracts.pressed.get_connections().size() > 0,
				"Contracts button has no pressed connection")
		_check(menu.get_node_or_null("Contracts") == null,
			"Floating Contracts button still exists outside the column")
		# Version label must match the build version CI bumps per push,
		# not a hardcoded scene string (it lagged at 1.0.36 vs 1.0.39).
		var version_label := menu.get_node_or_null("Version") as Label
		_check(version_label != null, "Main menu has no version label")
		if version_label != null:
			var expected := "Cubism Two " + str(ProjectSettings.get_setting(
				"application/config/version", ""))
			_check(version_label.text == expected,
				"Version label '%s' != build version '%s'"
				% [version_label.text, expected])
		# Buttons are never invisible during the staggered entrance, and
		# the entrance finishes even with a paused tree (QA bot found
		# Settings nearly invisible when a pause leaked into the menu).
		var settings := menu.find_child("Settings", true, false) as Button
		_check(settings != null, "Settings button missing")
		if settings != null:
			_check(settings.modulate.a >= 0.6,
				"Settings button starts invisible (alpha %.2f)"
				% settings.modulate.a)
			(Engine.get_main_loop() as SceneTree).paused = true
			await create_timer(1.0, true, false, true).timeout
			(Engine.get_main_loop() as SceneTree).paused = false
			_check(settings.modulate.a > 0.99,
				"Settings entrance stuck at alpha %.2f under pause"
				% settings.modulate.a)
		menu.queue_free()
	print("Main menu regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
