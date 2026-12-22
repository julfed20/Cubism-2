extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression: City must be a real city (avenues, sidewalks, solid building
# blocks, parks, plaza), not the empty TileMapLayer it used to be, and every
# spawn/chest/portal/bush/zombie must stand on walkable, reachable ground.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _is_solid(tm: TileMapLayer, cell: Vector2i) -> bool:
	var data := tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) > 0


func _run() -> void:
	var scene: PackedScene = load("res://scenes/maps/City.tscn") as PackedScene
	_check(scene != null, "City scene failed to load")
	if scene == null:
		print("City map regression failures: %d" % failures)
		quit(1)
		return
	var city: Node = scene.instantiate()
	root.add_child(city)
	await process_frame

	var tm := city.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "City TileMapLayer missing")
	if tm != null:
		var cells := tm.get_used_cells()
		_check(cells.size() == 864, "City ground should be 36x24=864 cells, got %d" % cells.size())
		_check(tm.get_used_rect() == Rect2i(-18, -12, 36, 24),
				"City bounds changed: %s" % tm.get_used_rect())
		var road := 0
		var sidewalk := 0
		var plaza := 0
		var grass := 0
		var building := 0
		var roof_colours := {}
		for cell in cells:
			var source := tm.get_cell_source_id(cell)
			var atlas := tm.get_cell_atlas_coords(cell)
			var data := tm.get_cell_tile_data(cell)
			if source == 1:
				grass += 1
				_check(data != null and str(data.get_custom_data("surface")) == "grass",
						"Park cell %s lost surface=grass" % cell)
			elif source == 2 and atlas.y == 0 and atlas.x <= 5:
				road += 1
				_check(not _is_solid(tm, cell), "Road cell %s is solid" % cell)
			elif source == 2 and atlas.y == 0 and atlas.x <= 7:
				sidewalk += 1
			elif source == 2 and atlas == Vector2i(8, 0):
				plaza += 1
			elif source == 2 and atlas.y >= 1:
				building += 1
				roof_colours[atlas.y] = true
				_check(_is_solid(tm, cell), "Building cell %s lost collision" % cell)
			else:
				_check(false, "Unexpected tile at %s: source %d atlas %s" % [cell, source, atlas])
			if source == 2:
				_check(data != null and str(data.get_custom_data("surface")) == "stone",
						"City cell %s lost surface=stone" % cell)
		_check(road == 318, "Expected 318 road cells, got %d" % road)
		_check(sidewalk == 273, "Expected 273 sidewalk cells, got %d" % sidewalk)
		_check(plaza == 25, "Expected 25 plaza cells, got %d" % plaza)
		_check(grass == 26, "Expected 26 park grass cells, got %d" % grass)
		_check(building == 222, "Expected 222 building cells, got %d" % building)
		_check(roof_colours.size() == 4, "Expected 4 roof colours, got %d" % roof_colours.size())

		# Every placed object stands on walkable ground reachable from spawn.
		var targets := ["PlayerSpawn", "ChestSpawnNorth", "ChestSpawnSouth",
				"ChestSpawnCenter", "BushNorth", "BushSouth", "BushParkNE",
				"BushParkSW", "ZombieNorth",
				"ZombieEast", "ZombieWest", "ZombieSouth"]
		var target_cells := {}
		for node_name in targets:
			var node := city.get_node_or_null(node_name) as Node2D
			_check(node != null, "City node %s missing" % node_name)
			if node != null:
				var cell := tm.local_to_map(tm.to_local(node.global_position))
				target_cells[node_name] = cell
				_check(tm.get_cell_source_id(cell) != -1,
						"%s stands off the map at %s" % [node_name, cell])
				_check(not _is_solid(tm, cell),
						"%s stands inside a building at %s" % [node_name, cell])
		var portal := city.get_node_or_null("PortalPair")
		_check(portal != null, "City PortalPair missing")
		if portal != null:
			for key in ["point_a", "point_b"]:
				var cell := tm.local_to_map(tm.to_local(portal.get(key)))
				target_cells["Portal " + key] = cell
				_check(not _is_solid(tm, cell),
						"Portal %s inside a building at %s" % [key, cell])
		if target_cells.has("PlayerSpawn"):
			var seen := {}
			var queue: Array[Vector2i] = [target_cells["PlayerSpawn"]]
			seen[queue[0]] = true
			while not queue.is_empty():
				var cell: Vector2i = queue.pop_back()
				for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = cell + step
					if seen.has(next) or tm.get_cell_source_id(next) == -1:
						continue
					if _is_solid(tm, next):
						continue
					seen[next] = true
					queue.append(next)
			for node_name in target_cells:
				_check(seen.has(target_cells[node_name]),
						"%s is unreachable from spawn (walled off)" % node_name)
	city.queue_free()
	print("City map regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
