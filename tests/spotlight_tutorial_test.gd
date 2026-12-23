extends SceneTree
# Regression: spotlight tutorial (owner request 2026-12-23). Inside
# the opening action scene the game pauses, the screen darkens
# except the control to learn, and each step (joystick -> aim tap ->
# dash -> reload) advances only on the real action. Skip works, the
# finish unpauses and persists tutorial_done.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _is_paused() -> bool:
	return get_root().get_tree().paused


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	get_root().size = Vector2i(1366, 768)
	var previous_tutorial_done: bool = GameState.tutorial_done
	var previous_control_mode: String = SettingsManager.control_mode
	SettingsManager.set_control_mode("mobile")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.tutorial_done = false

	var hud: Node = load("res://scenes/ui/HUD.tscn").instantiate()
	get_root().add_child(hud)
	await process_frame
	await process_frame
	hud.call("start_tutorial")
	await process_frame

	var overlay: Control = hud.get_node_or_null(
			"HUDRoot/TutorialOverlay") as Control
	_check(overlay != null and overlay.visible,
			"tutorial: overlay must show")
	_check(overlay != null
			and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"tutorial: dim must never eat the highlighted press")
	_check(_is_paused(), "tutorial: game must pause while teaching")
	_check(str(hud.call("tutorial_step_name")) == "move",
			"tutorial: first step is the joystick, got %s"
			% str(hud.call("tutorial_step_name")))
	_check(overlay.get("hole_rect").position.x < 420.0,
			"tutorial: joystick hole must sit on the left, got %s"
			% str(overlay.get("hole_rect")))

	# A bare touch is not enough: the joystick must really drag.
	var joystick: Control = hud.get_node("HUDRoot/VirtualJoystick")
	joystick.set("value", Vector2.RIGHT)
	hud.call("_update_tutorial")
	_check(str(hud.call("tutorial_step_name")) == "aim",
			"tutorial: joystick drag must advance to aim, got %s"
			% str(hud.call("tutorial_step_name")))
	_check(bool(overlay.get("show_crosshair")),
			"tutorial: aim step must draw the crosshair")
	joystick.set("value", Vector2.ZERO)

	# Tapping far from the target does nothing; tapping it advances.
	var miss := InputEventScreenTouch.new()
	miss.position = Vector2(80, 80)
	miss.pressed = true
	hud.call("_input", miss)
	_check(str(hud.call("tutorial_step_name")) == "aim",
			"tutorial: a miss must not advance the aim step")
	var tap := InputEventScreenTouch.new()
	tap.position = overlay.get("hole_center")
	tap.pressed = true
	hud.call("_input", tap)
	_check(str(hud.call("tutorial_step_name")) == "dash",
			"tutorial: target tap must advance to dash, got %s"
			% str(hud.call("tutorial_step_name")))

	var dash_button: Button = hud.get_node("HUDRoot/DashButton")
	_check((overlay.get("hole_rect") as Rect2).has_point(
			dash_button.get_global_rect().get_center()),
			"tutorial: dash hole must spotlight the dash button")
	dash_button.pressed.emit()
	_check(str(hud.call("tutorial_step_name")) == "reload",
			"tutorial: dash press must advance to reload, got %s"
			% str(hud.call("tutorial_step_name")))

	var reload_button: Button = hud.get_node("HUDRoot/ReloadButton")
	_check((overlay.get("hole_rect") as Rect2).has_point(
			reload_button.get_global_rect().get_center()),
			"tutorial: reload hole must spotlight the reload button")
	reload_button.pressed.emit()
	_check(not bool(hud.call("is_tutorial_active")),
			"tutorial: reload press must finish the tutorial")
	_check(not overlay.visible, "tutorial: overlay must hide at the end")
	_check(not _is_paused(), "tutorial: finish must unpause the fight")
	_check(GameState.tutorial_done,
			"tutorial: finish must persist tutorial_done")

	# Skip path: a returning player can bail out in one tap.
	GameState.tutorial_done = false
	hud.set("_tutorial_started", false)
	hud.call("start_tutorial")
	await process_frame
	_check(_is_paused(), "tutorial: restart must pause again")
	var skip_button: Button = hud.get_node(
			"HUDRoot/TutorialOverlay/TutorialSkipButton")
	skip_button.pressed.emit()
	_check(not bool(hud.call("is_tutorial_active")) and not _is_paused(),
			"tutorial: skip must finish and unpause")

	hud.queue_free()
	await process_frame
	GameState.tutorial_done = previous_tutorial_done
	GameState._save_progress()
	SettingsManager.set_control_mode(previous_control_mode)
	print("spotlight_tutorial_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
