extends SceneTree
# godot --headless --path . --script res://tests/mobile_layout_test.gd
# Regression (user feedback 2026-12-23: "mobile version is crooked"):
# touch targets must be thumb-sized, the action caption centred over
# its button, the slot bar must not slide under the dash button at
# the narrowest viewport, mode cards equal, lobby title full-width,
# and safe-area insets must move menu content out from under a notch.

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

	# Safe-area math: 110 px notch on a 2340x1080 phone, viewport
	# expanded to 1664x768 -> ~78 viewport units, capped at 25%.
	var insets: Vector4 = SafeArea.compute_insets(
		Rect2i(110, 0, 2230, 1080), Vector2i(2340, 1080), Vector2(1664, 768))
	_check(absf(insets.x - 78.2) < 1.0, "notch inset wrong: %s" % insets)
	_check(insets.y == 0.0 and insets.z == 0.0 and insets.w == 0.0,
		"phantom insets: %s" % insets)
	var full: Vector4 = SafeArea.compute_insets(
		Rect2i(0, 0, 2340, 1080), Vector2i(2340, 1080), Vector2(1664, 768))
	_check(full == Vector4.ZERO, "full safe area must give zero insets")
	var bogus: Vector4 = SafeArea.compute_insets(
		Rect2i(2000, 0, 340, 1080), Vector2i(2340, 1080), Vector2(1664, 768))
	_check(bogus.x <= 1664.0 * 0.25 + 0.01, "inset cap broken: %s" % bogus)

	# HUD touch geometry at the narrowest possible viewport (1366).
	var hud: Node = (load("res://scenes/ui/HUD.tscn") as PackedScene).instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame
	var action: Button = hud.get_node("HUDRoot/ActionButton") as Button
	var dash: Button = hud.get_node("HUDRoot/DashButton") as Button
	var reload_button: Button = hud.get_node("HUDRoot/ReloadButton") as Button
	var pause_button: Button = hud.get_node("HUDRoot/PauseButton") as Button
	var exit_button: Button = hud.get_node("HUDRoot/ExitButton") as Button
	var action_label: Label = hud.get_node("HUDRoot/ActionLabel") as Label
	var slots: HBoxContainer = hud.get_node("HUDRoot/SlotContainer") as HBoxContainer
	_check(action.size.x >= 120.0 and action.size.y >= 120.0,
		"action button too small: %s" % action.size)
	_check(dash.size.x >= 96.0 and reload_button.size.x >= 96.0,
		"dash/reload too small: %s / %s" % [dash.size, reload_button.size])
	_check(pause_button.size.x >= 88.0 and pause_button.size.y >= 80.0,
		"pause button too small: %s" % pause_button.size)
	_check(exit_button.size.y >= 64.0, "exit button too short: %s" % exit_button.size)
	var label_center: float = action_label.get_global_rect().get_center().x
	var action_center: float = action.get_global_rect().get_center().x
	_check(absf(label_center - action_center) < 2.0,
		"action caption not centred: %f vs %f" % [label_center, action_center])
	_check(slots.get_global_rect().end.x < dash.get_global_rect().position.x,
		"slot bar overlaps dash button: slots end %f, dash starts %f"
		% [slots.get_global_rect().end.x, dash.get_global_rect().position.x])
	for button: Button in [action, dash, reload_button, pause_button, exit_button]:
		var rect: Rect2 = button.get_global_rect()
		_check(rect.position.x >= 0.0 and rect.position.y >= 0.0
			and rect.end.x <= 1366.0 and rect.end.y <= 768.0,
			"%s outside viewport: %s" % [button.name, rect])
	hud.queue_free()
	await process_frame

	# Mode cards must be equal and big (they were 431 vs 239 wide).
	var level_select: Node = (load("res://scenes/LevelSelect.tscn") as PackedScene).instantiate()
	root.add_child(level_select)
	await process_frame
	await process_frame
	var card1: Button = level_select.get_node("Center/Levels/Level1") as Button
	var card2: Button = level_select.get_node("Center/Levels/Level2") as Button
	_check(card1.size == card2.size,
		"mode cards unequal: %s vs %s" % [card1.size, card2.size])
	_check(card1.size.x >= 400.0 and card1.size.y >= 200.0,
		"mode cards too small: %s" % card1.size)
	# Safe-area insets move the whole screen, background still bleeds.
	SafeArea.apply_insets(level_select as Control, Vector4(110, 0, 0, 0))
	await process_frame
	var back: Button = level_select.get_node("Back") as Button
	_check(back.get_global_rect().position.x >= 110.0,
		"back button under notch: x=%f" % back.get_global_rect().position.x)
	var background: Control = level_select.get_node("Background") as Control
	_check(background.get_global_rect().position.x <= 0.0,
		"background must bleed to the edge: x=%f" % background.get_global_rect().position.x)
	level_select.queue_free()
	await process_frame

	# Lobby title spans the full width (it was fixed at 1366 and sat
	# left of centre on wide phones).
	var lobby: Node = (load("res://scenes/Lobby.tscn") as PackedScene).instantiate()
	root.add_child(lobby)
	await process_frame
	var title: Label = lobby.get_node("Title") as Label
	_check(title.anchor_right == 1.0, "lobby title not full width")
	lobby.queue_free()
	await process_frame

	# Main menu column scales with viewport width instead of a fixed
	# narrow 440 column.
	var menu: Node = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var play: Button = menu.get_node("Center/Buttons/Compaign") as Button
	_check(play.custom_minimum_size.x >= 480.0,
		"menu buttons did not scale: %f" % play.custom_minimum_size.x)
	menu.queue_free()
	await process_frame

	# Settings sliders are grabbable with a thumb.
	var settings_scene: Node = (load("res://scenes/Settings.tscn") as PackedScene).instantiate()
	root.add_child(settings_scene)
	await process_frame
	var slider: HSlider = settings_scene.get_node("Center/Form/MusicVolume") as HSlider
	_check(slider.custom_minimum_size.y >= 44.0,
		"settings slider too thin: %f" % slider.custom_minimum_size.y)
	settings_scene.queue_free()
	await process_frame

	if settings:
		settings.call("set_control_mode", previous_mode)
	print("mobile_layout_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
