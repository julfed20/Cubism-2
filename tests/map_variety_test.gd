extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression (owner feedback 2026-12-23): classic Island must be a
# varied place — sea/beach boundary, lake, river with bridges and
# fords, forests, mushrooms, forester's hut, mountains — and neither
# map may let the hero walk off into the void: every border cell is
# solid, invisible walls ring both rects, and every placed object
# stands on walkable ground reachable from spawn. Island tiles all
# come from one atlas source so the layer batches (draw calls).
# Past each rect a collision-free Backdrop layer (ocean / more city)
# fills 36 tiles on every side, so at the boundary the camera sees
# the world continuing, never the grey void (owner feedback).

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


func _check_map(path: String, label: String) -> TileMapLayer:
	var scene: PackedScene = load(path) as PackedScene
	_check(scene != null, "%s scene failed to load" % label)
	if scene == null:
		return null
	var map: Node = scene.instantiate()
	root.add_child(map)
	await process_frame
	var tm := map.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "%s TileMapLayer missing" % label)
	if tm == null:
		map.queue_free()
		return null
	# Boundary: no walkable border cell, walls present.
	var rect := tm.get_used_rect()
	var border_walkable := 0
	for cell in tm.get_used_cells():
		if cell.x == rect.position.x or cell.y == rect.position.y \
				or cell.x == rect.end.x - 1 or cell.y == rect.end.y - 1:
			if not _is_solid(tm, cell):
				border_walkable += 1
	_check(border_walkable == 0,
			"%s has %d walkable border cells (hero can leave the map)"
			% [label, border_walkable])
	var walls := map.get_node_or_null("BoundaryWalls") as StaticBody2D
	_check(walls != null, "%s BoundaryWalls missing" % label)
	if walls != null:
		_check(walls.get_child_count() == 4,
				"%s should have 4 boundary walls" % label)
		_check(walls.collision_layer == 1,
				"%s walls must collide with hero/zombies/bullets" % label)
	# Backdrop: visual continuation past the rect, no collision,
	# no holes, nothing painted over the playable area.
	var backdrop := map.get_node_or_null("Backdrop") as TileMapLayer
	_check(backdrop != null, "%s Backdrop layer missing" % label)
	if backdrop != null:
		_check(not backdrop.collision_enabled,
				"%s Backdrop must not collide" % label)
		var ext := rect.grow(36)
		_check(backdrop.get_used_rect() == ext,
				"%s Backdrop rect %s, expected %s"
				% [label, backdrop.get_used_rect(), ext])
		var holes := 0
		var inside := 0
		for y in range(ext.position.y, ext.end.y):
			for x in range(ext.position.x, ext.end.x):
				var cell := Vector2i(x, y)
				if rect.has_point(cell):
					if backdrop.get_cell_source_id(cell) != -1:
						inside += 1
				elif backdrop.get_cell_source_id(cell) == -1:
					holes += 1
		_check(holes == 0,
				"%s Backdrop has %d holes (grey void visible)"
				% [label, holes])
		_check(inside == 0,
				"%s Backdrop paints %d playable cells" % [label, inside])
	# Reachability: BFS from spawn covers every walkable cell and
	# every placed object.
	var spawn := map.get_node_or_null("PlayerSpawn") as Node2D
	_check(spawn != null, "%s PlayerSpawn missing" % label)
	if spawn != null:
		var start := tm.local_to_map(tm.to_local(spawn.global_position))
		var seen := {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
					Vector2i.DOWN]:
				var next: Vector2i = cell + step
				if seen.has(next) or tm.get_cell_source_id(next) == -1 \
						or _is_solid(tm, next):
					continue
				seen[next] = true
				queue.append(next)
		var unreachable := 0
		for cell in tm.get_used_cells():
			if not _is_solid(tm, cell) and not seen.has(cell):
				unreachable += 1
		_check(unreachable == 0,
				"%s has %d unreachable walkable cells" % [label, unreachable])
		for child in map.get_children():
			if child is Node2D and child.name != "TileMapLayer" \
					and child.name != "BoundaryWalls":
				var cell := tm.local_to_map(
						tm.to_local((child as Node2D).global_position))
				_check(not _is_solid(tm, cell),
						"%s %s stands inside a solid tile" % [label, child.name])
				_check(seen.has(cell),
						"%s %s unreachable from spawn" % [label, child.name])
	return tm


func _run() -> void:
	var island := await _check_map("res://scenes/maps/Island.tscn", "Island")
	if island != null:
		_check(island.get_used_rect() == Rect2i(-40, -25, 79, 52),
				"Island bounds moved (BR zone/drop radii derive from them): %s"
				% island.get_used_rect())
		var counts := {}
		var sources := {}
		for cell in island.get_used_cells():
			sources[island.get_cell_source_id(cell)] = true
			var atlas := island.get_cell_atlas_coords(cell)
			counts[atlas] = int(counts.get(atlas, 0)) + 1
		_check(sources.size() == 1 and sources.has(3),
				"Island must use one atlas source for batching, got %s"
				% str(sources.keys()))
		# Deep group incl. row-8 glint/ripple variants: the sea mix
		# spreads over four tiles now, so count them all.
		var water := int(counts.get(Vector2i(3, 0), 0)) \
				+ int(counts.get(Vector2i(4, 0), 0)) \
				+ int(counts.get(Vector2i(4, 8), 0)) \
				+ int(counts.get(Vector2i(5, 8), 0))
		_check(water > 500, "Island sea/lake too small: %d" % water)
		_check(int(counts.get(Vector2i(0, 0), 0)) > 100,
				"Island beaches missing")
		var trees := 0
		for col in range(0, 5):
			trees += int(counts.get(Vector2i(col, 2), 0))
		_check(trees > 120, "Island forest too thin: %d trees" % trees)
		var mushrooms := int(counts.get(Vector2i(0, 3), 0)) \
				+ int(counts.get(Vector2i(1, 3), 0)) \
				+ int(counts.get(Vector2i(7, 2), 0))
		_check(mushrooms > 40, "Island mushrooms missing: %d" % mushrooms)
		var mountains := 0
		for col in range(0, 5):
			mountains += int(counts.get(Vector2i(col, 5), 0))
		_check(mountains > 150,
				"Island mountain/dense-pine boundary missing: %d" % mountains)
		# Forester's hut: walls, windows, door, roof, porch.
		for tile in [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4),
				Vector2i(3, 4), Vector2i(4, 4), Vector2i(7, 4)]:
			_check(int(counts.get(tile, 0)) > 0,
					"Hut tile %s missing" % tile)
		# River crossings stay walkable: bridges and fords.
		for cell in [Vector2i(3, 9), Vector2i(-15, 13),
				Vector2i(8, 8), Vector2i(-9, 10)]:
			_check(not _is_solid(island, cell),
					"River crossing %s is solid" % cell)
		_check(int(counts.get(Vector2i(8, 0), 0)) >= 2,
				"River bridges missing")
		var bushes := 0
		for child in island.get_parent().get_children():
			if child.name.begins_with("Bush"):
				bushes += 1
		_check(bushes >= 10, "Island stealth bushes missing: %d" % bushes)
		island.get_parent().queue_free()
		await process_frame

	var city := await _check_map("res://scenes/maps/City.tscn", "City")
	if city != null:
		var roadworks := 0
		var kinds := {}
		for cell in city.get_used_cells():
			var atlas := city.get_cell_atlas_coords(cell)
			if atlas.y == 12:
				roadworks += 1
				kinds[atlas.x] = true
				_check(_is_solid(city, cell),
						"Roadworks cell %s lost collision" % cell)
		_check(roadworks > 80,
				"City roadworks boundary too thin: %d" % roadworks)
		_check(kinds.size() >= 7,
				"City boundary lacks variety: %d kinds" % kinds.size())
		city.get_parent().queue_free()

	print("Map variety regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
