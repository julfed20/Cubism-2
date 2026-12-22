extends SceneTree
# godot --headless --path . --script res://tests/main_menu_test.gd
# Regression: main menu must show the game title and keep the Contracts
# button inside the main button column (not floating at the right edge).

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
		var contracts: Button = menu.get_node_or_null("Center/Buttons/Contracts") as Button
		_check(contracts != null, "Contracts button is not in the main button column")
		if contracts != null:
			_check(contracts.visible, "Contracts button is not visible")
			_check(contracts.text == "Contracts", "Contracts button text changed")
			_check(contracts.pressed.get_connections().size() > 0,
				"Contracts button has no pressed connection")
		_check(menu.get_node_or_null("Contracts") == null,
			"Floating Contracts button still exists outside the column")
		menu.queue_free()
	print("Main menu regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
