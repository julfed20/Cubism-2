extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: elite splitter (roadmap layer 2). Bursts into three
# fast minis on death, wave quota grows so the wave cannot clear
# over live minis, zone death dissolves it whole, and clearing the
# whole family inside 6 s earns the Family Reunion secret.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _minis(entities: Node, family_id: String) -> Array:
	var found: Array = []
	for node: Node in entities.get_children():
		if node is GameZombie and (node as GameZombie).is_split_mini \
				and (node as GameZombie).split_family_id == family_id:
			found.append(node)
	return found


func _stage_splitter(game: Node, entities: Node, zombie_id: String,
		at: Vector2) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, 200.0, 80.0, false, 10.0, false, false, false,
			false, false, false, true) as GameZombie
	entities.add_child(zombie)
	return zombie


func _kill(zombie: GameZombie) -> void:
	zombie.last_attacker_id = 1
	zombie.set("_invuln_timer", 0.0)
	zombie.take_damage(9999.0, zombie.global_position + Vector2(200, 0),
			100.0)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence: classic wave 8+, slot %9==7, capped; BR wave 2.
	_check(not game_script.wave_zombie_is_splitter(7, 7, 0, false),
			"splitter must not appear before wave 8")
	_check(game_script.wave_zombie_is_splitter(8, 7, 0, false),
			"wave 8 slot 7 should be a splitter")
	_check(not game_script.wave_zombie_is_splitter(8, 8, 0, false),
			"non-slot spawn became a splitter")
	_check(not game_script.wave_zombie_is_splitter(8, 16, 1, false),
			"wave 8 must cap splitters at one")
	_check(game_script.wave_zombie_is_splitter(14, 7, 1, false),
			"wave 14 should allow a second splitter")
	_check(not game_script.wave_zombie_is_splitter(14, 16, 2, false),
			"splitters must cap at two")
	_check(game_script.wave_zombie_is_splitter(2, 7, 0, true),
			"BR wave 2 should field one splitter")
	_check(not game_script.wave_zombie_is_splitter(3, 7, 0, true),
			"BR splitter only in wave 2")
	_check(not game_script.wave_zombie_is_splitter(2, 16, 1, true),
			"BR must cap splitters at one")
	_check(is_equal_approx(game_script.splitter_hp(100.0), 135.0),
			"splitter hp must be x1.35")
	_check(is_equal_approx(game_script.split_mini_hp(100.0), 35.0),
			"mini hp must be x0.35 of wave base")
	_check(game_script.split_mini_speed(200.0) <= 175.0,
			"mini speed must stay escapable")
	_check(game_script.split_secret_reached(0),
			"instant family clear must reach the secret")
	_check(game_script.split_secret_reached(6000),
			"6 s family clear must reach the secret")
	_check(not game_script.split_secret_reached(6001),
			"late family clear must not reach the secret")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-сплиттер"),
			"Russian splitter text missing")
	_check(language_source.contains("СЕМЕЙНЫЙ СБОР"),
			"Russian Family Reunion name missing")
	_check(language_source.contains("ДЬИЭ КЭРГЭН МУСТУУТА"),
			"SAH Family Reunion name missing")
	_check(ResourceLoader.exists("res://sounds/splitter_pop.wav"),
			"splitter pop sound missing")
	_check("family_reunion" in GameState.SECRET_IDS,
			"family_reunion missing from the secrets shelf")

	# Whole burst on the real game scene.
	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 8)
	game.set("_wave_kill_quota", 10)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the splitter scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_splitter_test failures: ", failures)
		quit(1)
		return
	player.replace_shield(60.0)
	var base: Vector2 = player.global_position + Vector2(800.0, 0.0)

	# Family one: cleared too late (injected clock) -- no secret.
	var late: GameZombie = _stage_splitter(game, entities,
			"splitter_test_late", base)
	await process_frame
	_check(late.is_splitter, "staged zombie is not a splitter")
	_check(late.modulate.is_equal_approx(GameZombie.SPLITTER_TINT),
			"splitter is not tinted violet")
	_check(late.get_node_or_null("SplitterMark") != null,
			"splitter ground ring missing")
	_kill(late)
	_check(late.dead, "splitter did not die")
	var late_minis: Array = _minis(entities, "splitter_test_late")
	_check(late_minis.size() == GameZombie.SPLIT_MINI_COUNT,
			"splitter must burst into three minis")
	_check(int(game.get("_wave_kill_quota")) == 13,
			"wave quota must grow by the mini count")
	if late_minis.size() > 0:
		var mini: GameZombie = late_minis[0] as GameZombie
		_check(mini.get_node_or_null("SplitterMark") != null,
				"mini ground ring missing")
		_check(mini.max_hp < 60.0, "mini must be frail")
		_check(mini.speed > 80.0, "mini must be quick")
	var families: Dictionary = game.get("_split_families")
	_check(families.has("splitter_test_late"),
			"split family was not registered")
	var deadline: int = int(families.get("splitter_test_late", {})
			.get("deadline_msec", 0))
	for i: int in GameZombie.SPLIT_MINI_COUNT:
		game.call("note_split_mini_killed", "splitter_test_late", 1,
				deadline + 1000)
	_check(not GameState.secret_found("family_reunion"),
			"late family clear must not earn the secret")
	for node: Node in late_minis:
		_kill(node as GameZombie)

	# Family two: real kills inside the window -- secret + party.
	var fast: GameZombie = _stage_splitter(game, entities,
			"splitter_test_fast", base + Vector2(0.0, 500.0))
	await process_frame
	_kill(fast)
	var fast_minis: Array = _minis(entities, "splitter_test_fast")
	_check(fast_minis.size() == GameZombie.SPLIT_MINI_COUNT,
			"second splitter must burst into three minis")
	for node: Node in fast_minis:
		_kill(node as GameZombie)
	_check(GameState.secret_found("family_reunion"),
			"whole family in 6 s must earn Family Reunion")
	_check(str(game.get("match_status")) == "NEW SECRET FOUND!",
			"secret discovery must be celebrated")

	# Zone death dissolves the splitter whole: no minis.
	var zoned: GameZombie = _stage_splitter(game, entities,
			"splitter_test_zone", base + Vector2(0.0, 1000.0))
	await process_frame
	zoned.died_to_zone = true
	_kill(zoned)
	_check(zoned.dead, "zone splitter did not die")
	_check(_minis(entities, "splitter_test_zone").is_empty(),
			"zone death must not split")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	await process_frame
	print("elite_splitter_test failures: ", failures)
	quit(0 if failures == 0 else 1)
