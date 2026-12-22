extends SceneTree
# godot --headless --path . --script res://tests/death_panel_test.gd
# Regression: death without respawn must show a defeat screen with an exit,
# while respawnable death keeps the countdown and hides the exit button.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/ui/DeathPanel.tscn") as PackedScene
	_check(scene != null, "DeathPanel scene failed to load")
	if scene != null:
		var panel: Control = scene.instantiate() as Control
		root.add_child(panel)
		await process_frame
		var exit_button: Button = panel.get_node("VBox/ExitButton") as Button
		var title: Label = panel.get_node("VBox/TitleLabel") as Label
		panel.call("show_defeat", "You were eliminated")
		_check(panel.visible, "Defeat screen is not visible")
		_check(exit_button.visible, "Defeat screen has no visible exit button")
		_check(title.text != "You died", "Defeat screen still shows the respawn title")
		panel.call("show_death", 5.0)
		_check(panel.visible, "Respawn countdown is not visible")
		_check(not exit_button.visible, "Exit button must stay hidden while respawning")
		panel.queue_free()
	print("Death panel regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
