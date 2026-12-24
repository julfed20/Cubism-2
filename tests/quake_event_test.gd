extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: earthquake event (roadmap layer 2, sixth random
# match event). Waves 21/39/57... the ground splits along a
# telegraphed band: zombies on the line die, heroes on the line
# take damage, the caravan is exempt; 12 crack kills in one
# earthquake = the Rift Child secret.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Cadence: classic 21/39/57, never boss, never BR, and never
	# sharing a wave with any other random event.
	_check(game_script.wave_has_quake(21, false),
			"wave 21 should quake")
	_check(game_script.wave_has_quake(39, false),
			"wave 39 should quake")
	_check(game_script.wave_has_quake(57, false),
			"wave 57 should quake")
	_check(not game_script.wave_has_quake(12, false),
			"quake must not start before wave 21")
	_check(not game_script.wave_has_quake(30, false),
			"quake must not share boss wave 30")
	_check(not game_script.wave_has_quake(21, true),
			"BR waves must not quake (zone already squeezes)")
	for wave: int in range(1, 121):
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_caravan(wave, false)),
				"quake and caravan share wave %d" % wave)
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_eclipse(wave, false)),
				"quake and eclipse share wave %d" % wave)
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_unstable_portals(wave, false)),
				"quake and unstable portals share wave %d" % wave)
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_storm(wave, false)),
				"quake and storm share wave %d" % wave)
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_supply_drop(wave, false)),
				"quake and supply drop share wave %d" % wave)
		_check(not (game_script.wave_has_quake(wave, false)
				and game_script.wave_has_boss(wave, false)),
				"quake and boss share wave %d" % wave)

	# A rupture fells a normal zombie of its wave, at every wave.
	for wave: int in [21, 39, 57, 75]:
		_check(game_script.quake_zombie_damage(wave)
				>= game_script.wave_zombie_hp(wave),
				"crack must fell a wave %d zombie" % wave)

	# Band geometry: on the line, beside it, past its end.
	_check(is_equal_approx(game_script.quake_band_distance(
			Vector2(200.0, 0.0), Vector2.ZERO, 0.0, 820.0), 0.0),
			"point on the crack line must measure 0")
	_check(is_equal_approx(game_script.quake_band_distance(
			Vector2(200.0, 80.0), Vector2.ZERO, 0.0, 820.0), 80.0),
			"point beside the band must measure its offset")
	_check(game_script.quake_band_distance(
			Vector2(900.0, 0.0), Vector2.ZERO, 0.0, 820.0) > 56.0,
			"point past the crack end must be outside the band")

	# Secret threshold: 11 crack kills is not it, 12 is.
	_check(not game_script.quake_secret_reached(11),
			"11 crack kills must not reach the secret")
	_check(game_script.quake_secret_reached(12),
			"12 crack kills must reach the Rift Child secret")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Землетрясение!"),
			"Russian quake text missing")
	_check(language_source.contains("Сир хамсааһына!"),
			"SAH quake text missing")
	_check(language_source.contains("ДИТЯ РАЗЛОМА"),
			"Russian Rift Child name missing")
	_check(ResourceLoader.exists("res://sounds/quake_rumble.wav"),
			"quake rumble sound missing")
	_check(ResourceLoader.exists("res://sounds/quake_start.wav"),
			"quake start sound missing")

	# Whole event on the real game scene.
	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 21)
	game.call("_start_quake")
	_check(float(game.get("quake_time_left")) > 35.0,
			"quake timer did not start")
	_check(str(game.get("match_status")).begins_with("Earthquake!"),
			"quake status not announced")
	# Double start is a no-op (timer not re-armed).
	game.set("quake_time_left", 30.0)
	game.call("_start_quake")
	_check(is_equal_approx(float(game.get("quake_time_left")), 30.0),
			"quake restarted while already shaking")
	game.set("quake_time_left", 36.0)

	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the quake scene")
	var zombie: GameZombie = null
	if player != null:
		zombie = game.call("_make_wave_zombie", "quake_test_1",
				player.global_position + Vector2(500.0, 0.0),
				game_script.wave_zombie_hp(21), 90.0) as GameZombie
		entities.add_child(zombie)
	_check(zombie != null, "no zombie to swallow")
	if zombie != null and player != null:
		player.replace_shield(0.0)
		# Hero beside the band is safe; zombie on it dies and
		# feeds the secret counter.
		player.global_position = zombie.global_position \
				+ Vector2(0.0, 300.0)
		var hp_before: float = player.hp
		game.call("_apply_quake_rupture",
				zombie.global_position, 0.0)
		_check(zombie.dead, "crack did not kill the zombie on it")
		_check(int(game.get("_quake_kills")) == 1,
				"crack kill must feed the secret counter")
		_check(is_equal_approx(player.hp, hp_before),
				"hero beside the band took crack damage")
		# Hero on the band: flat damage through the normal path.
		player.global_position = zombie.global_position
		game.call("_apply_quake_rupture",
				zombie.global_position, 0.0)
		_check(player.hp < hp_before,
				"hero on the band took no crack damage")
		# Eleventh kill banked, one more rupture finds the secret.
		game.set("_quake_kills", 11)
		var zombie2: GameZombie = game.call("_make_wave_zombie",
				"quake_test_2",
				player.global_position + Vector2(1500.0, 0.0),
				game_script.wave_zombie_hp(21), 90.0) as GameZombie
		entities.add_child(zombie2)
		_check(zombie2 != null, "no second zombie to swallow")
		if zombie2 != null:
			player.global_position = zombie2.global_position \
					+ Vector2(0.0, 400.0)
			game.call("_apply_quake_rupture",
					zombie2.global_position, 0.0)
			_check(GameState.secret_found("rift_child"),
					"12th crack kill must find the Rift Child")
			_check(str(game.get("match_status"))
					== "NEW SECRET FOUND!",
					"secret discovery must be celebrated")

	# Timer expiry ends it and says so.
	game.call("_tick_quake", 100.0)
	_check(is_equal_approx(float(game.get("quake_time_left")), 0.0),
			"quake did not end on timer")
	_check(str(game.get("match_status"))
			== "The ground is still again!",
			"quake-end status missing")
	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	await process_frame

	print("quake_event_test failures: ", failures)
	quit(0 if failures == 0 else 1)
