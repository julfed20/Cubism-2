extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression: Desert Ruins is the third map (96x60 tiles, source 4):
# temple/oasis/camp/ruins landmarks exist, the border ring is solid,
# every spawn/chest/portal/bush/zombie stands on walkable ground
# reachable from the spawn, and MapManager/NetworkManager resolve
# "Desert" to index 2 (solo level 3, online rooms) instead of
# silently falling back to Island. The Backdrop past the ring must
# read as continuing desert (same sand mix + prop scatter, a rocky
# apron fading out from the ring, ruin landmarks), because the BR
# plane flight over Desert (route +-880 at zoom 0.44) has the border
# ring in frame: bare dunes there read as the map edge.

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
	_check(MapManager.maps.size() == 3, "MapManager should hold 3 maps")
	_check(MapManager.name_for_index(2) == "Desert", "index 2 should be Desert")
	_check(MapManager.index_for_name("Desert") == 2, "Desert should be index 2")
	_check(MapManager.normalize_name("Desert") == "Desert",
			"Desert must survive name normalization")
	_check(MapManager.normalize_name("Nope") == "Island",
			"unknown maps still fall back to Island")
	NetworkManager.apply_game_config("classic", "Desert", false)
	_check(NetworkManager.map_name == "Desert"
			and NetworkManager.current_map_index == 2
			and NetworkManager.map_path == "res://scenes/maps/Desert.tscn",
			"online config should resolve Desert, got %s/%d/%s"
			% [NetworkManager.map_name, NetworkManager.current_map_index,
					NetworkManager.map_path])

	var scene: PackedScene = load("res://scenes/maps/Desert.tscn") as PackedScene
	_check(scene != null, "Desert scene failed to load")
	if scene == null:
		print("Desert map regression failures: %d" % failures)
		quit(1)
		return
	var desert: Node = scene.instantiate()
	root.add_child(desert)
	await process_frame

	var tm := desert.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "Desert TileMapLayer missing")
	if tm != null:
		var cells := tm.get_used_cells()
		_check(cells.size() == 96 * 60,
				"Desert ground should be 96x60=5760 cells, got %d" % cells.size())
		_check(tm.get_used_rect() == Rect2i(-48, -30, 96, 60),
				"Desert bounds changed: %s" % tm.get_used_rect())
		var counts := {}
		var border_solid := 0
		var border_total := 0
		var rect := tm.get_used_rect()
		for cell in cells:
			_check(tm.get_cell_source_id(cell) == 4,
					"Desert cell %s not on desert atlas source" % cell)
			var atlas := tm.get_cell_atlas_coords(cell)
			counts[atlas] = int(counts.get(atlas, 0)) + 1
			if cell.x == rect.position.x or cell.x == rect.end.x - 1 \
					or cell.y == rect.position.y or cell.y == rect.end.y - 1:
				border_total += 1
				if _is_solid(tm, cell):
					border_solid += 1
		_check(border_solid == border_total,
				"Desert border must be fully solid: %d/%d"
				% [border_solid, border_total])
		# Landmarks: temple mosaic, oasis water, palms, camp tents,
		# cacti cover and the stone path network.
		_check(int(counts.get(Vector2i(6, 0), 0)) >= 30, "temple mosaic missing")
		_check(int(counts.get(Vector2i(7, 0), 0)) >= 60, "oasis water missing")
		_check(int(counts.get(Vector2i(8, 1), 0)) >= 6, "oasis palms missing")
		_check(int(counts.get(Vector2i(5, 2), 0)) >= 3, "camp tents missing")
		_check(int(counts.get(Vector2i(7, 1), 0)) >= 20, "cactus cover missing")
		_check(int(counts.get(Vector2i(4, 0), 0)) >= 150, "stone paths missing")
		_check(int(counts.get(Vector2i(3, 1), 0)) >= 6, "temple pillars missing")

		# Reachability: flood fill from the spawn over walkable cells.
		var spawn := desert.get_node_or_null("PlayerSpawn") as Node2D
		_check(spawn != null, "Desert PlayerSpawn missing")
		var start := tm.local_to_map(tm.to_local(spawn.global_position))
		var seen := {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var cell: Vector2i = queue.pop_back()
			for dir in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
				var next: Vector2i = cell + dir
				if not seen.has(next) and rect.has_point(next) \
						and not _is_solid(tm, next):
					seen[next] = true
					queue.append(next)
		var chests := get_nodes_in_group("chest_spawn")
		_check(chests.size() >= 8, "Desert should have >=8 chests, got %d" % chests.size())
		for node in desert.get_children():
			if node is Node2D and (node.name.begins_with("ChestSpawn")
					or node.name.begins_with("Zombie")
					or node.name.begins_with("Bush")):
				var cell := tm.local_to_map(tm.to_local((node as Node2D).global_position))
				_check(seen.has(cell), "%s at %s unreachable" % [node.name, cell])
		var portals := desert.get_node_or_null("PortalPair")
		_check(portals != null, "Desert PortalPair missing")
		if portals != null:
			for point in [portals.point_a, portals.point_b]:
				var cell := tm.local_to_map(tm.to_local(point))
				_check(seen.has(cell), "portal at %s unreachable" % cell)

	# Backdrop: visual desert past the border, no collision, no
	# holes, nothing painted over the playable rect.
	var backdrop := desert.get_node_or_null("Backdrop") as TileMapLayer
	_check(backdrop != null, "Desert Backdrop layer missing")
	if backdrop != null:
		_check(not backdrop.collision_enabled,
				"Desert Backdrop must not collide")
		var bounds := Rect2i(-48, -30, 96, 60)
		var ext := bounds.grow(36)
		_check(backdrop.get_used_rect() == ext,
				"Desert Backdrop rect %s, expected %s"
				% [backdrop.get_used_rect(), ext])
		_check(backdrop.get_used_cells().size()
				== ext.get_area() - bounds.get_area(),
				"Desert Backdrop has holes or paints playable cells")
		# Rocky apron hugging the ring vs open-desert scatter far
		# out, and the inside base-sand detail mix continuing.
		var rocky := [Vector2i(6, 1), Vector2i(5, 1), Vector2i(2, 1),
				Vector2i(7, 1)]
		var ring_total := 0
		var ring_rocky := 0
		var far_total := 0
		var far_props := 0
		var detail := 0
		var ruin_floor := 0
		for cell in backdrop.get_used_cells():
			var dx := maxi(bounds.position.x - cell.x,
					cell.x - (bounds.end.x - 1))
			var dy := maxi(bounds.position.y - cell.y,
					cell.y - (bounds.end.y - 1))
			var dist := maxi(maxi(dx, dy), 0)
			var atlas := backdrop.get_cell_atlas_coords(cell)
			if dist == 1:
				ring_total += 1
				if atlas in rocky:
					ring_rocky += 1
			elif dist >= 10:
				far_total += 1
				if atlas in rocky or atlas == Vector2i(4, 1):
					far_props += 1
			if atlas in [Vector2i(3, 0), Vector2i(6, 3),
					Vector2i(8, 2), Vector2i(6, 2)]:
				detail += 1
			if atlas == Vector2i(5, 0):
				ruin_floor += 1
		_check(ring_total > 0 and ring_rocky * 100 >= ring_total * 35,
				"backdrop apron too thin at the ring: %d/%d rocky"
				% [ring_rocky, ring_total])
		_check(far_total > 0 and far_props * 100 >= far_total
				and far_props * 100 <= far_total * 10,
				"backdrop far scatter off: %d/%d props"
				% [far_props, far_total])
		_check(detail >= 200,
				"backdrop sand detail missing: %d cells" % detail)
		_check(ruin_floor >= 100,
				"backdrop ruin landmarks missing: %d floor cells"
				% ruin_floor)
		# Plane-flight frame (route +-880, MAP_ZOOM, 1707-wide
		# viewport) must stay inside the backdrop: no grey void.
		var view_edge := 880.0 + (1707.0 / BrDrop.MAP_ZOOM) * 0.5
		_check(view_edge < float(ext.end.x) * 50.0,
				"flight view %.0f escapes backdrop %.0f"
				% [view_edge, float(ext.end.x) * 50.0])

	print("Desert map regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
