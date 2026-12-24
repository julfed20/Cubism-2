extends SceneTree
# Regression: gradual tutorial (owner spec 2026-12-24). Teaching is
# as-needed, never dumped all at once: joystick -> explore the map
# (free play, no dim) -> aim/shoot. Dash and reload are taught
# later in context, not here. Skip works, the finish unpauses and
# persists tutorial_done, and a learned tutorial never repeats.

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

	# Spotlight shape (owner 2026-12-24: the hero cut-out was a
	# sharp bright SQUARE): both holes are round ellipses with a
	# feathered edge -- bright centre, fully dim corners, a soft
	# ramp between, and overlapping holes never bite each other.
	overlay.set("dim_alpha", 0.74)
	overlay.call("set_hole", Rect2(400, 300, 200, 200), false)
	overlay.set("hole2_rect", Rect2(900, 300, 240, 240))
	var alpha_at := func(pos: Vector2) -> float:
		return float(overlay.call("spotlight_alpha_at", pos))
	_check(alpha_at.call(Vector2(500, 400)) < 0.01,
			"spotlight: main hole centre must be bright")
	_check(alpha_at.call(Vector2(1020, 420)) < 0.01,
			"spotlight: second hole centre must be bright")
	_check(alpha_at.call(Vector2(400, 300)) > 0.70,
			"spotlight: main hole corner must be dim, not a square")
	_check(alpha_at.call(Vector2(900, 300)) > 0.70,
			"spotlight: second hole corner must be dim, not a square")
	var feather_mid: float = alpha_at.call(Vector2(500 + 104 + 15, 400))
	_check(feather_mid > 0.05 and feather_mid < 0.70,
			"spotlight: edge must feather, got %f" % feather_mid)
	_check(alpha_at.call(Vector2(700, 400)) > 0.70,
			"spotlight: far from both holes must be full dim")
	overlay.set("hole2_rect", Rect2(520, 300, 240, 240))
	_check(alpha_at.call(Vector2(560, 400)) < 0.01,
			"spotlight: overlapping holes must stay bright between")
	overlay.set("hole2_rect", Rect2())
	hud.call("_refresh_tutorial_step")

	# A bare touch is not enough: the joystick must really drag.
	var joystick: Control = hud.get_node("HUDRoot/VirtualJoystick")
	joystick.set("value", Vector2.RIGHT)
	hud.call("_update_tutorial")
	_check(str(hud.call("tutorial_step_name")) == "explore",
			"tutorial: joystick drag must advance to explore, got %s"
			% str(hud.call("tutorial_step_name")))
	joystick.set("value", Vector2.ZERO)
	hud.call("_update_tutorial")
	_check(is_equal_approx(float(overlay.get("dim_alpha")), 0.0),
			"tutorial: explore must not dim the map")
	hud.call("_tutorial_action_done", "explore")
	_check(str(hud.call("tutorial_step_name")) == "aim",
			"tutorial: explore must advance to aim, got %s"
			% str(hud.call("tutorial_step_name")))
	_check(bool(overlay.get("show_crosshair")),
			"tutorial: aim step must draw the crosshair")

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

	# Shooting the target finishes the safe tutorial: dash and
	# reload are taught later in context, not dumped here.
	_check(not bool(hud.call("is_tutorial_active")),
		"tutorial: aim tap must finish the tutorial")
	_check(not overlay.visible, "tutorial: overlay must hide at the end")
	_check(not _is_paused(), "tutorial: finish must unpause the fight")
	_check(GameState.tutorial_done,
		"tutorial: finish must persist tutorial_done")

	# Learned once, never repeated on later launches.
	hud.set("_tutorial_started", false)
	hud.call("start_tutorial")
	await process_frame
	_check(not bool(hud.call("is_tutorial_active")),
		"tutorial: a learned tutorial must not repeat")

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
