extends SceneTree
## Rebuilds the City map ground in scenes/maps/City.tscn.
## Run: godot --headless --path . --script res://tools/build_city_map.gd
## Layout: 36x24 tiles (1800x1200 px). Avenues with lane dashes and zebra
## crossings, sidewalk blocks, solid parapet-roof buildings (cover), two
## grass parks and a central plaza. Existing spawns, chests, portals,
## bushes and zombies stay on walkable ground (see city_map_test.gd).
## Tile sources: 1 = animated grass, 2 = city atlas (tools/generate_city_tiles.py).

const BOUNDS := Rect2i(-18, -12, 36, 24)
const H_ROADS: Array[int] = [-8, -7, -1, 0, 7, 8]
const V_ROADS: Array[int] = [-13, -12, 2, 3, 11, 12]
const SRC_GRASS := 1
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


func _initialize() -> void:
	_run.call_deferred()


func _hash(cell: Vector2i) -> int:
	return posmod(cell.x * 31 + cell.y * 17 + cell.x * cell.y * 7, 997)


func _buildings() -> Array:
	# [rect, roof colour row in the city atlas: 1 terracotta, 2 teal,
	#  3 slate, 4 mustard]. Edge buildings run off the map border so the
	# city feels bigger than the arena.
	return [
		[Rect2i(-18, -12, 4, 3), 3], [Rect2i(-10, -12, 11, 3), 1],
		[Rect2i(5, -12, 5, 3), 2], [Rect2i(14, -12, 4, 3), 4],
		[Rect2i(-17, -5, 3, 3), 4], [Rect2i(-10, -5, 6, 3), 1],
		[Rect2i(-3, -5, 4, 3), 2], [Rect2i(14, -5, 3, 3), 3],
		[Rect2i(-17, 2, 3, 4), 2], [Rect2i(-4, 2, 5, 4), 4],
		[Rect2i(5, 2, 5, 2), 1], [Rect2i(14, 2, 3, 4), 3],
		[Rect2i(-18, 10, 4, 2), 2], [Rect2i(-10, 10, 11, 2), 3],
		[Rect2i(5, 10, 5, 2), 4], [Rect2i(14, 10, 4, 2), 1],
	]


func _parks() -> Array[Rect2i]:
	return [Rect2i(5, -5, 5, 3), Rect2i(-10, 2, 5, 4)]


func _plazas() -> Array[Rect2i]:
	# Central pedestrian square (centre chest), south-east plaza (portal),
	# and the alley between the two north-west buildings.
	return [Rect2i(-1, -1, 3, 2), Rect2i(4, 4, 7, 2), Rect2i(-4, -6, 1, 5)]


func _building_tile(cell: Vector2i, rect: Rect2i, colour_row: int) -> Vector2i:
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


func _paint(tm: TileMapLayer) -> void:
	tm.clear()
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			var tile := T_SIDEWALK if posmod(x + y, 2) == 0 else T_SIDEWALK_VAR
			tm.set_cell(cell, SRC_CITY, tile)
	for park in _parks():
		for y in range(park.position.y, park.end.y):
			for x in range(park.position.x, park.end.x):
				var cell := Vector2i(x, y)
				var variant := 7 if _hash(cell) % 13 == 0 else _hash(cell) % 7
				tm.set_cell(cell, SRC_GRASS, Vector2i(0, variant))
	# A paved path through each park.
	for x in range(5, 10):
		tm.set_cell(Vector2i(x, -4), SRC_CITY, T_SIDEWALK)
	for y in range(2, 6):
		tm.set_cell(Vector2i(-8, y), SRC_CITY, T_SIDEWALK)
	for y in H_ROADS:
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if x in V_ROADS:
				tm.set_cell(cell, SRC_CITY, T_ASPHALT)
			elif (x + 1) in V_ROADS or (x - 1) in V_ROADS:
				tm.set_cell(cell, SRC_CITY, T_ZEBRA_H)
			elif y in [-7, 0, 8]:
				tm.set_cell(cell, SRC_CITY, T_DASH_H)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
	for x in V_ROADS:
		for y in range(BOUNDS.position.y, BOUNDS.end.y):
			if y in H_ROADS:
				continue
			var cell := Vector2i(x, y)
			if (y + 1) in H_ROADS or (y - 1) in H_ROADS:
				tm.set_cell(cell, SRC_CITY, T_ZEBRA_V)
			elif x in [-12, 3, 12]:
				tm.set_cell(cell, SRC_CITY, T_DASH_V)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
	for plaza in _plazas():
		for y in range(plaza.position.y, plaza.end.y):
			for x in range(plaza.position.x, plaza.end.x):
				tm.set_cell(Vector2i(x, y), SRC_CITY, T_PLAZA)
	for entry in _buildings():
		var rect: Rect2i = entry[0]
		var colour_row: int = entry[1]
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				tm.set_cell(cell, SRC_CITY, _building_tile(cell, rect, colour_row))


func _save_scene_text(tm: TileMapLayer) -> Error:
	# Graft only tile_map_data (and any missing bush nodes) into the scene
	# text. Packing the instantiated scene would flatten every instanced
	# zombie/bush/portal child into City.tscn and break instance inheritance.
	var path := "res://scenes/maps/City.tscn"
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return ERR_CANT_OPEN
	var lines := text.split("\n")
	var out: Array[String] = []
	var inserted := false
	for line in lines:
		if line.begins_with("tile_map_data ="):
			continue
		out.append(line)
		if not inserted and line.begins_with("[node name=\"TileMapLayer\""):
			out.append("tile_map_data = PackedByteArray(\"%s\")"
					% Marshalls.raw_to_base64(tm.tile_map_data))
			inserted = true
	if not inserted:
		return ERR_INVALID_DATA
	text = "\n".join(out)
	var spots := {
		"BushParkNE": Vector2(475, -225),
		"BushParkSW": Vector2(275, -125),
	}
	for bush_name in spots:
		if not text.contains("[node name=\"%s\"" % bush_name):
			var pos: Vector2 = spots[bush_name]
			text += "\n[node name=\"%s\" parent=\".\" instance=ExtResource(\"4_bush\")]\n" % bush_name
			text += "position = Vector2(%d, %d)\n" % [int(pos.x), int(pos.y)]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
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
	_paint(tm)
	var err := _save_scene_text(tm)
	if err != OK:
		push_error("Saving City failed: %d" % err)
		quit(1)
		return
	print("City rebuilt: %d cells" % tm.get_used_cells().size())
	quit(0)
