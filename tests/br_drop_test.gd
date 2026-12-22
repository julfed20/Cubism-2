extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: BR drop sequence — cutscene pauses the match and hides the
# hero, flight moves the plane, JUMP opens the parachute, steering moves
# the hero, landing restores zoom/scale and unpauses.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	root.add_child(player)
	var drop := BrDrop.new()
	root.add_child(drop)
	await process_frame
	var base_zoom: Vector2 = player.camera.zoom

	drop.start(player, Vector2.ZERO)
	_check((Engine.get_main_loop() as SceneTree).paused, "match must pause during the drop")
	_check(not player.visible, "hero hidden during cutscene/flight")
	_check(player.camera.zoom.x < 0.6, "map zoom during flight, got %s" % player.camera.zoom)
	_check(drop.phase == BrDrop.Phase.CUTSCENE, "starts with plane cutscene")

	_check(player.is_airborne, "hero is airborne in the plane")
	var hp_before: float = player.hp
	_check(not player.take_damage(25.0), "no damage while airborne")
	_check(player.hp == hp_before, "hp unchanged while airborne")
	# Earlier tests may leave players in the group; hide them so the
	# zombie targeting checks only see our hero.
	for node: Node in get_nodes_in_group("player"):
		if node != player and node is GamePlayer:
			(node as GamePlayer).is_hidden = true
	var zombie: Node = load("res://scenes/objects/Zombie.tscn").instantiate()
	root.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(80, 0)
	_check(zombie._find_nearest_alive_player() == null, "zombies ignore airborne hero")

	drop._to_flight()
	_check(drop.phase == BrDrop.Phase.FLIGHT, "cutscene leads to flight")
	var start_pos: Vector2 = player.global_position
	for i: int in 60:
		drop._process(0.1)
	_check(player.global_position.distance_to(start_pos) > 300.0, "plane carries hero across the map")

	drop.jump()
	_check(drop.phase == BrDrop.Phase.PARACHUTE, "JUMP opens parachute")
	_check(player.visible, "hero visible under parachute")
	var jump_pos: Vector2 = player.global_position
	Input.action_press("ui_right")
	for i: int in 30:
		drop._process(0.1)
	Input.action_release("ui_right")
	_check(player.global_position.x > jump_pos.x + 100.0, "steering moves hero right while descending")
	_check(player.global_position.length() <= BrDrop.DROP_RADIUS + 1.0, "hero stays inside drop radius")

	for i: int in 60:
		if drop.phase == BrDrop.Phase.DONE:
			break
		drop._process(0.1)
	_check(drop.phase == BrDrop.Phase.DONE, "parachute descent ends with landing")
	_check(not (Engine.get_main_loop() as SceneTree).paused, "match unpauses after landing")
	_check(player.camera.zoom == base_zoom, "combat zoom restored, got %s" % player.camera.zoom)
	_check(player.scale == Vector2.ONE, "hero scale restored after landing")
	_check(not player.is_airborne, "hero grounded after landing")
	_check(player.is_shielded(), "landing shield active after touchdown")
	_check(not player.take_damage(25.0), "landing shield blocks damage")
	_check(player.hp == hp_before, "hp unchanged under landing shield")
	_check(zombie._find_nearest_alive_player() == player, "zombies target hero again after landing")
	_check(BrDrop.shadow_radius(1.0) > BrDrop.shadow_radius(0.0), "shadow grows while descending")
	_check(BrDrop.shadow_alpha(1.0) > BrDrop.shadow_alpha(0.0), "shadow darkens while descending")

	print("br_drop_test failures: ", failures)
	quit(1 if failures > 0 else 0)
