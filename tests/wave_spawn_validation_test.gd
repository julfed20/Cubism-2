extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: wave spawn points were a blind 48 px ring offset from the
# chosen anchor, so zombies could spawn inside buildings, ruin walls,
# the sea or off the map and spend the wave stuck. Every spawn point
# must now land on walkable ground when any exists near the anchor.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	await physics_frame

	var anchors: Array = game.get("_wave_anchors")
	_check(not anchors.is_empty(), "wave anchors were not captured")

	# Every ring slot of every real anchor must produce clear ground.
	for slot: int in 24:
		game.set("_next_wave_zombie_id", slot)
		var at: Vector2 = game.call("_wave_spawn_position")
		_check(bool(game.call("_is_spawn_point_clear", at)),
			"wave spawn slot %d not on clear ground: %s" % [slot, at])

	# Adversarial anchor: a blocked point (sea/wall/off-map) with clear
	# ground within the wider ring must still yield a clear spawn.
	var blocked := Vector2.INF
	var probe := Vector2(-1900, -1200)
	while probe.x < 1900.0 and blocked == Vector2.INF:
		probe.y = -1200.0
		while probe.y < 1300.0:
			if not bool(game.call("_is_spawn_point_clear", probe)) \
					and bool(game.call("_is_spawn_point_clear",
						probe + Vector2(96, 0))):
				blocked = probe
				break
			probe.y += 25.0
		probe.x += 25.0
	_check(blocked != Vector2.INF, "no blocked probe point found on Island")
	if blocked != Vector2.INF:
		game.set("_wave_anchors", [blocked] as Array[Vector2])
		for slot: int in 8:
			game.set("_next_wave_zombie_id", slot)
			var at: Vector2 = game.call("_wave_spawn_position")
			_check(bool(game.call("_is_spawn_point_clear", at)),
				"blocked-anchor spawn slot %d not clear: %s" % [slot, at])

	# No clear ground anywhere near: fall back to the anchor itself
	# instead of crashing or returning a wild point.
	var nowhere := Vector2(100000, 100000)
	game.set("_wave_anchors", [nowhere] as Array[Vector2])
	game.set("_next_wave_zombie_id", 0)
	_check(game.call("_wave_spawn_position") == nowhere,
		"hopeless anchor must fall back to itself")

	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	NetworkManager.game_mode = previous_mode
	if is_instance_valid(game):
		game.queue_free()
	await process_frame
	print("Wave spawn validation failures: %d" % failures)
	quit(1 if failures > 0 else 0)
