extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (needs autoloads)
# Regression: City is a huge 144x68-tile city (7200x3400 px) so its
# borders stay out of frame during the BR plane flight and after
# landing; districts hold avenues, solid buildings, parks, plazas and
# street props, and every spawn/chest/portal/bush/zombie stands on
# walkable, reachable ground. Node count stays phone-friendly: the
# whole city is tiles on one TileMapLayer plus a few dozen objects.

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
		_check(cells.size() == 144 * 68,
				"City ground should be 144x68=9792 cells, got %d" % cells.size())
		_check(tm.get_used_rect() == Rect2i(-72, -34, 144, 68),
				"City bounds changed: %s" % tm.get_used_rect())

		# Plane-flight visibility: at MAP_ZOOM on a 2400x1080 phone
		# (viewport 1707x768) the visible world is ~4492x2021 px and the
		# route runs +-1300x+-442 around the centre, so the map must
		# extend past 1300+2246 horizontally and 442+1011 vertically.
		var visible := Vector2(1707, 768) / BrDrop.MAP_ZOOM
		_check(7200.0 > 2.0 * (1300.0 + visible.x * 0.5),
				"City too narrow: borders would show from the plane")
		_check(3400.0 > 2.0 * (442.0 + visible.y * 0.5),
				"City too short: borders would show from the plane")

		var road := 0
		var sidewalk := 0
		var plaza := 0
		var grass := 0
		var building := 0
		var props := 0
		var shopfronts := 0
		var parking := 0
		var roof_details := 0
		var park_extras := 0
		var cars := 0
		var roadworks := 0
		var roof_colours := {}
		var border_building_or_road := 0
		var border_total := 0
		var rect := tm.get_used_rect()
		for cell in cells:
			var source := tm.get_cell_source_id(cell)
			var atlas := tm.get_cell_atlas_coords(cell)
			var data := tm.get_cell_tile_data(cell)
			if source == 2 and atlas.y == 6:
				grass += 1
				_check(data != null and str(data.get_custom_data("surface")) == "grass",
						"Park cell %s lost surface=grass" % cell)
			elif source == 2 and atlas.y == 0 and atlas.x <= 5:
				road += 1
				_check(not _is_solid(tm, cell), "Road cell %s is solid" % cell)
			elif source == 2 and atlas.y == 0 and atlas.x <= 7:
				sidewalk += 1
				_check(not _is_solid(tm, cell), "Sidewalk cell %s is solid" % cell)
			elif source == 2 and atlas == Vector2i(8, 0):
				plaza += 1
				_check(not _is_solid(tm, cell), "Plaza cell %s is solid" % cell)
			elif source == 2 and atlas.y >= 1 and atlas.y <= 4:
				building += 1
				roof_colours[atlas.y] = true
				_check(_is_solid(tm, cell), "Building cell %s lost collision" % cell)
			elif source == 2 and atlas.y == 5:
				props += 1
				_check(_is_solid(tm, cell), "Prop cell %s lost collision" % cell)
			elif source == 2 and atlas.y == 7:
				shopfronts += 1
				_check(_is_solid(tm, cell), "Shopfront cell %s lost collision" % cell)
			elif source == 2 and atlas.y == 8:
				parking += 1
				if atlas.x in [4, 7]:
					_check(_is_solid(tm, cell), "Parking island/sign %s lost collision" % cell)
				else:
					_check(not _is_solid(tm, cell), "Parking bay %s is solid" % cell)
			elif source == 2 and atlas.y == 9:
				roof_details += 1
				_check(_is_solid(tm, cell), "Roof detail %s lost collision" % cell)
			elif source == 2 and atlas.y == 10:
				park_extras += 1
				if atlas.x in [0, 2, 3, 6, 7, 8]:
					_check(_is_solid(tm, cell), "Park extra %s lost collision" % cell)
				else:
					_check(not _is_solid(tm, cell), "Playground/court %s is solid" % cell)
			elif source == 2 and atlas.y == 11:
				cars += 1
				_check(_is_solid(tm, cell), "Car cell %s lost collision" % cell)
			elif source == 2 and atlas.y == 12:
				roadworks += 1
				_check(_is_solid(tm, cell), "Roadworks cell %s lost collision" % cell)
			else:
				_check(false, "Unexpected tile at %s: source %d atlas %s" % [cell, source, atlas])
			if source == 2 and atlas != Vector2i(0, 5) and atlas.y != 6 \
					and atlas not in [Vector2i(1, 10), Vector2i(4, 10)]:
				_check(data != null and str(data.get_custom_data("surface")) == "stone",
						"City cell %s lost surface=stone" % cell)
			if cell.x == rect.position.x or cell.y == rect.position.y \
					or cell.x == rect.end.x - 1 or cell.y == rect.end.y - 1:
				border_total += 1
				if atlas.y >= 1 or (atlas.y == 0 and atlas.x <= 5):
					border_building_or_road += 1
		# District fill must stay dense and varied, not a stretched arena.
		_check(road > 2200, "Too few road cells: %d" % road)
		_check(sidewalk > 1500, "Too few sidewalk cells: %d" % sidewalk)
		_check(plaza > 140, "Too few plaza cells: %d" % plaza)
		_check(grass > 200, "Too few park grass cells: %d" % grass)
		_check(building > 2000, "Too few building cells: %d" % building)
		_check(props > 150, "Too few street props: %d" % props)
		# Variety (owner feedback: square/monotonous city): shopfront
		# streets, marked parking, roof details, park features, cars.
		_check(shopfronts > 120, "Too few shopfronts: %d" % shopfronts)
		_check(parking > 100, "Too few parking cells: %d" % parking)
		_check(roof_details > 60, "Too few roof details: %d" % roof_details)
		_check(park_extras > 60, "Too few park extras: %d" % park_extras)
		_check(cars > 80, "Too few parked cars: %d" % cars)
		print("City variety: shopfronts=%d parking=%d roof=%d park=%d cars=%d road=%d building=%d"
				% [shopfronts, parking, roof_details, park_extras, cars, road, building])
		_check(roof_colours.size() == 4, "Expected 4 roof colours, got %d" % roof_colours.size())
		# Boundary: every border cell solid (buildings, roadworks,
		# fences), so no avenue leaves the city into the void.
		var border_solid := 0
		for cell in cells:
			if cell.x == rect.position.x or cell.y == rect.position.y \
					or cell.x == rect.end.x - 1 or cell.y == rect.end.y - 1:
				if _is_solid(tm, cell):
					border_solid += 1
		_check(border_solid == border_total,
				"Walkable border cells remain: %d/%d solid"
				% [border_solid, border_total])
		_check(roadworks > 80, "Roadworks boundary too thin: %d" % roadworks)

		# Object budget: one TileMapLayer + spawn/chests/portal/bushes/
		# zombies, no thousands of heavy nodes for the phone.
		var node_count := city.find_children("*", "", true, false).size() + 1
		_check(node_count < 260, "City node count too high for a phone: %d" % node_count)
		_check(city.get_child_count() == 67,
				"City children changed: %d" % city.get_child_count())

		# Every placed object stands on walkable ground reachable from spawn.
		var target_cells := {}
		for child in city.get_children():
			if child is Node2D and child.name != "TileMapLayer" \
					and child.name != "Backdrop" \
					and child.name != "BoundaryWalls":
				var node := child as Node2D
				var cell := tm.local_to_map(tm.to_local(node.global_position))
				target_cells[node.name] = cell
				_check(tm.get_cell_source_id(cell) != -1,
						"%s stands off the map at %s" % [node.name, cell])
				_check(not _is_solid(tm, cell),
						"%s stands inside a building/prop at %s" % [node.name, cell])
		_check(target_cells.size() == 64, "Expected 64 placed objects, got %d" % target_cells.size())
		var portal := city.get_node_or_null("PortalPair")
		_check(portal != null, "City PortalPair missing")
		if portal != null:
			for key in ["point_a", "point_b"]:
				var cell := tm.local_to_map(tm.to_local(portal.get(key)))
				target_cells["Portal " + key] = cell
				_check(not _is_solid(tm, cell),
						"Portal %s inside a building/prop at %s" % [key, cell])
			_check(portal.get("point_a").distance_to(portal.get("point_b")) > 2500.0,
					"Portal route should cross the districts")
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
			_check(seen.size() > 6000, "Walkable city too small: %d" % seen.size())
			for node_name in target_cells:
				_check(seen.has(target_cells[node_name]),
						"%s is unreachable from spawn (walled off)" % node_name)

	# Zone/drop scaling: Island (half-diag ~2365) keeps its old capped
	# 1400 radius, huge City gets a wide but capped
	# zone and a landing radius inside it.
	var game_script: GDScript = load("res://scripts/game.gd")
	_check(is_equal_approx(game_script.zone_start_radius_for(1080.0), 777.6),
			"small-map zone formula changed")
	_check(is_equal_approx(game_script.zone_start_radius_for(1950.0), 1400.0),
			"Island-scale zone must stay capped at 1400")
	var city_half_diag := Vector2(7200, 3400).length() * 0.5
	var city_zone: float = game_script.zone_start_radius_for(city_half_diag)
	_check(city_zone > 2000.0 and city_zone <= 2200.0,
			"City zone start wrong: %f" % city_zone)
	var city_drop: float = game_script.drop_radius_for(city_zone)
	_check(city_drop > 1500.0 and city_drop < city_zone - 300.0,
			"City drop radius wrong: %f" % city_drop)
	_check(is_equal_approx(game_script.drop_radius_for(1400.0), 1120.0),
			"Island drop radius must stay 1120")

	# Wave anchors: band selection must not pick a 3000 px anchor on
	# the huge map, nor pop in on top of the player.
	var anchors: Array = [Vector2(300, 0), Vector2(900, 0), Vector2(3000, 0)]
	_check(game_script.choose_wave_anchor(anchors, [Vector2.ZERO]) == Vector2(900, 0),
			"wave anchor should prefer the 650-1300 band")
	anchors = [Vector2(300, 0), Vector2(2000, 0), Vector2(3000, 0)]
	_check(game_script.choose_wave_anchor(anchors, [Vector2.ZERO]) == Vector2(2000, 0),
			"wave anchor should take nearest beyond the band")
	anchors = [Vector2(200, 0), Vector2(500, 0)]
	_check(game_script.choose_wave_anchor(anchors, [Vector2.ZERO]) == Vector2(500, 0),
			"wave anchor fallback should be farthest overall")

	city.queue_free()
	print("City map regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
