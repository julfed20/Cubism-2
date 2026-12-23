extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: in Battle Royale every chest and both portal ends start
# inside the starting zone. Markers are authored for classic, so on
# wide maps (Desert 3/8 chests + both portal ends, City outer chests)
# they sat past the parachute clamp and were lootable only by taking
# zone damage. BR pulls them radially to just inside the circle on
# walkable ground; classic keeps the authored positions.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _chests(game: Node) -> Array:
	var found: Array = []
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GameChest:
			found.append(node)
	return found


func _portal(game: Node) -> PortalPair:
	for node: Node in game.find_children("*", "PortalPair", true, false):
		return node as PortalPair
	return null


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")
	# Pure radial pull: inside untouched, outside lands on the limit
	# keeping its direction.
	var inside := Vector2(300, -400)
	_check(game_script.br_loot_position(inside, Vector2.ZERO, 1557.0) == inside,
			"inside point must not move")
	var pulled: Vector2 = game_script.br_loot_position(
			Vector2(1925, -964), Vector2.ZERO, 1557.0)
	_check(absf(pulled.length() - (1557.0 - 140.0)) < 0.5,
			"pulled point must sit at zone-margin, got %f" % pulled.length())
	_check(pulled.normalized().distance_to(Vector2(1925, -964).normalized()) < 0.001,
			"pulled point must keep its direction")

	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Desert Royale: all 8 chests + both portal ends inside the zone,
	# on clear ground, no two pulled chests stacked.
	GameState.current_mode = "battle_royale"
	GameState.current_level = 3
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var chests := _chests(game)
	_check(chests.size() == 8, "Desert BR should spawn 8 chests, got %d" % chests.size())
	var positions: Array[Vector2] = []
	for chest: Node2D in chests:
		_check(chest.global_position.distance_to(game.zone_center)
				<= game.zone_start_radius - 80.0,
				"BR chest outside starting zone: %s (zone %f)"
				% [chest.global_position, game.zone_start_radius])
		# Pulled-in chests (near the limit) must land on clear ground;
		# authored inner chests keep their classic spots as-is.
		if chest.global_position.distance_to(game.zone_center) \
				> game.zone_start_radius - 300.0:
			_check(bool(game.call("_is_spawn_point_clear", chest.global_position)),
					"pulled BR chest not on clear ground: %s" % chest.global_position)
		for other in positions:
			_check(chest.global_position.distance_to(other) >= 100.0,
					"BR chests stacked: %s vs %s" % [chest.global_position, other])
		positions.append(chest.global_position)
	var portal := _portal(game)
	_check(portal != null, "Desert portal pair missing")
	if portal != null:
		for point in [portal.to_global(portal.point_a),
				portal.to_global(portal.point_b)]:
			_check(point.distance_to(game.zone_center)
					<= game.zone_start_radius - 80.0,
					"BR portal end outside starting zone: %s" % point)
			_check(bool(game.call("_is_spawn_point_clear", point)),
					"BR portal end not on clear ground: %s" % point)
	game.queue_free()
	await process_frame
	await process_frame

	# Classic Desert keeps the authored far chest where it was placed.
	GameState.current_mode = "classic"
	GameState.current_level = 3
	game = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var far_found := false
	for chest: Node2D in _chests(game):
		if chest.global_position.distance_to(Vector2(1925, -964)) < 1.0:
			far_found = true
	_check(far_found, "classic far chest must stay at its authored marker")
	portal = _portal(game)
	if portal != null:
		_check(portal.to_global(portal.point_a).distance_to(Vector2(-2075, -1164)) < 1.0,
				"classic portal end must stay authored")
	game.queue_free()
	await process_frame

	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	print("BR loot zone regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
