extends SceneTree
# godot --headless --path . --script res://tests/hud_pause_test.gd
# Regression: pause must be reachable on touch devices (on-screen button,
# not only ui_cancel), Exit must ask for confirmation instead of quitting
# the match on one tap, low HP must show the vignette warning, and the
# idle joystick ghost must be visible before the first touch.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	get_root().size = Vector2i(1366, 768)
	var settings: Node = get_root().get_node_or_null("SettingsManager")
	var previous_mode: String = str(settings.get("control_mode")) if settings else "auto"
	if settings:
		settings.call("set_control_mode", "mobile")

	var hud_scene: PackedScene = load("res://scenes/ui/HUD.tscn") as PackedScene
	_check(hud_scene != null, "HUD scene failed to load")
	if hud_scene == null:
		_done(settings, previous_mode)
		return
	var hud: Node = hud_scene.instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame

	# On-screen pause button exists, is visible and big enough for a thumb.
	var pause_button: Button = hud.get_node_or_null("HUDRoot/PauseButton") as Button
	_check(pause_button != null, "PauseButton missing from HUD")
	if pause_button != null:
		_check(pause_button.is_visible_in_tree(), "PauseButton not visible")
		_check(pause_button.size.x >= 56.0 and pause_button.size.y >= 56.0,
			"PauseButton too small for touch: %s" % pause_button.size)
		pause_button.pressed.emit()
		await process_frame
		_check(bool(hud.call("is_pause_open")), "pause button did not open pause")
		_check(not bool(hud.call("is_exit_confirm_open")),
			"plain pause must not arm exit confirmation")
		hud.call("resume_game")
		await process_frame
		_check(not bool(hud.call("is_pause_open")), "resume did not close pause")
		_check(not hud.get_tree().paused, "tree still paused after resume")

	# HUD Exit opens the confirmation overlay instead of leaving the match.
	var exit_button: Button = hud.get_node_or_null("HUDRoot/ExitButton") as Button
	_check(exit_button != null, "ExitButton missing from HUD")
	if exit_button != null:
		exit_button.pressed.emit()
		await process_frame
		_check(bool(hud.call("is_exit_confirm_open")),
			"Exit did not open leave-match confirmation")
		var title: Label = hud.get_node_or_null("PauseOverlay") \
			.find_child("PauseTitle", true, false) as Label
		_check(title != null and title.text == tr("Leave the match?"),
			"confirmation title wrong: %s" % (title.text if title else "<none>"))
		hud.call("resume_game")
		await process_frame
		_check(not bool(hud.call("is_pause_open")), "keep-playing did not close overlay")

	# Exit inside plain pause only arms confirmation on the first tap.
	hud.call("open_pause", false)
	await process_frame
	var pause_exit: Button = hud.get_node_or_null("PauseOverlay") \
		.find_child("PauseExitButton", true, false) as Button
	_check(pause_exit != null, "PauseExitButton missing")
	if pause_exit != null:
		pause_exit.pressed.emit()
		await process_frame
		_check(bool(hud.call("is_exit_confirm_open")),
			"first Exit tap in pause must arm confirmation, not leave")
	hud.call("resume_game")
	await process_frame

	# Low-HP vignette: on at <=30%, off when healthy or dead, and it must
	# never block tap-to-fire (mouse filter IGNORE, full-rect).
	var vignette: Control = hud.get_node_or_null("HUDRoot/LowHpVignette") as Control
	_check(vignette != null, "LowHpVignette missing")
	if vignette != null:
		_check(vignette.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"vignette must not block input")
		hud.call("update_low_hp", 0.2)
		_check(bool(hud.call("is_low_hp_warning_active")), "low HP warning inactive at 20%")
		_check(vignette.visible, "vignette hidden at 20% HP")
		hud.call("update_low_hp", 0.9)
		_check(not vignette.visible, "vignette still visible at 90% HP")
		hud.call("update_low_hp", 0.0)
		_check(not bool(hud.call("is_low_hp_warning_active")),
			"low HP warning must hide when dead")

	# Idle joystick ghost shows where the movement thumb goes.
	var joystick: Control = hud.get_node_or_null("HUDRoot/VirtualJoystick") as Control
	_check(joystick != null, "VirtualJoystick missing")
	if joystick != null:
		_check(bool(joystick.call("is_ghost_visible")),
			"joystick ghost not visible while idle in mobile mode")

	hud.get_tree().paused = false
	hud.queue_free()
	await process_frame
	_done(settings, previous_mode)


func _done(settings: Node, previous_mode: String) -> void:
	if settings:
		settings.call("set_control_mode", previous_mode)
	print("HUD pause/low-HP failures: %d" % failures)
	quit(0 if failures == 0 else 1)
