extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression (owner playtest 2026-12-23): zombies got stuck on blocks
# and stood there dumbly. Reproduced headless in the City: the baked
# navmesh keeps exactly the body's half-width from walls, so the old
# square body caught a building corner and slid at 0.05 px/s forever.
# Steering is now hybrid, per the owner's rule: free line to the hero
# -> smooth direct movement; blocked or stuck -> square + diagonal
# grid path through tile-cell centres; inside a solid block -> escape
# to the nearest free cell. The boss routes only through gaps its
# 84 px body fits.

var failures: int = 0
var _tm: TileMapLayer
var _player: GamePlayer
var _player_home: Vector2 = Vector2.ZERO
var _zombies: Array[GameZombie] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _is_solid(cell: Vector2i) -> bool:
	var data := _tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) > 0


func _cell_center(cell: Vector2i) -> Vector2:
	return _tm.to_global(_tm.map_to_local(cell))


func _reset_player(at: Vector2) -> void:
	_player_home = at
	_player.global_position = at
	_player.hp = 100000.0
	_player.is_hidden = false
	_player.velocity = Vector2.ZERO


## Poll physics frames until every zombie is within `distance` of the
## hero or the timeout runs out. Returns seconds taken, -1 on timeout.
func _wait_until_close(distance: float, timeout: float) -> float:
	var elapsed: float = 0.0
	while elapsed < timeout:
		# Pin the hero: bite knockback would otherwise shove them
		# across the map and turn this into a chase test.
		_player.global_position = _player_home
		_player.velocity = Vector2.ZERO
		_player.knockback_velocity = Vector2.ZERO
		_player.is_hidden = false
		_player.hp = 100000.0
		var all_close: bool = true
		for zombie: GameZombie in _zombies:
			# Perception (2026-12-24): the crowd knows where the
			# hero is via screams/reports, refreshed like a chain.
			zombie.learn_hero_position(_player.global_position)
			if zombie.global_position.distance_to(_player.global_position) > distance:
				all_close = false
		if all_close:
			return elapsed
		await physics_frame
		elapsed += 1.0 / 60.0
	for zombie: GameZombie in _zombies:
		print("pathfinding timeout: zombie at ", zombie.global_position,
			" cell ", _tm.local_to_map(_tm.to_local(zombie.global_position)),
			" dist ", zombie.global_position.distance_to(_player.global_position),
			" target ", zombie.get("_current_target"))
	return -1.0


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	# Same navigation setup as scripts/game.gd, so the navmesh
	# fallback and RVO avoidance behave as in a real match. The arena
	# gets its own navigation map: earlier tests in run_all bake
	# regions into the default map (real Game instances), and those
	# leftover polygons pulled this test's crowd into a building wall
	# once the maps grew roadworks/forest obstacles.
	var nav_map := NavigationServer2D.map_create()
	NavigationServer2D.map_set_active(nav_map, true)
	var region := NavigationRegion2D.new()
	region.set_navigation_map(nav_map)
	arena.add_child(region)
	var map_root := Node2D.new()
	region.add_child(map_root)
	var city: Node = load("res://scenes/maps/City.tscn").instantiate()
	map_root.add_child(city)
	for node: Node in city.find_children("*", "CharacterBody2D", true, false):
		node.queue_free()
	for node: Node in city.find_children("*", "Area2D", true, false):
		node.queue_free()
	await process_frame
	_tm = city.get_node("TileMapLayer") as TileMapLayer
	var poly := NavigationPolygon.new()
	poly.agent_radius = 20.0
	poly.parsed_geometry_type = 2
	poly.parsed_collision_mask = 1
	poly.add_outline(PackedVector2Array([
		Vector2(-5000.0, -5000.0), Vector2(5000.0, -5000.0),
		Vector2(5000.0, 5000.0), Vector2(-5000.0, 5000.0)]))
	region.navigation_polygon = poly
	region.bake_navigation_polygon()
	await physics_frame
	await physics_frame

	# A solid building block with free ground west and east: the
	# exact corner the old steering wedged on forever.
	var spot := Vector2i.ZERO
	var rect := _tm.get_used_rect()
	for y: int in range(rect.position.y + 6, rect.end.y - 6):
		for x: int in range(rect.position.x + 8, rect.end.x - 8):
			var cell := Vector2i(x, y)
			if not _is_solid(cell):
				continue
			var ok: bool = true
			for dx: int in range(-2, 3):
				if not _is_solid(cell + Vector2i(dx, 0)):
					ok = false
			for dx: int in [-5, -4, 4, 5]:
				if _is_solid(cell + Vector2i(dx, 0)):
					ok = false
			if ok:
				spot = cell
				break
		if spot != Vector2i.ZERO:
			break
	_check(spot != Vector2i.ZERO, "no building test spot found in City")
	if spot == Vector2i.ZERO:
		print("Zombie pathfinding failures: %d" % failures)
		quit(1)
		return
	var west: Vector2 = _cell_center(spot + Vector2i(-5, 0))
	var east: Vector2 = _cell_center(spot + Vector2i(5, 0))

	# Grid route: square + diagonal steps, never through a block,
	# never cutting a solid corner.
	var cells: Array[Vector2i] = GameZombie.grid_path_cells(
		_tm, spot + Vector2i(-5, 0), spot + Vector2i(5, 0))
	_check(cells.size() >= 8, "grid route around building too short: %d" % cells.size())
	for i: int in range(cells.size()):
		_check(not _is_solid(cells[i]), "grid route enters solid cell %s" % cells[i])
		if i > 0:
			var step: Vector2i = cells[i] - cells[i - 1]
			_check(maxi(absi(step.x), absi(step.y)) == 1,
				"grid step is not square/diagonal: %s" % step)
			if step.x != 0 and step.y != 0:
				_check(not _is_solid(cells[i - 1] + Vector2i(step.x, 0))
					and not _is_solid(cells[i - 1] + Vector2i(0, step.y)),
					"grid route cuts a solid corner at %s" % cells[i])
	# Boss route exists too and stays out of solid cells.
	var boss_cells: Array[Vector2i] = GameZombie.grid_path_cells(
		_tm, spot + Vector2i(-5, 0), spot + Vector2i(5, 0), true)
	_check(not boss_cells.is_empty(), "boss has no route around the building")
	for cell: Vector2i in boss_cells:
		_check(not _is_solid(cell), "boss route enters solid cell %s" % cell)
	# Line of sight: through the building blocked, along the street clear.
	_check(not GameZombie.has_clear_line(_tm, west, east, 20.0),
		"line through a building reported clear")
	_check(GameZombie.has_clear_line(_tm,
		_cell_center(spot + Vector2i(-5, -3)),
		_cell_center(spot + Vector2i(5, -3)), 20.0),
		"line along an open street reported blocked")

	_player = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(_player)
	_reset_player(east)

	# A crowd west of the building must all get around it to the hero.
	for i: int in range(6):
		var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
		zombie.hunts_always = true
		arena.add_child(zombie)
		zombie.navigation_agent.set_navigation_map(nav_map)
		zombie.global_position = west + Vector2(float(i % 3) * 55.0 - 55.0,
			float(i / 3) * 70.0 - 35.0)
		_zombies.append(zombie)
	# 150px, not attack range: crowd separation keeps the outer
	# zombies ~140px from the hero while they jostle on the east
	# side; that still proves every one got around the building.
	var crowd_time: float = await _wait_until_close(150.0, 18.0)
	_check(crowd_time > 0.0,
		"zombie crowd never got around the building (stuck on a block)")
	for zombie: GameZombie in _zombies.slice(1):
		zombie.queue_free()
	_zombies = [_zombies[0]]
	await process_frame

	# Inside a solid block: escape and still reach the hero.
	_reset_player(east)
	var zombie: GameZombie = _zombies[0]
	zombie.set("_can_attack", true)
	zombie.is_attacking = false
	zombie.global_position = _cell_center(spot)
	var escape_time: float = await _wait_until_close(110.0, 14.0)
	_check(escape_time > 0.0, "zombie inside a building never escaped to the hero")
	_check(not _is_solid(_tm.local_to_map(_tm.to_local(zombie.global_position))),
		"zombie ended up inside a solid cell")
	zombie.queue_free()
	_zombies.clear()
	await process_frame

	# Boss around the same building: its body does not fit the
	# pinched street the normal zombies used, so it must route wider
	# and still arrive in bat range.
	var boss: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	boss.is_boss = true
	boss.hunts_always = true
	arena.add_child(boss)
	boss.navigation_agent.set_navigation_map(nav_map)
	boss.global_position = west
	boss.set("_throw_cooldown", 999.0)
	_zombies = [boss]
	_reset_player(east)
	var boss_time: float = await _wait_until_close(175.0, 18.0)
	_check(boss_time > 0.0, "boss never got around the building")
	boss.queue_free()
	_zombies.clear()
	await process_frame

	# Open ground: direct smooth movement, no grid detour. Find a
	# clear 12x3 patch and run west -> east across it.
	var open_cell := Vector2i.ZERO
	for y: int in range(rect.position.y + 2, rect.end.y - 2):
		for x: int in range(rect.position.x + 2, rect.end.x - 12):
			var clear: bool = true
			for dy: int in range(-1, 2):
				for dx: int in range(0, 12):
					if _is_solid(Vector2i(x + dx, y + dy)):
						clear = false
			if clear:
				open_cell = Vector2i(x, y)
				break
		if open_cell != Vector2i.ZERO:
			break
	_check(open_cell != Vector2i.ZERO, "no open-ground test patch found in City")
	if open_cell != Vector2i.ZERO:
		var runner: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
		runner.hunts_always = true
		arena.add_child(runner)
		runner.navigation_agent.set_navigation_map(nav_map)
		var start: Vector2 = _cell_center(open_cell + Vector2i(1, 0))
		var finish: Vector2 = _cell_center(open_cell + Vector2i(10, 0))
		runner.global_position = start
		_zombies = [runner]
		_reset_player(finish)
		var max_lateral: float = 0.0
		var elapsed: float = 0.0
		while elapsed < 10.0 \
				and runner.global_position.distance_to(finish) > 90.0:
			_player.global_position = _player_home
			_player.velocity = Vector2.ZERO
			_player.knockback_velocity = Vector2.ZERO
			_player.is_hidden = false
			max_lateral = maxf(max_lateral, absf(runner.global_position.y - start.y))
			await physics_frame
			elapsed += 1.0 / 60.0
		_check(runner.global_position.distance_to(finish) <= 90.0,
			"zombie never crossed open ground to the hero")
		_check(max_lateral < 60.0,
			"open-ground movement detoured %.0f px sideways" % max_lateral)
		runner.queue_free()
		_zombies.clear()

	print("Zombie pathfinding failures: %d" % failures)
	quit(1 if failures > 0 else 0)
