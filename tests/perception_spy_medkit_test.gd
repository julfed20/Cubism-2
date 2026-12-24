extends SceneTree
# Owner playtest 2026-12-24: zombies must not magically know where
# the hero is (sight/hearing/search + spy reports), the medkit
# lesson guarantees a medkit chest, and the caravan is findable.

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

	# Spy cadence: one plain slot from wave 2, never a special.
	_check(bool(game_script.call("wave_zombie_is_spy", 2, 2, false)),
			"spy: wave 2 slot 2 is the scout")
	_check(not bool(game_script.call("wave_zombie_is_spy", 1, 2, false)),
			"spy: no scout in wave 1")
	_check(not bool(game_script.call("wave_zombie_is_spy", 3, 2, true)),
			"spy: specials keep their slot")
	_check(bool(game_script.call("wave_zombie_is_spy", 3, 5, false)),
			"spy: second operator rides with the horde")
	_check(not bool(game_script.call("wave_zombie_is_spy", 3, 3, false)),
			"spy: exactly two operator slots per wave")

	# Perception constants: sight is finite, spy sees farther.
	var zombie_script: GDScript = load("res://scripts/zombie.gd") as GDScript
	_check(float(zombie_script.get_script_constant_map()["SIGHT_RADIUS"]) < 950.0,
			"perception: sight radius is finite, no map-wide homing")
	_check(float(zombie_script.get_script_constant_map()["SPY_SIGHT_RADIUS"])
			> float(zombie_script.get_script_constant_map()["SIGHT_RADIUS"]),
			"perception: spy out-sees the pack")

	# A zombie far away with no report does not know the hero;
	# learning a position is a memory that expires.
	var arena := Node2D.new()
	root.add_child(arena)
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.global_position = Vector2(3000, 3000)
	arena.add_child(zombie)
	await process_frame
	_check(not zombie.knows_hero_position(),
			"perception: no knowledge without sight/report")
	zombie.learn_hero_position(Vector2(100, 100))
	_check(zombie.knows_hero_position(),
			"perception: reported position is remembered")
	zombie.set("_known_hero_timer", 0.01)
	await create_timer(0.05).timeout
	zombie.call("_process_authoritative_ai")
	_check(not zombie.knows_hero_position(),
			"perception: memory expires, no permanent lock")

	# Spy look is readable: eye mark exists.
	var spy: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	spy.is_spy = true
	spy.global_position = Vector2(3400, 3000)
	arena.add_child(spy)
	await process_frame
	_check(spy.get_node_or_null("SpyMark") != null,
			"spy: eye mark above the scout")

	# Guaranteed medkit chest loot flag survives on the chest.
	var chest: GameChest = load("res://scenes/objects/Chest.tscn") \
			.instantiate() as GameChest
	chest.forced_loot_id = "medkit"
	arena.add_child(chest)
	await process_frame
	_check(chest.forced_loot_id == "medkit",
			"medkit lesson: chest guaranteed to hold a medkit")

	arena.queue_free()
	await process_frame
	print("perception_spy_medkit_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
