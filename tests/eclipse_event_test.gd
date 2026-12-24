extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: eclipse event (roadmap layer 2, second random match
# event). Every sixth classic wave goes dark: zombies faster (capped),
# coin drops double, HUD stays readable, sun returns on timer/wave end.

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

	# Cadence: classic 6/12/18/24/36, never boss wave 30, never BR.
	_check(not game_script.wave_has_eclipse(1, false),
			"eclipse must not darken wave 1")
	_check(not game_script.wave_has_eclipse(5, false),
			"eclipse must not share boss wave 5")
	_check(game_script.wave_has_eclipse(6, false),
			"wave 6 should go dark")
	_check(game_script.wave_has_eclipse(12, false),
			"wave 12 should go dark")
	_check(game_script.wave_has_eclipse(18, false),
			"wave 18 should go dark")
	_check(not game_script.wave_has_eclipse(30, false),
			"eclipse must not share boss wave 30")
	_check(game_script.wave_has_eclipse(36, false),
			"wave 36 should go dark again")
	_check(not game_script.wave_has_eclipse(6, true),
			"BR waves must not eclipse (zone already squeezes)")
	# No overlap with the caravan chase waves.
	for wave: int in range(1, 61):
		_check(not (game_script.wave_has_eclipse(wave, false)
				and game_script.wave_has_caravan(wave, false)),
				"eclipse and caravan share wave %d" % wave)

	# Coins pay double only in the dark.
	_check(game_script.eclipse_coin_total(11, true) == 22,
			"eclipse coins must double")
	_check(game_script.eclipse_coin_total(11, false) == 11,
			"daylight coins must not double")
	_check(game_script.eclipse_coin_total(0, true) == 0,
			"eclipse must not invent coins")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Затмение!"),
			"Russian eclipse text missing")
	_check(language_source.contains("Күн хараарыыта"),
			"SAH eclipse text missing")
	_check(ResourceLoader.exists("res://sounds/eclipse_bell.wav"),
			"eclipse bell sound missing")

	# Zombie feet: +18% in the dark, hard cap, boss/caravan exempt.
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.speed = 100.0
	arena.add_child(zombie)
	await process_frame
	_check(is_equal_approx(zombie._move_speed(), 100.0),
			"daylight zombie speed changed")
	zombie.eclipse_active = true
	_check(is_equal_approx(zombie._move_speed(), 118.0),
			"eclipse zombie must run +18%")
	zombie.speed = 165.0
	_check(zombie._move_speed() <= GameZombie.ECLIPSE_SPEED_CAP
			and zombie._move_speed() < 200.0,
			"capped runner must stay escapable in the dark")
	zombie.is_boss = true
	_check(is_equal_approx(zombie._move_speed(), 165.0),
			"boss must not gain eclipse speed")
	zombie.is_boss = false
	zombie.is_caravan = true
	_check(is_equal_approx(zombie._move_speed(), 165.0),
			"caravan chase must stay fair in the dark")
	zombie.queue_free()
	await process_frame

	# Whole event on the real game scene: start darkens the world and
	# flags zombies, timer end brings the sun back exactly once.
	GameState.current_mode = "classic"
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 6)
	game.call("_start_eclipse")
	_check(float(game.get("eclipse_time_left")) > 39.0,
			"eclipse timer did not start")
	_check(str(game.get("match_status")).begins_with("Eclipse!"),
			"eclipse status not announced")
	var modulate: CanvasModulate = game.get_node_or_null(
			"EclipseModulate") as CanvasModulate
	_check(modulate != null and modulate.color != Color.WHITE,
			"world did not darken")
	var flagged: int = 0
	for node: Node in get_nodes_in_group("enemy"):
		if node is GameZombie and (node as GameZombie).eclipse_active:
			flagged += 1
	_check(flagged > 0, "no zombie flagged for the eclipse")
	# Double start is a no-op (timer not re-armed).
	game.set("eclipse_time_left", 5.0)
	game.call("_start_eclipse")
	_check(is_equal_approx(float(game.get("eclipse_time_left")), 5.0),
			"eclipse restarted while already dark")
	# Timer expiry ends it and restores daylight.
	game.call("_tick_eclipse", 10.0)
	_check(is_equal_approx(float(game.get("eclipse_time_left")), 0.0),
			"eclipse did not end on timer")
	_check(modulate.color == Color.WHITE,
			"daylight not restored after eclipse")
	_check(str(game.get("match_status")) == "The sun is back!",
			"sun-return status missing")
	for node: Node in get_nodes_in_group("enemy"):
		if node is GameZombie:
			_check(not (node as GameZombie).eclipse_active,
					"zombie still eclipse-flagged after sunrise")
			break

	print("eclipse_event_test failures: ", failures)
	quit(0 if failures == 0 else 1)
