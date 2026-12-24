extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: windstorm event (roadmap layer 2, seventh random
# match event). Waves 27/33/51... telegraphed gusts shove hero
# and horde the same way (elites less, boss least, caravan
# exempt); 8 hero kills while a gust blows = Wind Rider secret.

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

	# Cadence: classic 27/33/51, never boss, never BR, and never
	# sharing a wave with any other random event.
	_check(game_script.wave_has_wind(27, false),
			"wave 27 should windstorm")
	_check(game_script.wave_has_wind(33, false),
			"wave 33 should windstorm")
	_check(game_script.wave_has_wind(51, false),
			"wave 51 should windstorm")
	_check(not game_script.wave_has_wind(21, false),
			"wind must not start before wave 27")
	_check(not game_script.wave_has_wind(45, false),
			"wind must not share boss wave 45")
	_check(not game_script.wave_has_wind(27, true),
			"BR waves must not windstorm (zone already squeezes)")
	for wave: int in range(1, 121):
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_caravan(wave, false)),
				"wind and caravan share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_eclipse(wave, false)),
				"wind and eclipse share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_unstable_portals(wave, false)),
				"wind and unstable portals share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_storm(wave, false)),
				"wind and storm share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_supply_drop(wave, false)),
				"wind and supply drop share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_quake(wave, false)),
				"wind and quake share wave %d" % wave)
		_check(not (game_script.wave_has_wind(wave, false)
				and game_script.wave_has_boss(wave, false)),
				"wind and boss share wave %d" % wave)

	# Push ladder: pack hardest, hero rides, elite less, boss least.
	_check(game_script.wind_push_speed(false, false, false)
			> game_script.wind_push_speed(true, false, false),
			"pack must slide harder than the hero")
	_check(game_script.wind_push_speed(true, false, false)
			> game_script.wind_push_speed(false, false, true),
			"hero must ride harder than an elite")
	_check(game_script.wind_push_speed(false, false, true)
			> game_script.wind_push_speed(false, true, false),
			"elite must slide more than the boss")

	# Secret threshold: 7 gust kills is not it, 8 is.
	_check(not game_script.wind_secret_reached(7),
			"7 gust kills must not reach the secret")
	_check(game_script.wind_secret_reached(8),
			"8 gust kills must reach the Wind Rider secret")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Шквал!"),
			"Russian wind text missing")
	_check(language_source.contains("Тыал буурҕата!"),
			"SAH wind text missing")
	_check(language_source.contains("ПОВЕЛИТЕЛЬ ВЕТРА"),
			"Russian Wind Rider name missing")
	_check(ResourceLoader.exists("res://sounds/wind_start.wav"),
			"wind start sound missing")
	_check(ResourceLoader.exists("res://sounds/wind_gust.wav"),
			"wind gust sound missing")

	# Whole event on the real game scene.
	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 27)
	game.call("_start_wind")
	_check(float(game.get("wind_time_left")) > 35.0,
			"wind timer did not start")
	_check(str(game.get("match_status")).begins_with("Windstorm!"),
			"wind status not announced")
	game.set("wind_time_left", 30.0)
	game.call("_start_wind")
	_check(is_equal_approx(float(game.get("wind_time_left")), 30.0),
			"wind restarted while already blowing")
	game.set("wind_time_left", 36.0)

	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the wind scene")
	var zombie: GameZombie = null
	if player != null:
		zombie = game.call("_make_wave_zombie", "wind_test_1",
				player.global_position + Vector2(500.0, 0.0),
				game_script.wave_zombie_hp(27), 90.0) as GameZombie
		entities.add_child(zombie)
	_check(zombie != null, "no zombie to shove")
	if zombie != null and player != null:
		# Gust blowing east: zombie slides east at pack speed,
		# hero gets the ride shove, caravan holds course.
		game.set("_wind_phase", 2)
		game.set("_wind_dir", Vector2.RIGHT)
		game.set("_wind_hero_push_timer", 0.0)
		zombie.knockback_velocity = Vector2.ZERO
		player.knockback_velocity = Vector2.ZERO
		game.call("_apply_wind_push", 0.016)
		_check(zombie.knockback_velocity.x > 250.0,
				"gust did not shove the zombie east")
		_check(player.knockback_velocity.x > 200.0,
				"gust did not shove the hero east")
		zombie.is_caravan = true
		zombie.knockback_velocity = Vector2.ZERO
		game.call("_apply_wind_push", 0.016)
		_check(zombie.knockback_velocity == Vector2.ZERO,
				"caravan must hold course in the gust")
		zombie.is_caravan = false
		# Kills only count while the gust blows.
		game.set("_wind_phase", 0)
		game.call("_note_wind_kill")
		_check(int(game.get("_wind_kills")) == 0,
				"calm kill must not feed the secret")
		game.set("_wind_phase", 2)
		game.set("_wind_kills", 7)
		game.call("_note_wind_kill")
		_check(GameState.secret_found("wind_rider"),
				"8th gust kill must find the Wind Rider")
		_check(str(game.get("match_status"))
				== "NEW SECRET FOUND!",
				"secret discovery must be celebrated")

	# Timer expiry ends it and says so.
	game.call("_tick_wind", 100.0)
	_check(is_equal_approx(float(game.get("wind_time_left")), 0.0),
			"wind did not end on timer")
	_check(str(game.get("match_status")) == "The wind died down!",
			"wind-end status missing")
	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	await process_frame

	print("wind_event_test failures: ", failures)
	quit(0 if failures == 0 else 1)
