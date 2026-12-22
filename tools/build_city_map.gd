extends SceneTree
## Rebuilds the City map in scenes/maps/City.tscn.
## Run: godot --headless --path . --script res://tools/build_city_map.gd
##
## City is 144x68 tiles (7200x3400 px, ~11x the old 36x24 arena) so the
## map borders stay out of frame during the whole BR plane flight
## (zoom 0.38 shows ~4492x2021 px on a 2400x1080 phone, route +-880x+-300)
## and after landing anywhere inside the drop radius. Avenues run the
## full width/height and edge blocks are buildings cut off by the border,
## so the city reads as continuing past the playable area.
##
## Layout is deterministic: a grid of blocks between 2-tile avenues,
## each block filled by district (downtown / residential NW / industrial
## NE / park SW / commercial SE) with buildings, parks, plazas, alleys
## and street props (trees, parked cars, containers, fountains, stalls,
## hedges, crates — row 5 of the city atlas, solid cover tiles).
## Everything is tiles on one TileMapLayer; the only nodes are the
## spawn, 16 chest markers, one portal pair, 36 bushes and 10 zombie
## wave anchors, all placed on recorded walkable feature cells.
## Everything is source 2 (city atlas, tools/generate_city_tiles.py),
## park grass included: mixing atlas sources in one TileMapLayer breaks
## canvas batching (measured 515 draw calls from the plane vs 1).

const BOUNDS := Rect2i(-72, -34, 144, 68)
# Avenue pairs: left/top edge of each 2-tile avenue.
const V_AVENUES: Array[int] = [-62, -48, -34, -20, -6, 8, 22, 36, 50, 64]
const H_AVENUES: Array[int] = [-26, -18, -10, -2, 6, 14, 22]
const SRC_CITY := 2

# City atlas row 0: asphalt, asphalt variant, dash H, dash V,
# zebra vertical stripes, zebra horizontal stripes, sidewalk x2, plaza.
const T_ASPHALT := Vector2i(0, 0)
const T_ASPHALT_VAR := Vector2i(1, 0)
const T_DASH_H := Vector2i(2, 0)
const T_DASH_V := Vector2i(3, 0)
const T_ZEBRA_V := Vector2i(4, 0)
const T_ZEBRA_H := Vector2i(5, 0)
const T_SIDEWALK := Vector2i(6, 0)
const T_SIDEWALK_VAR := Vector2i(7, 0)
const T_PLAZA := Vector2i(8, 0)
# Row 5 props (solid cover).
const T_TREE_GRASS := Vector2i(0, 5)
const T_TREE_PLANTER := Vector2i(1, 5)
const T_CAR_H := Vector2i(2, 5)
const T_CAR_V := Vector2i(3, 5)
const T_CONTAINER := Vector2i(4, 5)
const T_FOUNTAIN := Vector2i(5, 5)
const T_STALL := Vector2i(6, 5)
const T_HEDGE := Vector2i(7, 5)
const T_CRATES := Vector2i(8, 5)

# Roof colour rows in the atlas: 1 terracotta, 2 teal, 3 slate, 4 mustard.
const DISTRICT_PALETTES := {
	"downtown": [1, 2, 3, 4],
	"residential": [1, 4, 2, 1],
	"industrial": [3, 2, 3, 3],
	"park": [2, 1, 4],
	"commercial": [4, 1, 4, 2],
	"edge": [3, 1, 2, 4],
}

var _feature_cells: Array[Vector2i] = []  # plaza/park centres (loot, anchors)
var _bush_cells: Array[Vector2i] = []  # park/plaza edges
var _reserved: Dictionary = {}  # cells props must not occupy


func _initialize() -> void:
	_run.call_deferred()


func _hash(cell: Vector2i) -> int:
	return posmod(cell.x * 31 + cell.y * 17 + cell.x * cell.y * 7, 9973)


func _block_hash(block: Rect2i, salt: int) -> int:
	return posmod(block.position.x * 131 + block.position.y * 57 + salt * 911, 9973)


func _segments(avenues: Array[int], lo: int, hi: int) -> Array:
	# [start, end) spans between avenue pairs, including partial edge spans.
	var spans: Array = []
	var start := lo
	for avenue in avenues:
		spans.append([start, avenue])
		start = avenue + 2
	spans.append([start, hi])
	return spans


func _district(block: Rect2i) -> String:
	var centre := block.get_center()
	if block.position.x <= BOUNDS.position.x or block.end.x >= BOUNDS.end.x \
			or block.position.y <= BOUNDS.position.y or block.end.y >= BOUNDS.end.y:
		if absi(centre.x) > 40 or absi(centre.y) > 20:
			return "edge"
	if absi(centre.x) <= 17 and absi(centre.y) <= 12:
		return "downtown"
	if centre.x < 0 and centre.y < 0:
		return "residential"
	if centre.x >= 0 and centre.y < 0:
		return "industrial"
	if centre.x < 0:
		return "park"
	return "commercial"


func _roof_colour(block: Rect2i, district: String, salt: int) -> int:
	var palette: Array = DISTRICT_PALETTES[district]
	return palette[_block_hash(block, salt) % palette.size()]


func _building_tile(cell: Vector2i, rect: Rect2i, colour_row: int) -> Vector2i:
	# Parapets only where the building actually ends; a roof cut off by
	# the map border gets no parapet, so the city looks endless.
	var edges := ""
	if cell.y == rect.position.y and rect.position.y > BOUNDS.position.y:
		edges += "N"
	if cell.y == rect.end.y - 1 and rect.end.y < BOUNDS.end.y:
		edges += "S"
	if cell.x == rect.position.x and rect.position.x > BOUNDS.position.x:
		edges += "W"
	if cell.x == rect.end.x - 1 and rect.end.x < BOUNDS.end.x:
		edges += "E"
	var col := 0
	match edges:
		"N": col = 1
		"S": col = 2
		"W": col = 3
		"E": col = 4
		"NW": col = 5
		"NE": col = 6
		"SW": col = 7
		"SE": col = 8
	return Vector2i(col, colour_row)


func _fill(tm: TileMapLayer, rect: Rect2i, tile: Vector2i, source := SRC_CITY) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			tm.set_cell(Vector2i(x, y), source, tile)


func _fill_sidewalk(tm: TileMapLayer, rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var tile := T_SIDEWALK if posmod(x + y, 2) == 0 else T_SIDEWALK_VAR
			tm.set_cell(Vector2i(x, y), SRC_CITY, tile)


func _paint_building(tm: TileMapLayer, rect: Rect2i, colour_row: int) -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			tm.set_cell(cell, SRC_CITY, _building_tile(cell, rect, colour_row))


func _paint_park(tm: TileMapLayer, rect: Rect2i, block: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var variant := 7 if _hash(cell) % 13 == 0 else _hash(cell) % 7
			tm.set_cell(cell, SRC_CITY, Vector2i(variant, 6))
	# Paved cross paths; trees off-path, bushes near the corners.
	var mid := rect.get_center()
	_fill_sidewalk(tm, Rect2i(rect.position.x, mid.y, rect.size.x, 1))
	_fill_sidewalk(tm, Rect2i(mid.x, rect.position.y, 1, rect.size.y))
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if x == mid.x or y == mid.y or _reserved.has(cell):
				continue
			if _hash(cell + Vector2i(7, 3)) % 5 == 0:
				tm.set_cell(cell, SRC_CITY, T_TREE_GRASS)
	_feature_cells.append(mid)
	_bush_cells.append(Vector2i(rect.position.x, rect.position.y))
	_bush_cells.append(Vector2i(rect.end.x - 1, rect.end.y - 1))
	_bush_cells.append(Vector2i(rect.end.x - 1, rect.position.y))
	_bush_cells.append(Vector2i(rect.position.x, rect.end.y - 1))


func _paint_plaza(tm: TileMapLayer, rect: Rect2i, block: Rect2i, grand := false) -> void:
	_fill(tm, rect, T_PLAZA)
	var mid := rect.get_center()
	if rect.size.x >= 5 and rect.size.y >= 4 and not _reserved.has(mid):
		tm.set_cell(mid, SRC_CITY, T_FOUNTAIN)
	# Market stalls and hedges dress the edges, centre stays fightable.
	var corners := [rect.position, Vector2i(rect.end.x - 1, rect.position.y),
			Vector2i(rect.position.x, rect.end.y - 1), rect.end - Vector2i.ONE]
	for i in corners.size():
		var cell: Vector2i = corners[i]
		if _reserved.has(cell):
			continue
		var roll := _block_hash(block, 40 + i) % 3
		if grand or roll == 0:
			tm.set_cell(cell, SRC_CITY, T_STALL if i % 2 == 0 else T_HEDGE)
		elif roll == 1:
			tm.set_cell(cell, SRC_CITY, T_TREE_PLANTER)
	_feature_cells.append(Vector2i(mid.x, rect.position.y))
	_feature_cells.append(Vector2i(mid.x, rect.end.y - 1))
	_bush_cells.append(Vector2i(rect.position.x, mid.y))
	_bush_cells.append(Vector2i(rect.end.x - 1, mid.y))


func _paint_block(tm: TileMapLayer, block: Rect2i) -> void:
	_fill_sidewalk(tm, block)
	var district := _district(block)
	# Interior: one sidewalk tile of margin, except flush to the map
	# border where edge buildings run off the edge of the world.
	var inner := block
	if block.position.x > BOUNDS.position.x:
		inner.position.x += 1
		inner.size.x -= 1
	if block.end.x < BOUNDS.end.x:
		inner.size.x -= 1
	if block.position.y > BOUNDS.position.y:
		inner.position.y += 1
		inner.size.y -= 1
	if block.end.y < BOUNDS.end.y:
		inner.size.y -= 1
	if inner.size.x <= 0 or inner.size.y <= 0:
		return

	# The grand central plaza holds the player spawn.
	if block.position == Vector2i(-4, 0):
		_paint_plaza(tm, inner, block, true)
		return

	var roll := _block_hash(block, 1) % 100
	# Edge blocks never become parks/plazas: the border must read as
	# buildings and avenues running off the edge of the world.
	var park_chance: int = {"downtown": 8, "residential": 26, "industrial": 5,
			"park": 50, "commercial": 12, "edge": 0}[district]
	var plaza_chance: int = {"downtown": 20, "residential": 10, "industrial": 8,
			"park": 16, "commercial": 26, "edge": 0}[district]
	if roll < park_chance:
		_paint_park(tm, inner, block)
		return
	if roll < park_chance + plaza_chance:
		_paint_plaza(tm, inner, block)
		return

	var colour := _roof_colour(block, district, 2)
	var pattern := _block_hash(block, 3) % 4
	if district in ["industrial", "edge"] or inner.size.x < 7 or inner.size.y < 4:
		pattern = 0  # edge: one building flush to the border, no alley gaps
	if pattern == 2 and inner.size.y < 6:
		pattern = 1  # quad buildings need height or they read as strips
	match pattern:
		0:  # One big building; yard props on the sidewalk corners.
			_paint_building(tm, inner, colour)
			var yard := [block.position, Vector2i(block.end.x - 1, block.position.y),
					Vector2i(block.position.x, block.end.y - 1), block.end - Vector2i.ONE]
			for i in yard.size():
				var cell: Vector2i = yard[i]
				if BOUNDS.has_point(cell) and not _reserved.has(cell) \
						and _block_hash(block, 50 + i) % 2 == 0:
					var prop := T_CONTAINER if district == "industrial" \
							else (T_CRATES if i % 2 == 0 else T_TREE_PLANTER)
					tm.set_cell(cell, SRC_CITY, prop)
		1:  # Two buildings split by a 2-tile alley.
			var alley_x := inner.position.x + inner.size.x / 2 - 1
			_paint_building(tm, Rect2i(inner.position,
					Vector2i(alley_x - inner.position.x, inner.size.y)), colour)
			_paint_building(tm, Rect2i(Vector2i(alley_x + 2, inner.position.y),
					Vector2i(inner.end.x - alley_x - 2, inner.size.y)),
					_roof_colour(block, district, 4))
			var crate_cell := Vector2i(alley_x, inner.position.y)
			if not _reserved.has(crate_cell) and _block_hash(block, 60) % 2 == 0:
				tm.set_cell(crate_cell, SRC_CITY, T_CRATES)
		2:  # Four small buildings around a cross alley (residential).
			var mid_x := inner.position.x + inner.size.x / 2
			var mid_y := inner.position.y + inner.size.y / 2
			var quads := [
				Rect2i(inner.position, Vector2i(mid_x - 1 - inner.position.x,
						mid_y - 1 - inner.position.y)),
				Rect2i(Vector2i(mid_x + 1, inner.position.y),
						Vector2i(inner.end.x - mid_x - 1, mid_y - 1 - inner.position.y)),
				Rect2i(Vector2i(inner.position.x, mid_y + 1),
						Vector2i(mid_x - 1 - inner.position.x, inner.end.y - mid_y - 1)),
				Rect2i(Vector2i(mid_x + 1, mid_y + 1),
						Vector2i(inner.end.x - mid_x - 1, inner.end.y - mid_y - 1)),
			]
			for i in quads.size():
				_paint_building(tm, quads[i], _roof_colour(block, district, 10 + i))
			_feature_cells.append(Vector2i(mid_x, mid_y))
		3:  # Building beside a pocket park / plaza.
			var split := inner.position.x + inner.size.x * 3 / 5
			_paint_building(tm, Rect2i(inner.position,
					Vector2i(split - inner.position.x, inner.size.y)), colour)
			var side := Rect2i(Vector2i(split + 1, inner.position.y),
					Vector2i(inner.end.x - split - 1, inner.size.y))
			if district == "commercial":
				_paint_plaza(tm, side, block)
			else:
				_paint_park(tm, side, block)


func _paint_avenues(tm: TileMapLayer) -> void:
	var h_roads: Array[int] = []
	for avenue in H_AVENUES:
		h_roads.append(avenue)
		h_roads.append(avenue + 1)
	var v_roads: Array[int] = []
	for avenue in V_AVENUES:
		v_roads.append(avenue)
		v_roads.append(avenue + 1)
	for y in h_roads:
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if x in v_roads:
				tm.set_cell(cell, SRC_CITY, T_ASPHALT)
			elif (x + 1) in v_roads or (x - 1) in v_roads:
				tm.set_cell(cell, SRC_CITY, T_ZEBRA_H)
			elif posmod(y, 2) == 0 and x % 2 == 0:
				tm.set_cell(cell, SRC_CITY, T_DASH_H)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
	for x in v_roads:
		for y in range(BOUNDS.position.y, BOUNDS.end.y):
			if y in h_roads:
				continue
			var cell := Vector2i(x, y)
			if (y + 1) in h_roads or (y - 1) in h_roads:
				tm.set_cell(cell, SRC_CITY, T_ZEBRA_V)
			elif posmod(x, 2) == 0 and y % 2 == 0:
				tm.set_cell(cell, SRC_CITY, T_DASH_V)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
	# Parked cars in the outer lane, mid-block: street cover that never
	# blocks an avenue (the other lane stays open) or a zebra crossing.
	for avenue in H_AVENUES:
		for span in _segments(V_AVENUES, BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i((span[0] + span[1]) / 2, avenue + 1)
			if _hash(cell + Vector2i(11, 0)) % 2 == 0 and not _reserved.has(cell):
				tm.set_cell(cell, SRC_CITY, T_CAR_H)
	for avenue in V_AVENUES:
		for span in _segments(H_AVENUES, BOUNDS.position.y, BOUNDS.end.y):
			var cell := Vector2i(avenue, (span[0] + span[1]) / 2)
			if _hash(cell + Vector2i(0, 13)) % 2 == 0 and not _reserved.has(cell):
				tm.set_cell(cell, SRC_CITY, T_CAR_V)


func _spread_pick(candidates: Array[Vector2i], count: int,
		seed_cell: Vector2i, min_seed_dist: int) -> Array[Vector2i]:
	# Greedy max-min distance spread so loot/bushes/anchors cover every
	# district instead of clustering downtown.
	var picked: Array[Vector2i] = []
	var pool: Array[Vector2i] = []
	for cell in candidates:
		if cell.distance_squared_to(seed_cell) >= min_seed_dist * min_seed_dist \
				and not pool.has(cell):
			pool.append(cell)
	while picked.size() < count and not pool.is_empty():
		var best := pool[0]
		var best_score := -1
		for cell in pool:
			var score := cell.distance_squared_to(seed_cell)
			for other in picked:
				score = mini(score, cell.distance_squared_to(other))
			if score > best_score:
				best_score = score
				best = cell
		picked.append(best)
		pool.erase(best)
	return picked


func _cell_centre(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 50 + 25, cell.y * 50 + 25)


func _placements() -> Dictionary:
	var spawn_cell := Vector2i(1, 2)  # grand plaza, clear of the fountain
	var chests := _spread_pick(_feature_cells, 16, spawn_cell, 4)
	var bushes := _spread_pick(_bush_cells, 36, spawn_cell, 3)
	var zombies := _spread_pick(_feature_cells, 10, spawn_cell, 14)
	var target_a := Vector2i(-40, -16)
	var target_b := Vector2i(40, 16)
	var portal_a := target_a
	var portal_b := target_b
	var best_a := 1 << 30
	var best_b := 1 << 30
	for cell in _feature_cells:
		if cell.distance_squared_to(target_a) < best_a:
			best_a = cell.distance_squared_to(target_a)
			portal_a = cell
		if cell.distance_squared_to(target_b) < best_b:
			best_b = cell.distance_squared_to(target_b)
			portal_b = cell
	return {"spawn": spawn_cell, "chests": chests, "bushes": bushes,
			"zombies": zombies, "portal_a": portal_a, "portal_b": portal_b}


func _save_scene_text(tm: TileMapLayer, places: Dictionary) -> Error:
	# Graft tile_map_data and regenerate the object nodes from the
	# placement table. Packing the instantiated scene would flatten every
	# instanced zombie/bush/portal child into City.tscn and break
	# instance inheritance; the header/ext_resources stay as authored.
	var path := "res://scenes/maps/City.tscn"
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return ERR_CANT_OPEN
	var out: Array[String] = []
	for line in text.split("\n"):
		if line.begins_with("[node name=\"PlayerSpawn\""):
			break
		if line.begins_with("tile_map_data =") \
				or line.begins_with("rendering_quadrant_size ="):
			continue
		out.append(line)
		if line.begins_with("[node name=\"TileMapLayer\""):
			out.append("tile_map_data = PackedByteArray(\"%s\")"
					% Marshalls.raw_to_base64(tm.tile_map_data))
			# Big quadrants: from the plane ~90x40 tiles are visible and
			# default 16-tile quadrants cost hundreds of draw calls.
			out.append("rendering_quadrant_size = 64")
	while not out.is_empty() and out[out.size() - 1].strip_edges().is_empty():
		out.pop_back()

	var spawn: Vector2 = _cell_centre(places["spawn"])
	out.append("")
	out.append("[node name=\"PlayerSpawn\" parent=\".\" instance=ExtResource(\"2\")]")
	out.append("position = Vector2(%d, %d)" % [int(spawn.x), int(spawn.y)])
	var chests: Array = places["chests"]
	for i in chests.size():
		var pos := _cell_centre(chests[i])
		out.append("")
		out.append("[node name=\"ChestSpawn%02d\" type=\"Marker2D\" parent=\".\" groups=[\"chest_spawn\"]]" % (i + 1))
		out.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
	var portal_a := _cell_centre(places["portal_a"])
	var portal_b := _cell_centre(places["portal_b"])
	out.append("")
	out.append("; Northwest to southeast route across the districts.")
	out.append("[node name=\"PortalPair\" parent=\".\" instance=ExtResource(\"5_portals\")]")
	out.append("point_a = Vector2(%d, %d)" % [int(portal_a.x), int(portal_a.y)])
	out.append("point_b = Vector2(%d, %d)" % [int(portal_b.x), int(portal_b.y)])
	var bushes: Array = places["bushes"]
	for i in bushes.size():
		var pos := _cell_centre(bushes[i])
		out.append("")
		out.append("[node name=\"Bush%02d\" parent=\".\" instance=ExtResource(\"4_bush\")]" % (i + 1))
		out.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
		# City bushes sit in parks/plazas: 0.7 keeps the canopy from
		# swallowing a whole block (stealth radius scales with it).
		out.append("scale = Vector2(0.7, 0.7)")
	var zombies: Array = places["zombies"]
	for i in zombies.size():
		var pos := _cell_centre(zombies[i])
		out.append("")
		out.append("[node name=\"Zombie%02d\" parent=\".\" instance=ExtResource(\"3_zombie\")]" % (i + 1))
		out.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
	out.append("")

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(out))
	return OK


func _run() -> void:
	var scene := load("res://scenes/maps/City.tscn") as PackedScene
	if scene == null:
		push_error("City scene failed to load")
		quit(1)
		return
	var city := scene.instantiate()
	root.add_child(city)
	var tm := city.get_node_or_null("TileMapLayer") as TileMapLayer
	if tm == null or tm.tile_set == null or tm.tile_set.get_source(SRC_CITY) == null:
		push_error("City TileMapLayer or city TileSet source missing")
		quit(1)
		return
	_reserved[Vector2i(1, 2)] = true  # spawn cell: no fountain/prop on it
	tm.clear()
	_fill_sidewalk(tm, BOUNDS)
	for y_span in _segments(H_AVENUES, BOUNDS.position.y, BOUNDS.end.y):
		for x_span in _segments(V_AVENUES, BOUNDS.position.x, BOUNDS.end.x):
			var block := Rect2i(x_span[0], y_span[0],
					x_span[1] - x_span[0], y_span[1] - y_span[0])
			_paint_block(tm, block)
	_paint_avenues(tm)
	# Props may have landed on recorded feature/bush cells (a tree in a
	# park corner); only walkable cells may hold objects.
	var walkable := func(cell: Vector2i) -> bool:
		var data := tm.get_cell_tile_data(cell)
		return data != null and data.get_collision_polygons_count(0) == 0
	_feature_cells = _feature_cells.filter(walkable)
	_bush_cells = _bush_cells.filter(walkable)
	var places := _placements()
	var err := _save_scene_text(tm, places)
	if err != OK:
		push_error("Saving City failed: %d" % err)
		quit(1)
		return
	print("City rebuilt: %d cells, %d chests, %d bushes, %d zombie anchors"
			% [tm.get_used_cells().size(), places["chests"].size(),
			places["bushes"].size(), places["zombies"].size()])
	quit(0)
