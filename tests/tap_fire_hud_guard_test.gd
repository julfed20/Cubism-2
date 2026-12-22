extends SceneTree
# godot --headless --path . --script res://tests/tap_fire_hud_guard_test.gd
# Regression: tap-to-fire must only start from the playfield. Touches on
# HUD buttons/panels/slots and inside the movement-joystick zone must
# never emit aim_fire_changed(true); a playfield tap must.

var failures: int = 0
var fire_events: Array = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	get_root().push_input(event)


func _tap(index: int, position: Vector2) -> void:
	_touch(index, position, true)
	await process_frame
	_touch(index, position, false)
	await process_frame


func _fired() -> bool:
	for held in fire_events:
		if held:
			return true
	return false


func _run() -> void:
	get_root().size = Vector2i(1366, 768)
	var settings: Node = get_root().get_node_or_null("SettingsManager")
	_check(settings != null, "SettingsManager autoload missing")
	var previous_mode: String = str(settings.get("control_mode")) if settings else "auto"
	if settings:
		settings.call("set_control_mode", "mobile")

	var hud_scene: PackedScene = load("res://scenes/ui/HUD.tscn") as PackedScene
	_check(hud_scene != null, "HUD scene failed to load")
	if hud_scene == null:
		_done(settings, previous_mode)
		return
	var hud: Node = hud_scene.instantiate()
	get_root().add_child(hud)
	await process_frame
	await process_frame

	var joystick: Control = hud.get_node_or_null("HUDRoot/VirtualJoystick") as Control
	_check(joystick != null, "VirtualJoystick missing from HUD")
	if joystick == null:
		_done(settings, previous_mode)
		return
	joystick.connect("aim_fire_changed", func(held: bool, _pos: Vector2) -> void:
		fire_events.append(held))

	# Playfield tap fires and release stops.
	fire_events.clear()
	await _tap(0, Vector2(683, 300))
	_check(_fired(), "playfield tap did not start tap-to-fire")
	_check(not fire_events.is_empty() and fire_events[-1] == false,
		"playfield release did not stop tap-to-fire")

	# Weapon/selected-item lines are hidden until relevant; show them so
	# the tap guard is checked in the state the player actually sees.
	(hud.get_node("HUDRoot/WeaponLabel") as Control).visible = true
	(hud.get_node("HUDRoot/SelectedItemLabel") as Control).visible = true

	# HUD controls never fire.
	for node_name in ["ActionButton", "ReloadButton", "DashButton", "PauseButton",
			"HealthBackground", "CoinsPanel", "SlotContainer", "MatchPanel",
			"WeaponLabel", "SelectedItemLabel"]:
		var control: Control = hud.get_node_or_null("HUDRoot/" + node_name) as Control
		_check(control != null, node_name + " missing from HUD")
		if control == null:
			continue
		fire_events.clear()
		await _tap(1, control.get_global_rect().get_center())
		_check(not _fired(), "tap on " + node_name + " triggered tap-to-fire")

	hud.call("resume_game")
	await process_frame

	# Joystick zone tap moves, never fires.
	fire_events.clear()
	await _tap(2, Vector2(120, 640))
	_check(not _fired(), "tap in joystick zone triggered tap-to-fire")

	# Movement finger held in the zone + second finger on a HUD button:
	# still no fire. Same second finger on the playfield: fires.
	fire_events.clear()
	_touch(3, Vector2(120, 640), true)
	await process_frame
	var action_button: Control = hud.get_node("HUDRoot/ActionButton") as Control
	await _tap(4, action_button.get_global_rect().get_center())
	_check(not _fired(), "second-finger tap on ActionButton fired while moving")
	await _tap(5, Vector2(683, 300))
	_check(_fired(), "second-finger playfield tap did not fire while moving")
	_touch(3, Vector2(120, 640), false)
	await process_frame

	# Pause overlay open: taps anywhere (incl. its buttons) never fire.
	hud.call("open_pause", false)
	await process_frame
	fire_events.clear()
	await _tap(6, Vector2(683, 300))
	await _tap(7, Vector2(683, 384))
	_check(not _fired(), "tap with pause overlay open triggered tap-to-fire")
	hud.call("resume_game")
	await process_frame

	hud.queue_free()
	await process_frame
	_done(settings, previous_mode)


func _done(settings: Node, previous_mode: String) -> void:
	if settings:
		settings.call("set_control_mode", previous_mode)
	print("Tap fire HUD guard failures: %d" % failures)
	quit(0 if failures == 0 else 1)
