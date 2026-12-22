extends SceneTree
# godot --headless --path . --script res://tests/tap_shoot_test.gd
# Regression: tapping/holding on the playfield (or on a zombie) in mobile
# mode must fire toward the tap point, not only aim. The distant FIRE
# button stays as an alternative, not the only way to shoot.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var joystick: String = FileAccess.get_file_as_string("res://scripts/virtual_joystick.gd")
	var player: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	_check(joystick.contains("signal aim_fire_changed"), "joystick has no aim_fire_changed signal")
	_check(joystick.contains("aim_fire_changed.emit(true"), "aim touch press does not start firing")
	_check(joystick.contains("aim_fire_changed.emit(false"), "aim touch release does not stop firing")
	_check(not joystick.contains("size.x * 0.42"), "tap-to-fire still restricted to the right side of the screen")
	_check(player.contains("aim_fire_changed.connect(_on_aim_fire_changed)"), "player not connected to aim_fire_changed")
	_check(player.contains("_tap_fire_held"), "player does not track tap-fire hold")
	_check(player.contains("_try_tap_attack()"), "tap attack not wired")
	_check(player.contains("_aim_assist_target"), "tap aim assist missing")
	print("Tap shoot regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
