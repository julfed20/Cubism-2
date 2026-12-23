extends SceneTree
# godot --headless --path . --script res://tests/main_menu_test.gd
# Regression: main menu must show the game title and keep the Contracts
# button inside the grouped menu buttons (not floating at the right edge).
# The title "2" must exist exactly once, in gold: a white "CUBISM 2" face
# under the tilted gold digit made it read as two digits.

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
			_check(title.text == "CUBISM",
				"White title face must be CUBISM only, got: " + title.text)
			_check(title.visible, "Main menu title is not visible")
			var gold_two: Label = title.get_node_or_null("GoldTwo") as Label
			_check(gold_two != null, "Main menu title has no gold 2")
			if gold_two != null:
				_check(gold_two.text == "2", "Gold title digit is not 2")
				var gold: Color = gold_two.get_theme_color("font_color")
				_check(gold.r > 0.9 and gold.g > gold.b and gold.b < 0.6,
					"Title 2 is not gold: " + str(gold))
			for child: Node in title.get_children():
				if child is Label and child != gold_two:
					_check(not (child as Label).text.contains("2"),
						"Extrude layer still draws a second 2: "
						+ (child as Label).text)
		var contracts: Button = menu.find_child("Contracts", true, false) as Button
		_check(contracts != null, "Contracts button is not in the grouped menu buttons")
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
