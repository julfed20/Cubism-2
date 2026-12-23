extends SceneTree
# godot --headless --path . --script res://tests/wave_system_test.gd
# Regression: zombie waves must grow, scale and stay capped, and the wave
# spawner must be wired into the match tick + client sync.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(game_script != null, "game.gd failed to load")
	if game_script != null:
		_check(game_script.wave_size(1) == 6, "wave 1 size changed")
		_check(game_script.wave_size(2) > game_script.wave_size(1), "waves do not grow")
		_check(game_script.wave_size(50) == 24, "wave size is not capped")
		_check(game_script.wave_zombie_hp(1) == 30.0, "wave 1 hp changed")
		_check(game_script.wave_zombie_hp(3) > game_script.wave_zombie_hp(1), "zombie hp does not scale")
		_check(game_script.wave_zombie_speed(3) > game_script.wave_zombie_speed(1), "zombie speed does not scale")
		_check(game_script.wave_zombie_speed(50) <= 120.0, "zombie speed is not capped")
	var source: String = FileAccess.get_file_as_string("res://scripts/game.gd")
	_check(source.contains("_tick_waves(delta)"), "waves not ticked from match rules")
	_check(source.contains("sync_wave_zombie.rpc("), "wave zombies not synced to clients")
	_check(source.contains("_capture_wave_anchors()"), "wave anchors not captured")
	print("Wave system regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
