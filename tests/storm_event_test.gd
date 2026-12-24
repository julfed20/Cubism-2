extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: storm event (roadmap layer 2, fourth random match
# event). Waves 14/23/32... lightning telegraphs a ring then
# strikes: zombies inside die, heroes inside take damage, the
# caravan is exempt; 10 lightning kills in one storm = the
# Thunder Lord secret.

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

	# Cadence: classic 14/23/32/41, never boss 50, never BR, and
	# never sharing a wave with caravan/eclipse/portals.
	_check(not game_script.wave_has_storm(5, false),
			"storm must not share boss wave 5")
	_check(not game_script.wave_has_storm(6, false),
			"storm must not share eclipse wave 6")
	_check(game_script.wave_has_storm(14, false),
			"wave 14 should storm")
	_check(game_script.wave_has_storm(23, false),
			"wave 23 should storm")
	_check(game_script.wave_has_storm(32, false),
			"wave 32 should storm")
	_check(game_script.wave_has_storm(41, false),
			"wave 41 should storm")
	_check(not game_script.wave_has_storm(50, false),
			"storm must not share boss wave 50")
	_check(not game_script.wave_has_storm(14, true),
			"BR waves must not storm (zone already squeezes)")
	for wave: int in range(1, 91):
		_check(not (game_script.wave_has_storm(wave, false)
				and game_script.wave_has_caravan(wave, false)),
				"storm and caravan share wave %d" % wave)
		_check(not (game_script.wave_has_storm(wave, false)
				and game_script.wave_has_eclipse(wave, false)),
				"storm and eclipse share wave %d" % wave)
		_check(not (game_script.wave_has_storm(wave, false)
				and game_script.wave_has_unstable_portals(wave, false)),
				"storm and unstable portals share wave %d" % wave)

	# Lightning fells a normal zombie of its wave, at every wave.
	for wave: int in [14, 23, 41, 59]:
		_check(game_script.storm_zombie_damage(wave)
				>= game_script.wave_zombie_hp(wave),
				"lightning must fell a wave %d zombie" % wave)

	# Secret threshold: 9 lightning kills is not it, 10 is.
	_check(not game_script.storm_secret_reached(9),
			"9 lightning kills must not reach the secret")
	_check(game_script.storm_secret_reached(10),
			"10 lightning kills must reach the Thunder Lord secret")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Гроза!"),
			"Russian storm text missing")
	_check(language_source.contains("Этиҥ!"),
			"SAH storm text missing")
	_check(language_source.contains("ВЛАДЫКА ГРОМА"),
			"Russian Thunder Lord name missing")
	_check(ResourceLoader.exists("res://sounds/thunder_strike.wav"),
			"thunder strike sound missing")
	_check(ResourceLoader.exists("res://sounds/storm_start.wav"),
			"storm start sound missing")

	# Whole event on the real game scene.
	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 14)
	game.call("_start_storm")
	_check(float(game.get("storm_time_left")) > 39.0,
			"storm timer did not start")
	_check(str(game.get("match_status")).begins_with("Storm!"),
			"storm status not announced")
	var modulate: CanvasModulate = game.get_node_or_null(
			"StormModulate") as CanvasModulate
	_check(modulate != null and modulate.color != Color.WHITE,
			"storm light did not roll in")
	_check(game.get_node_or_null("StormRain") != null,
			"storm rain missing")
	# Double start is a no-op (timer not re-armed).
	game.set("storm_time_left", 30.0)
	game.call("_start_storm")
	_check(is_equal_approx(float(game.get("storm_time_left")), 30.0),
			"storm restarted while already raging")
	game.set("storm_time_left", 40.0)

	# A strike on a zombie kills it and feeds the secret counter;
	# the hero standing in the ring takes damage, outside is safe.
	# Scope to this game's entities: the global groups can hold
	# leaked heroes/zombies from earlier tests in the same run.
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the storm scene")
	# Stage our own wave-14 zombies: the launch stage (ring /
	# tutorial / classic) decides what the scene spawned by now.
	var zombie: GameZombie = null
	if player != null:
		zombie = game.call("_make_wave_zombie", "storm_test_1",
				player.global_position + Vector2(500.0, 0.0),
				game_script.wave_zombie_hp(14), 90.0) as GameZombie
		entities.add_child(zombie)
	_check(zombie != null, "no zombie to strike")
	if zombie != null and player != null:
		player.replace_shield(0.0)
		player.global_position = zombie.global_position \
				+ Vector2(600.0, 0.0)
		var hp_before: float = player.hp
		game.call("_apply_lightning_strike", zombie.global_position)
		_check(zombie.dead, "lightning did not kill the zombie")
		_check(int(game.get("_storm_kills")) == 1,
				"lightning kill must feed the secret counter")
		_check(is_equal_approx(player.hp, hp_before),
				"hero outside the ring took lightning damage")
		# Hero inside the ring: flat damage through the normal path.
		player.global_position = zombie.global_position
		game.call("_apply_lightning_strike", zombie.global_position)
		_check(player.hp < hp_before,
				"hero inside the ring took no lightning damage")
		# Ninth kill banked, one more strike finds the secret.
		game.set("_storm_kills", 9)
		var zombie2: GameZombie = game.call("_make_wave_zombie",
				"storm_test_2",
				player.global_position + Vector2(1500.0, 0.0),
				game_script.wave_zombie_hp(14), 90.0) as GameZombie
		entities.add_child(zombie2)
		_check(zombie2 != null, "no second zombie to strike")
		if zombie2 != null:
			player.global_position = zombie2.global_position \
					+ Vector2(900.0, 0.0)
			game.call("_apply_lightning_strike",
					zombie2.global_position)
			_check(GameState.secret_found("thunder_lord"),
					"10th lightning kill must find the Thunder Lord")
			_check(str(game.get("match_status"))
					== "NEW SECRET FOUND!",
					"secret discovery must be celebrated")

	# Timer expiry ends it: light back, rain gone, status told.
	game.call("_tick_storm", 100.0)
	_check(is_equal_approx(float(game.get("storm_time_left")), 0.0),
			"storm did not end on timer")
	_check(modulate.color == Color.WHITE,
			"daylight not restored after the storm")
	_check(str(game.get("match_status")) == "The storm passed!",
			"storm-end status missing")
	await process_frame
	_check(game.get_node_or_null("StormRain") == null,
			"rain kept falling after the storm")
	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	await process_frame

	print("storm_event_test failures: ", failures)
	quit(0 if failures == 0 else 1)
