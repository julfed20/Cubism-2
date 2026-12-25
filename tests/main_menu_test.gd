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
			_check(title.text == "ROOTRING", "Main menu title is not ROOTRING")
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
			var expected := "ROOTRING " + str(ProjectSettings.get_setting(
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
		# Browser build has no online: Find Match / Create Room must
		# be off in the menu itself, with the translated explanation
		# visible -- not tappable into a dead room screen.
		var join_button := menu.find_child("JoinRoom", true, false) as Button
		var create_button := menu.find_child("CreateRoom", true, false) as Button
		var online_note := menu.find_child("OnlineNote", true, false) as Label
		_check(join_button != null and create_button != null,
			"Online buttons missing from menu")
		_check(online_note != null, "OnlineNote label missing from menu")
		if join_button != null and create_button != null and online_note != null:
			menu.call("_apply_online_availability", false)
			_check(join_button.disabled, "Find Match stays live on web")
			_check(create_button.disabled, "Create Room stays live on web")
			_check(online_note.visible, "Web online note not shown")
			_check(online_note.text.length() > 20,
				"Web online note lost its explanation: " + online_note.text)
			menu.call("_apply_online_availability", true)
			_check(not join_button.disabled, "Find Match off on desktop")
			_check(not create_button.disabled, "Create Room off on desktop")
			_check(not online_note.visible, "Web online note shown on desktop")
		menu.queue_free()
	print("Main menu regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
