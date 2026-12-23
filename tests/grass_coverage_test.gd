extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression: Island open ground must be textured animated grass
# (rows 7-14 of the island atlas, one source for batching), not one
# solid green tile; ruin walls keep their collision. The rest of the
# island (sea, lake, river, forest, hut) is map_variety_test.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var scene: PackedScene = load("res://scenes/maps/Island.tscn") as PackedScene
	_check(scene != null, "Island scene failed to load")
	if scene == null:
		print("Grass coverage regression failures: %d" % failures)
		quit(1)
		return
	var island: Node = scene.instantiate()
	root.add_child(island)
	await process_frame

	var tm := island.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "Island TileMapLayer missing")
	if tm != null:
		var cells := tm.get_used_cells()
		_check(cells.size() == 79 * 52, "Island rect changed: %d cells" % cells.size())
		var variants := {}
		var grass_cells := 0
		var wall_cells := 0
		var solid_cells := 0
		var rows := {}
		for cell in cells:
			var source := tm.get_cell_source_id(cell)
			var atlas := tm.get_cell_atlas_coords(cell)
			if source == 3 and atlas.x == 0 and atlas.y >= 7 and atlas.y < 15:
				grass_cells += 1
				variants[atlas.y] = int(variants.get(atlas.y, 0)) + 1
				var data := tm.get_cell_tile_data(cell)
				_check(data != null and str(data.get_custom_data("surface")) == "grass",
					"Grass cell %s lost surface=grass" % cell)
			elif source == 3 and atlas == Vector2i(4, 7):
				wall_cells += 1
				var data := tm.get_cell_tile_data(cell)
				_check(data != null and data.get_collision_polygons_count(0) > 0,
					"Ruin wall %s lost collision" % cell)
			elif source != 3:
				solid_cells += 1
			if not rows.has(cell.y):
				rows[cell.y] = []
			rows[cell.y].append(cell.x)
		_check(solid_cells == 0, "Island uses foreign atlas sources: %d" % solid_cells)
		_check(grass_cells >= 1400, "Grass coverage incomplete: %d" % grass_cells)
		_check(variants.size() == 8, "Expected 8 grass variants, got %d" % variants.size())
		_check(wall_cells == 17, "Ruin walls changed: %d" % wall_cells)
		# No holes inside any row of the island.
		for y in rows:
			var xs: Array = rows[y]
			xs.sort()
			_check(xs.size() == xs[xs.size() - 1] - xs[0] + 1,
				"Hole in island row %d" % y)
		# Grass tiles sway: 4 animation frames on the grass source.
		var grass_source := tm.tile_set.get_source(1) as TileSetAtlasSource
		_check(grass_source != null, "Grass TileSet source missing")
		if grass_source != null:
			for v in 8:
				_check(grass_source.get_tile_animation_frames_count(Vector2i(0, v)) == 4,
					"Grass variant %d lost sway animation" % v)
	island.queue_free()
	print("Grass coverage regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
