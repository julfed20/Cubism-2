extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: dash bursts in the chosen direction, grants i-frames, goes on
# cooldown, and is wired to Shift/Space + the mobile HUD button.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(500, 500)
	await physics_frame

	_check(player.dash_ready(), "dash should start ready")
	_check(player.dash_cooldown_ratio() == 1.0, "dash ratio should start at 1")
	_check(player.try_dash(Vector2.RIGHT), "dash did not start")
	_check(player.is_dashing(), "player is not dashing after try_dash")
	_check(not player.dash_ready(), "dash should be on cooldown right after use")
	_check(not player.try_dash(Vector2.RIGHT), "dash restarted during cooldown")
	_check(player.dash_cooldown_ratio() < 0.2, "dash ratio should be near 0 after use")

	# I-frames: a zombie hit during the burst must not reduce HP.
	var hp_before: float = player.hp
	_check(not player.take_damage(10.0, player.global_position + Vector2.LEFT, 300.0), "dash i-frames did not block damage")
	_check(player.hp == hp_before, "HP changed during dash i-frames")

	# The burst actually moves the player much faster than walking.
	var start_x: float = player.global_position.x
	await create_timer(0.15).timeout
	var dashed: float = player.global_position.x - start_x
	_check(dashed > player.speed * 0.15 * 1.8, "dash burst too short: %.1f px" % dashed)

	# Ghost trail sprites were spawned into the arena.
	var ghosts: int = 0
	for child: Node in arena.get_children():
		if child is Sprite2D and child != player:
			ghosts += 1
	_check(ghosts > 0, "dash left no ghost trail")

	# After the cooldown the dash is ready again.
	await create_timer(GamePlayer.DASH_COOLDOWN).timeout
	_check(player.dash_ready(), "dash never came off cooldown")
	_check(player.dash_cooldown_ratio() == 1.0, "dash ratio should return to 1")

	# Wiring: keyboard, HUD button + indicator, sound asset, translations.
	var player_source: String = FileAccess.get_file_as_string("res://scripts/player.gd")
	_check(player_source.contains("KEY_SHIFT") and player_source.contains("KEY_SPACE"), "Shift/Space dash input missing")
	var hud_source: String = FileAccess.get_file_as_string("res://scripts/hud.gd")
	_check(hud_source.contains("_on_dash_pressed") and hud_source.contains("_update_dash_indicator"), "HUD dash wiring missing")
	_check(ResourceLoader.exists("res://sounds/ui/dash.wav"), "dash sound missing")
	var language_source: String = FileAccess.get_file_as_string("res://autoloads/LanguageManager.gd")
	_check(language_source.contains("\"DASH\": \"РЫВОК\""), "Russian dash translation missing")

	print("Dash regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
