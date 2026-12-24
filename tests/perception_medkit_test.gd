extends SceneTree
# Map-placed zombies wait for sight/gunfire memory (finite sight,
# expiring last-known spot); wave zombies hunt directly -- that
# core is guarded by no_zombie_calls_test. The medkit lesson
# guarantees a medkit chest.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Perception constants: sight is finite for map zombies.
	var zombie_script: GDScript = load("res://scripts/zombie.gd") as GDScript
	_check(float(zombie_script.get_script_constant_map()["SIGHT_RADIUS"]) < 950.0,
			"perception: sight radius is finite")

	# A map zombie far away with no report does not know the hero;
	# learning a position is a memory that expires.
	var arena := Node2D.new()
	root.add_child(arena)
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.global_position = Vector2(3000, 3000)
	arena.add_child(zombie)
	await process_frame
	_check(not zombie.knows_hero_position(),
			"perception: no knowledge without sight/gunfire")
	zombie.learn_hero_position(Vector2(100, 100))
	_check(zombie.knows_hero_position(),
			"perception: heard position is remembered")
	zombie.set("_known_hero_timer", 0.01)
	await create_timer(0.05).timeout
	zombie.call("_process_authoritative_ai")
	_check(not zombie.knows_hero_position(),
			"perception: memory expires, no permanent lock")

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
	print("perception_medkit_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
