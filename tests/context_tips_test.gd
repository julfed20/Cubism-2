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
	# Dash learned once (gradual tutorial, owner 2026-12-24): the
	# other dash-dodge lessons never repeat after a real dash.
	_check(not bool(hud.call("show_context_tip", "dash_spitter",
			"Spitter!", Rect2(), "dash")),
			"tips: dash lesson must not repeat for the spitter")
	_check(not bool(hud.call("show_context_tip", "dash_boss",
			"Boss!", Rect2(), "dash")),
			"tips: dash lesson must not repeat for the boss")
	# A lesson ignored until timeout was not learned: reload teaches
	# again at the next empty magazine instead of vanishing.
	_check(bool(hud.call("show_context_tip", "reload_empty",
			"Reload!", Rect2(), "reload")),
			"tips: reload lesson shows at the empty magazine")
	hud.set("_tip_deadline_msec", 0)
	hud.call("_update_tutorial")
	_check(not bool(hud.call("context_tip_active")),
			"tips: timed-out lesson hides")
	_check(not GameState.context_tip_done("reload_empty"),
			"tips: timed-out reload lesson is not learned")
	hud.set("_tip_cooldown_until_msec", 0)
	_check(bool(hud.call("show_context_tip", "reload_empty",
			"Reload!", Rect2(), "reload")),
			"tips: reload lesson teaches again next time")
	hud.call("_tutorial_action_done", "reload")
	_check(GameState.context_tip_done("reload_empty"),
			"tips: real reload learns the lesson for good")

	# Stacked HUD plates form one visual rectangle (owner 0:23):
	# match / boss / portal share both edges, and so does the left
	# health / coins / shop / armor column.
	var match_panel: Control = hud.get_node("HUDRoot/MatchPanel")
	for plate_name: String in ["BossPanel", "PortalToast"]:
		var plate: Control = hud.get_node("HUDRoot/" + plate_name)
		_check(is_equal_approx(plate.offset_left,
				match_panel.offset_left)
				and is_equal_approx(plate.offset_right,
						match_panel.offset_right),
				"tips: %s edges %s..%s, match plate %s..%s" % [
						plate_name, plate.offset_left,
						plate.offset_right, match_panel.offset_left,
						match_panel.offset_right])
	var health: Control = hud.get_node("HUDRoot/HealthBackground")
	for plate_name: String in ["CoinsPanel", "ShopButton", "ArmorPanel"]:
		var plate: Control = hud.get_node("HUDRoot/" + plate_name)
		_check(is_equal_approx(plate.position.x, health.position.x)
				and is_equal_approx(plate.size.x, health.size.x),
				"tips: left column %s x=%s w=%s, health x=%s w=%s" % [
						plate_name, plate.position.x, plate.size.x,
						health.position.x, health.size.x])

	# Movement lesson (owner spec): lit joystick guide pointing the
	# real way to the chest, guide off once moving, marker stays,
	# lesson ends only on arrival.
	var player: Node2D = load("res://scenes/objects/Player.tscn") \
			.instantiate()
	get_root().add_child(player)
	player.global_position = Vector2.ZERO
	hud.set("player", player)
	var chest := Node2D.new()
	get_root().add_child(chest)
	chest.global_position = Vector2(300, 0)
	hud.set("_tip_cooldown_until_msec", 0)
	_check(bool(hud.call("show_move_tip", "chest_move", "Push it!",
			"Walk!", chest, chest.global_position, 48.0)),
			"tips: chest movement lesson must show")
	var overlay: Control = hud.get_node("HUDRoot/TutorialOverlay")
	_check(bool(overlay.get("move_guide_active")),
			"tips: joystick guide must be lit before moving")
	_check((overlay.get("guide_direction") as Vector2).x > 0.9,
			"tips: guide must point at the chest, got %s"
			% str(overlay.get("guide_direction")))
	joystick.set("value", Vector2.RIGHT)
	hud.call("_update_tutorial")
	_check(not bool(overlay.get("move_guide_active"))
			and bool(overlay.get("target_marker_active")),
			"tips: after moving, guide off but chest marker stays")
	_check(bool(hud.call("context_tip_active")),
			"tips: lesson must not end before arrival")
	player.global_position = chest.global_position
	hud.call("_update_tutorial")
	_check(not bool(hud.call("context_tip_active"))
			and GameState.context_tip_done("chest_move"),
			"tips: arrival at the chest must complete the lesson")
	joystick.set("value", Vector2.ZERO)
	player.queue_free()
	chest.queue_free()

	hud.queue_free()
	SettingsManager.set_control_mode(previous_mode)
	GameState.context_tips_done = previous_tips
	GameState._save_progress()
	if failures == 0:
		print("context_tips_test: PASS")
	quit(1 if failures > 0 else 0)
