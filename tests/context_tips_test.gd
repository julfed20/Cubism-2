extends SceneTree
# Regression: contextual lessons (owner playtest 2026-12-23). Ring
# zombies start far enough that the FIGHT text is gone before they
# can hit; the tutorial hole sits exactly on the joystick ghost;
# situational tips show once, never pause, and end on the real action.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Fastest ring zombie (runner, capped 165) over the whole text
	# sequence (gone at 3.2 s) must still be well outside attack range.
	var game_script: GDScript = load("res://scripts/game.gd")
	var radius: float = float(game_script.get("HOOK_RING_RADIUS"))
	var squash: float = float(game_script.get("HOOK_RING_Y_SQUASH"))
	# Zombies also hold 2.7 s while the text is up, so by the time
	# it is gone (3.2 s) they have closed only 0.5 s of ground.
	_check(radius * squash - 165.0 * 0.5 > 200.0,
			"tips: ring too close, text still up when zombies hit")

	get_root().size = Vector2i(2400, 1080)
	var previous_mode: String = SettingsManager.control_mode
	var previous_tips: Dictionary = GameState.context_tips_done.duplicate()
	SettingsManager.set_control_mode("mobile")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.context_tips_done = {}

	var hud: Node = load("res://scenes/ui/HUD.tscn").instantiate()
	get_root().add_child(hud)
	await process_frame
	await process_frame

	# Hole exactly over the joystick ghost base.
	var joystick: Control = hud.get_node("HUDRoot/VirtualJoystick")
	var hole: Rect2 = hud.call("_tutorial_hole", "move")
	_check(hole.get_center().distance_to(
			joystick.call("ghost_center_global")) < 1.0,
			"tips: joystick hole off the ghost, hole %s ghost %s"
			% [str(hole.get_center()),
			str(joystick.call("ghost_center_global"))])

	# A situational tip: shows, does not pause, ends on the action,
	# and never shows again.
	_check(bool(hud.call("show_context_tip", "dash_runner",
			"Runner!", Rect2(), "dash")), "tips: tip must show")
	_check(not get_root().get_tree().paused,
			"tips: contextual tip must not pause (online)")
	hud.call("_tutorial_action_done", "dash")
	_check(not bool(hud.call("context_tip_active")),
			"tips: real dash must end the tip")
	_check(GameState.context_tip_done("dash_runner"),
			"tips: finished tip must persist as done")
	hud.set("_tip_cooldown_until_msec", 0)
	_check(not bool(hud.call("show_context_tip", "dash_runner",
			"Runner!", Rect2(), "dash")),
			"tips: a done tip must never show again")

	hud.queue_free()
	SettingsManager.set_control_mode(previous_mode)
	GameState.context_tips_done = previous_tips
	GameState._save_progress()
	if failures == 0:
		print("context_tips_test: PASS")
	quit(1 if failures > 0 else 0)
