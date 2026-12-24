extends SceneTree
# Owner reversal 2026-12-24: zombie calls/screams and radio
# operators broke the core gameplay and are removed completely --
# no elite screamer, no scream chain, no spy/radio relay, in any
# wave or Battle Royale. Wave zombies hunt the nearest living
# hero directly instead. This test guards both halves: the
# systems stay gone, and a plain wave zombie far beyond sight
# still walks to the hero and bites him.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# The removed systems leave no trace in code, replication,
	# translations or assets.
	var forbidden: Array[String] = [
		"is_screamer", "is_spy", "SPECIAL_SCREAM", "ScreamWave",
		"ScreamerMark", "hear_scream", "_scream_hero_spotted",
		"relay_radio_report", "receive_radio_report",
		"wave_zombie_is_screamer", "wave_zombie_is_spy",
		"apply_frenzy", "is_frenzied", "screamer_scream",
		"Screamer zombie", "Radio zombie",
	]
	for path: String in ["res://scripts/game.gd", "res://scripts/zombie.gd",
			"res://scenes/objects/Zombie.tscn",
			"res://autoloads/LanguageManager.gd", "res://ANALYTICS.md"]:
		var source: String = FileAccess.get_file_as_string(path)
		for token: String in forbidden:
			_check(not source.contains(token),
					"removed system token %s still in %s" % [token, path])
	_check(not ResourceLoader.exists("res://sounds/screamer_scream.wav"),
			"screamer sound asset still shipped")

	# No spawn cadence can field them: the cadence functions and
	# the zombie type flags themselves are gone.
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	var method_names: Array[String] = []
	for method: Dictionary in game_script.get_script_method_list():
		method_names.append(str(method.get("name", "")))
	_check(not method_names.has("wave_zombie_is_screamer"),
			"screamer spawn cadence still exists")
	_check(not method_names.has("wave_zombie_is_spy"),
			"radio operator spawn cadence still exists")
	_check(not method_names.has("relay_radio_report"),
			"radio relay still exists")

	# Core pressure: a plain wave zombie spawned far beyond sight
	# radius walks straight at the hero with nobody calling it,
	# then bites him.
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame
	player.global_position = Vector2(20000, 20000)
	player.velocity = Vector2.ZERO
	player.hp = 100.0
	player.get_node("Health").set("current_health", 100.0)
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)

	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.hunts_always = true
	zombie.attack_damage = 10.0
	zombie.speed = 160.0
	zombie.global_position = player.global_position + Vector2(2500, 0)
	arena.add_child(zombie)
	await physics_frame
	_check(not ("is_screamer" in zombie), "zombie still has screamer flag")
	_check(not ("is_spy" in zombie), "zombie still has spy flag")
	var start_distance: float = zombie.global_position.distance_to(
			player.global_position)
	await create_timer(1.0).timeout
	var later_distance: float = zombie.global_position.distance_to(
			player.global_position)
	_check(later_distance < start_distance - 80.0,
			"wave zombie far beyond sight does not hunt the hero " \
			+ "(%.0f -> %.0f)" % [start_distance, later_distance])
	_check(zombie.get_node_or_null("ScreamerMark") == null,
			"screamer mark on a plain zombie")
	_check(zombie.get_node_or_null("SpyMark") == null,
			"radio mark on a plain zombie")

	# Adjacent: the bite lands with no call/scream/radio involved.
	zombie.global_position = player.global_position + Vector2(50, 0)
	zombie.velocity = Vector2.ZERO
	var guard: int = 0
	while player.hp >= 100.0 and guard < 180:
		await physics_frame
		guard += 1
	_check(player.hp < 100.0,
			"wave zombie next to the hero never dealt damage")

	arena.queue_free()
	await process_frame
	print("no_zombie_calls_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
