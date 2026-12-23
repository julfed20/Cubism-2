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
## Layout is deterministic but deliberately irregular (owner feedback:
## the first huge city read as a monotonous square grid): avenues have
## uneven spacing and widths (2-3 tiles), a stepped diagonal boulevard
## with a planted median cuts SW->NE, a ring road with stepped corners
## circles downtown, a roundabout and two closed avenue segments make
## T-junctions. Blocks vary in size and fill by district (downtown /
## old-town residential NW / industrial NE / park SW / commercial SE):
## L/U/stepped/courtyard buildings, shopfront strips with signs and
## awnings, a mall with glass entrance, parking lots with bay markings
## and cars, parks with winding paths, ponds, playgrounds and courts,
## roof details (AC, solar, skylights, antennas, helipads).
## Everything is tiles on one TileMapLayer; the only nodes are the
## spawn, 16 chest markers, one portal pair, 36 bushes and 10 zombie
## wave anchors, all placed on recorded walkable feature cells.
## Everything is source 2 (city atlas, tools/generate_city_tiles.py),
## park grass included: mixing atlas sources in one TileMapLayer breaks
## canvas batching (measured 515 draw calls from the plane vs 1).
##
## Map boundary (owner feedback 2026-12-23): avenues used to run off
## the edge into the void and the hero could leave the city. Every
## border cell is now solid: avenue exits end in roadworks (striped
## barriers, cones on dug asphalt, road-closed signs, concrete
## blocks, mesh fences, an excavator, pipe stacks, containers), with
## a second, patchier roadworks ring one tile in so the closure has
## depth and varies by side. Invisible walls just outside the rect
## are the safety net. A separate Backdrop TileMapLayer (collision
## off, painted first) continues the city 36 tiles past the rect:
## avenues run on past the roadworks into more blocks, roofs,
## parking lots and parks, so standing at the boundary the camera
## sees more city, never the grey void.

const BOUNDS := Rect2i(-72, -34, 144, 68)
# Avenues as [left/top edge, width]: uneven spacing and widths break
# the square grid; the pair around the centre (-6/8, -2/6) frames the
# grand plaza block that holds the spawn.
const V_AVENUES: Array = [[-63, 2], [-48, 3], [-34, 2], [-22, 2],
		[-14, 3], [-6, 2], [8, 2], [20, 3], [34, 2], [47, 3], [60, 2]]
const H_AVENUES: Array = [[-27, 2], [-18, 3], [-8, 2], [-2, 2],
		[6, 2], [14, 3], [23, 2]]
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
# Row 12 roadworks (boundary), all solid.
const T_BARRIER_H := Vector2i(0, 12)
const T_BARRIER_V := Vector2i(1, 12)
const T_CONES := Vector2i(2, 12)
const T_CLOSED_SIGN := Vector2i(3, 12)
const T_CONCRETE := Vector2i(4, 12)
const T_MESH_H := Vector2i(5, 12)
const T_MESH_V := Vector2i(6, 12)
const T_EXCAVATOR := Vector2i(7, 12)
const T_PIPES := Vector2i(8, 12)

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


func _segments(avenues: Array, lo: int, hi: int) -> Array:
	# [start, end) spans between avenue pairs, including partial edge spans.
	var spans: Array = []
	var start := lo
	for avenue in avenues:
		spans.append([start, avenue[0]])
		start = avenue[0] + avenue[1]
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


func _paint_building(tm: TileMapLayer, rect: Rect2i, colour_row: int,
		district := "") -> void:
	if rect.size.x <= 0 or rect.size.y <= 0:
		return
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			tm.set_cell(cell, SRC_CITY, _building_tile(cell, rect, colour_row))
	# Roof details on interior cells: AC, vents, solar, skylights,
	# antennas, hatches, pipes, tanks, rare helipad on big roofs.
	if rect.size.x >= 4 and rect.size.y >= 3:
		for y in range(rect.position.y + 1, rect.end.y - 1):
			for x in range(rect.position.x + 1, rect.end.x - 1):
				var cell := Vector2i(x, y)
				var roll := _hash(cell + Vector2i(31, 7)) % 11
				if roll == 0:
					tm.set_cell(cell, SRC_CITY,
							Vector2i(_hash(cell) % 8, 9))
				elif roll == 1 and rect.size.x * rect.size.y > 90:
					tm.set_cell(cell, SRC_CITY, Vector2i(8, 9))
	# Shopfront strip on the street-facing south edge: signs, awnings,
	# glass and doors instead of a plain parapet.
	if district in ["commercial", "downtown", "residential", "industrial"] and rect.end.y < BOUNDS.end.y \
			and rect.size.x >= 4:
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, rect.end.y - 1)
			tm.set_cell(cell, SRC_CITY,
					Vector2i(_hash(cell + Vector2i(3, 19)) % 8, 7))
			if district in ["commercial", "downtown"] and rect.size.y >= 4:
				var north := Vector2i(x, rect.position.y)
				tm.set_cell(north, SRC_CITY,
						Vector2i(_hash(north + Vector2i(7, 3)) % 8, 7))


func _paint_parking(tm: TileMapLayer, rect: Rect2i, block: Rect2i) -> void:
	# Parking lot: marked bays, parked cars, islands, P sign, arrows.
	_fill(tm, rect, T_ASPHALT)
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if _hash(cell) % 9 == 0:
				tm.set_cell(cell, SRC_CITY, Vector2i(8, 8))  # oil stain
	var bay_rows: Array[int] = []
	var y := rect.position.y
	while y < rect.end.y:
		bay_rows.append(y)
		y += 2  # bay row + driving aisle
	for row_y in bay_rows:
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, row_y)
			if _reserved.has(cell):
				continue
			var roll := _hash(cell + Vector2i(13, 5)) % 10
			if roll < 5:
				tm.set_cell(cell, SRC_CITY,
						Vector2i([0, 2, 4, 6, 7][_hash(cell) % 5], 11))
			elif roll == 4:
				tm.set_cell(cell, SRC_CITY, Vector2i(4, 8))  # island
			elif roll == 5:
				tm.set_cell(cell, SRC_CITY, Vector2i(3, 8))  # disabled bay
			else:
				tm.set_cell(cell, SRC_CITY, Vector2i(0, 8))  # bay lines
		for x in range(rect.position.x, rect.end.x):
			var aisle := Vector2i(x, row_y + 1)
			if aisle.y < rect.end.y and _hash(aisle + Vector2i(1, 23)) % 7 == 0 \
					and not _reserved.has(aisle):
				tm.set_cell(aisle, SRC_CITY, Vector2i(2, 8))  # arrow
	if not _reserved.has(rect.position):
		tm.set_cell(rect.position, SRC_CITY, Vector2i(7, 8))  # P sign
	_feature_cells.append(rect.get_center())
	_bush_cells.append(Vector2i(rect.end.x - 1, rect.end.y - 1))


func _paint_park(tm: TileMapLayer, rect: Rect2i, block: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var variant := 7 if _hash(cell) % 13 == 0 else _hash(cell) % 7
			tm.set_cell(cell, SRC_CITY, Vector2i(variant, 6))
	# Winding path instead of a straight cross: the column drifts by a
	# deterministic wave, with a branch to one corner.
	var mid := rect.get_center()
	var phase := _block_hash(block, 71) % 6
	for y in range(rect.position.y, rect.end.y):
		var drift := int(round(sin(float(y - rect.position.y + phase) * 0.55)
				* float(maxi(1, rect.size.x / 5))))
		var px := clampi(mid.x + drift, rect.position.x, rect.end.x - 1)
		tm.set_cell(Vector2i(px, y), SRC_CITY, T_SIDEWALK)
	for x in range(rect.position.x, mid.x):
		var py := clampi(mid.y + int(round(sin(float(x + phase) * 0.5) * 1.5)),
				rect.position.y, rect.end.y - 1)
		tm.set_cell(Vector2i(x, py), SRC_CITY, T_SIDEWALK)
	# Park features by block roll: pond, playground, court, gazebo,
	# flowerbeds; benches and lamps along the path.
	var feature := _block_hash(block, 72) % 5
	var spots := [Vector2i(rect.position.x + 1, rect.position.y + 1),
			Vector2i(rect.end.x - 2, rect.position.y + 1),
			Vector2i(rect.position.x + 1, rect.end.y - 2),
			Vector2i(rect.end.x - 2, rect.end.y - 2)]
	for i in spots.size():
		var cell: Vector2i = spots[i]
		if _reserved.has(cell):
			continue
		match (feature + i) % 5:
			0: tm.set_cell(cell, SRC_CITY, Vector2i(0, 10))  # pond
			1: tm.set_cell(cell, SRC_CITY, Vector2i(4, 10))  # playground
			2: tm.set_cell(cell, SRC_CITY, Vector2i(5, 10))  # sports court
			3: tm.set_cell(cell, SRC_CITY, Vector2i(6, 10))  # gazebo
			4: tm.set_cell(cell, SRC_CITY, Vector2i(1, 10))  # flowerbed
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if _reserved.has(cell):
				continue
			var atlas := tm.get_cell_atlas_coords(cell)
			if atlas.y != 6:
				continue  # path/feature already painted
			var roll := _hash(cell + Vector2i(7, 3)) % 11
			if roll == 0 or roll == 1:
				tm.set_cell(cell, SRC_CITY, T_TREE_GRASS)
			elif roll == 2:
				tm.set_cell(cell, SRC_CITY, Vector2i(3, 10))  # lamp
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
		else:
			tm.set_cell(cell, SRC_CITY,
					Vector2i([2, 3, 7, 8][_block_hash(block, 44 + i) % 4], 10))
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

	# Parking lots and the mall: open asphalt with marked bays instead
	# of another roof, mostly where cars belong.
	var parking_chance: int = {"downtown": 18, "residential": 20,
			"industrial": 30, "park": 8, "commercial": 45, "edge": 0}[district]
	if roll < park_chance + plaza_chance + parking_chance \
			and inner.size.x >= 5 and inner.size.y >= 3:
		if district == "commercial" and inner.size.y >= 5 \
				and _block_hash(block, 80) % 2 == 0:
			# Mall: big store on top, glass entrance strip, parking in
			# front, billboard at the corner.
			var split_y := inner.position.y + inner.size.y * 3 / 5
			var mall := Rect2i(inner.position,
					Vector2i(inner.size.x, split_y - inner.position.y))
			_paint_building(tm, mall, _roof_colour(block, district, 81), district)
			for x in range(mall.position.x, mall.end.x):
				tm.set_cell(Vector2i(x, mall.end.y - 1), SRC_CITY, Vector2i(8, 7))
			_paint_parking(tm, Rect2i(Vector2i(inner.position.x, split_y),
					Vector2i(inner.size.x, inner.end.y - split_y)), block)
			var sign := Vector2i(inner.end.x - 1, split_y)
			if not _reserved.has(sign):
				tm.set_cell(sign, SRC_CITY, Vector2i(7, 10))  # billboard
		else:
			_paint_parking(tm, inner, block)
		return

	var colour := _roof_colour(block, district, 2)
	var pattern := _block_hash(block, 3) % 7
	if district == "edge" or inner.size.x < 7 or inner.size.y < 4:
		pattern = 0  # edge: one building flush to the border, no alley gaps
	if pattern == 2 and inner.size.y < 6:
		pattern = 1  # quad buildings need height or they read as strips
	if pattern in [4, 5, 6] and (inner.size.x < 9 or inner.size.y < 6):
		pattern = 1
	match pattern:
		0:  # One big building; yard props on the sidewalk corners.
			_paint_building(tm, inner, colour, district)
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
					Vector2i(alley_x - inner.position.x, inner.size.y)), colour, district)
			_paint_building(tm, Rect2i(Vector2i(alley_x + 2, inner.position.y),
					Vector2i(inner.end.x - alley_x - 2, inner.size.y)),
					_roof_colour(block, district, 4), district)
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
				_paint_building(tm, quads[i], _roof_colour(block, district, 10 + i), district)
			_feature_cells.append(Vector2i(mid_x, mid_y))
		3:  # Building beside a pocket park / plaza.
			var split := inner.position.x + inner.size.x * 3 / 5
			_paint_building(tm, Rect2i(inner.position,
					Vector2i(split - inner.position.x, inner.size.y)), colour, district)
			var side := Rect2i(Vector2i(split + 1, inner.position.y),
					Vector2i(inner.end.x - split - 1, inner.size.y))
			if district == "commercial":
				_paint_plaza(tm, side, block)
			else:
				_paint_park(tm, side, block)
		4:  # L-shaped building; the notch is a yard park or parking.
			var wing_x := inner.position.x + inner.size.x * 3 / 5
			var wing_y := inner.position.y + inner.size.y * 3 / 5
			_paint_building(tm, Rect2i(inner.position,
					Vector2i(wing_x - inner.position.x, inner.size.y)), colour, district)
			_paint_building(tm, Rect2i(Vector2i(wing_x, wing_y),
					Vector2i(inner.end.x - wing_x, inner.end.y - wing_y)),
					_roof_colour(block, district, 4), district)
			var notch := Rect2i(Vector2i(wing_x + 1, inner.position.y),
					Vector2i(inner.end.x - wing_x - 1, wing_y - inner.position.y - 1))
			if notch.size.x >= 3 and notch.size.y >= 3:
				if district in ["commercial", "industrial"]:
					_paint_parking(tm, notch, block)
				else:
					_paint_park(tm, notch, block)
		5:  # U / courtyard building: roof ring, green courtyard, entrance.
			_paint_building(tm, inner, colour, district)
			var court := Rect2i(inner.position + Vector2i(2, 2),
					inner.size - Vector2i(4, 4))
			_paint_park(tm, court, block)
			var gate_x := inner.get_center().x
			for y in range(court.end.y, inner.end.y):
				tm.set_cell(Vector2i(gate_x, y), SRC_CITY, T_SIDEWALK)
			_feature_cells.append(court.get_center())
		6:  # Stepped building: three offset bands, mall/warehouse feel.
			var band_h := maxi(2, inner.size.y / 3)
			for i in 3:
				var y0 := inner.position.y + i * band_h
				var y1 := inner.end.y if i == 2 else y0 + band_h
				var inset: int = [0, 2, 1][i] if _block_hash(block, 90) % 2 == 0 \
						else [2, 0, 1][i]
				_paint_building(tm, Rect2i(Vector2i(inner.position.x + inset, y0),
						Vector2i(inner.size.x - inset * 2, y1 - y0)),
						_roof_colour(block, district, 20 + i), district)


func _road_cells(avenues: Array) -> Array[int]:
	var cells: Array[int] = []
	for avenue in avenues:
		for i in avenue[1]:
			cells.append(avenue[0] + i)
	return cells


func _paint_avenues(tm: TileMapLayer) -> void:
	var h_roads := _road_cells(H_AVENUES)
	var v_roads := _road_cells(V_AVENUES)
	# Centre lane of each avenue carries the dashes.
	var h_dash: Array[int] = []
	for avenue in H_AVENUES:
		h_dash.append(avenue[0] + avenue[1] / 2)
	var v_dash: Array[int] = []
	for avenue in V_AVENUES:
		v_dash.append(avenue[0] + avenue[1] / 2)
	for y in h_roads:
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if x in v_roads:
				tm.set_cell(cell, SRC_CITY, T_ASPHALT)
			elif (x + 1) in v_roads or (x - 1) in v_roads:
				tm.set_cell(cell, SRC_CITY, T_ZEBRA_H)
			elif y in h_dash and x % 2 == 0:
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
			elif x in v_dash and y % 2 == 0:
				tm.set_cell(cell, SRC_CITY, T_DASH_V)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
	# Parked cars in the outer lane, mid-block: street cover that never
	# blocks an avenue (the other lanes stay open) or a zebra crossing.
	for avenue in H_AVENUES:
		for span in _segments(V_AVENUES, BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i((span[0] + span[1]) / 2, avenue[0] + avenue[1] - 1)
			if _hash(cell + Vector2i(11, 0)) % 2 == 0 and not _reserved.has(cell):
				tm.set_cell(cell, SRC_CITY,
						Vector2i([0, 2, 6, 7][_hash(cell) % 4], 11)
						if _hash(cell) % 3 == 0 else T_CAR_H)
	for avenue in V_AVENUES:
		for span in _segments(H_AVENUES, BOUNDS.position.y, BOUNDS.end.y):
			var cell := Vector2i(avenue[0], (span[0] + span[1]) / 2)
			if _hash(cell + Vector2i(0, 13)) % 2 == 0 and not _reserved.has(cell):
				tm.set_cell(cell, SRC_CITY,
						Vector2i([1, 3][_hash(cell) % 2], 11)
						if _hash(cell) % 3 == 0 else T_CAR_V)


func _paint_diagonal(tm: TileMapLayer) -> void:
	# Stepped diagonal boulevard SW->NE with a planted median: the
	# single strongest break in the square grid. Passes south of the
	# grand plaza so the spawn stays clear.
	for x in range(BOUNDS.position.x, BOUNDS.end.x):
		var cy := int(round(-0.35 * float(x) + 14.0))
		for dy in [-1, 0, 1]:
			var cell := Vector2i(x, cy + dy)
			if not BOUNDS.has_point(cell) or _reserved.has(cell):
				continue
			if dy == 0:
				# Median: sidewalk with planter trees and lamps.
				if _hash(cell + Vector2i(5, 5)) % 6 == 0:
					tm.set_cell(cell, SRC_CITY, T_TREE_PLANTER)
				elif _hash(cell + Vector2i(9, 1)) % 9 == 0:
					tm.set_cell(cell, SRC_CITY, Vector2i(3, 10))
				else:
					tm.set_cell(cell, SRC_CITY, Vector2i(_hash(cell) % 7, 6))
			elif absi(dy) == 1 and x % 3 == 0:
				tm.set_cell(cell, SRC_CITY, T_DASH_H)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)
		# Occasional parked car on the outer lane.
		var car := Vector2i(x, cy + 1)
		if BOUNDS.has_point(car) and _hash(car + Vector2i(17, 0)) % 23 == 0 \
				and not _reserved.has(car):
			tm.set_cell(car, SRC_CITY, Vector2i([0, 2, 7][_hash(car) % 3], 11))


func _paint_ring(tm: TileMapLayer) -> void:
	# Ring road around downtown with stepped (cut) corners.
	var ring := Rect2i(-30, -20, 61, 41)
	for y in range(ring.position.y, ring.end.y):
		for x in range(ring.position.x, ring.end.x):
			var cell := Vector2i(x, y)
			var dx := mini(x - ring.position.x, ring.end.x - 1 - x)
			var dy := mini(y - ring.position.y, ring.end.y - 1 - y)
			var on_ring := (dx < 2 and dy >= 4 - dx) or (dy < 2 and dx >= 4 - dy)
			if not on_ring or _reserved.has(cell):
				continue
			if (dx == 0 and y % 2 == 0) or (dy == 0 and x % 2 == 0):
				tm.set_cell(cell, SRC_CITY, T_DASH_V if dx == 0 else T_DASH_H)
			else:
				tm.set_cell(cell, SRC_CITY,
						T_ASPHALT_VAR if _hash(cell) % 5 == 0 else T_ASPHALT)


func _paint_roundabout(tm: TileMapLayer) -> void:
	# Roundabout where the diagonal meets the east avenues: road ring,
	# plaza island with a fountain.
	var centre := Vector2i(34, 2)
	for y in range(centre.y - 5, centre.y + 6):
		for x in range(centre.x - 5, centre.x + 6):
			var cell := Vector2i(x, y)
			if not BOUNDS.has_point(cell) or _reserved.has(cell):
				continue
			var dist := Vector2(cell - centre).length()
			if dist <= 2.2:
				tm.set_cell(cell, SRC_CITY, T_PLAZA)
			elif dist <= 4.6:
				tm.set_cell(cell, SRC_CITY,
						T_DASH_H if _hash(cell) % 3 == 0 else T_ASPHALT)
	tm.set_cell(centre, SRC_CITY, T_FOUNTAIN)
	_feature_cells.append(centre + Vector2i(0, 5))


func _close_avenue_segments(tm: TileMapLayer) -> void:
	# Two avenue segments are built over, turning crossings into
	# T-junctions; the grid stays connected through other avenues.
	_paint_park(tm, Rect2i(34, 17, 2, 6), Rect2i(34, 17, 2, 6))
	_paint_building(tm, Rect2i(-48, -18, 11, 3), 3, "industrial")
	_paint_parking(tm, Rect2i(20, -18, 3, 7), Rect2i(20, -18, 3, 7))


func _is_solid_cell(tm: TileMapLayer, cell: Vector2i) -> bool:
	var data := tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) > 0


func _paint_boundary(tm: TileMapLayer) -> void:
	# Close the city: every walkable border cell becomes roadworks or
	# fencing, so no avenue, sidewalk or park path leaves the map.
	# The closure varies by side and hash, and a patchy second ring
	# one tile in gives it depth instead of a one-tile frame.
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			var on_border := x == BOUNDS.position.x or x == BOUNDS.end.x - 1 \
					or y == BOUNDS.position.y or y == BOUNDS.end.y - 1
			var inset := x == BOUNDS.position.x + 1 \
					or x == BOUNDS.end.x - 2 or y == BOUNDS.position.y + 1 \
					or y == BOUNDS.end.y - 2
			if not on_border and not inset:
				continue
			if _is_solid_cell(tm, cell):
				continue
			var atlas := tm.get_cell_atlas_coords(cell)
			var is_road := atlas.y == 0 and atlas.x <= 5
			var horizontal_exit := y == BOUNDS.position.y \
					or y == BOUNDS.end.y - 1 or (inset and \
					(y == BOUNDS.position.y + 1 or y == BOUNDS.end.y - 2))
			var roll := _hash(cell + Vector2i(41, 3)) % 10
			if inset:
				# Patchy depth: only some approach cells close, the
				# rest stay walkable up to the barrier line.
				if not is_road or roll >= 4:
					continue
				var depth_tiles := [T_CONES, T_CLOSED_SIGN, T_CONTAINER,
						T_CRATES]
				tm.set_cell(cell, SRC_CITY,
						depth_tiles[roll % depth_tiles.size()])
				continue
			if not is_road:
				# Sidewalks, plaza and park edges: mesh fence or hedge.
				if atlas.y == 6 or roll < 3:
					tm.set_cell(cell, SRC_CITY, T_HEDGE)
				else:
					tm.set_cell(cell, SRC_CITY,
							T_MESH_H if horizontal_exit else T_MESH_V)
				continue
			# Avenue exit: roadworks, themed per side.
			var tile := T_BARRIER_H if horizontal_exit else T_BARRIER_V
			if y == BOUNDS.position.y:  # north: heavy machinery
				tile = [T_EXCAVATOR, T_PIPES, T_CONCRETE, tile][roll % 4]
			elif y == BOUNDS.end.y - 1:  # south: barriers and cones
				tile = [tile, T_CONES, T_CLOSED_SIGN, tile][roll % 4]
			elif x == BOUNDS.position.x:  # west: mesh and containers
				tile = [T_MESH_V, T_CONTAINER, tile, T_CONES][roll % 4]
			else:  # east: concrete blocks and signs
				tile = [T_CONCRETE, T_CLOSED_SIGN, tile, T_PIPES][roll % 4]
			tm.set_cell(cell, SRC_CITY, tile)


func _seal_unreachable(tm: TileMapLayer) -> void:
	# Walkable pockets sealed behind the roadworks boundary become
	# solid, so spawns never target dead ground.
	var start := Vector2i(1, 2)
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
				Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if seen.has(next) or tm.get_cell_source_id(next) == -1:
				continue
			if _is_solid_cell(tm, next):
				continue
			seen[next] = true
			queue.append(next)
	for cell in tm.get_used_cells():
		if not seen.has(cell) and not _is_solid_cell(tm, cell):
			tm.set_cell(cell, SRC_CITY, T_CONES)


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


func _collapse_blanks(lines: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for line in lines:
		if line.strip_edges().is_empty() and not result.is_empty() \
				and result[result.size() - 1].strip_edges().is_empty():
			continue
		result.append(line)
	return result


const BACKDROP_MARGIN := 36
# Avenue lines continued past the rect so streets line up with the
# roadworks exits instead of ending at a backdrop seam.
const V_AVENUES_EXT: Array = [[-105, 3], [-91, 2], [-77, 3],
		[-63, 2], [-48, 3], [-34, 2], [-22, 2], [-14, 3], [-6, 2],
		[8, 2], [20, 3], [34, 2], [47, 3], [60, 2], [74, 3], [88, 2],
		[102, 3]]
const H_AVENUES_EXT: Array = [[-56, 2], [-46, 3], [-36, 2],
		[-27, 2], [-18, 3], [-8, 2], [-2, 2], [6, 2], [14, 3],
		[23, 2], [32, 3], [42, 2], [52, 3]]


func _make_backdrop(tm: TileMapLayer) -> TileMapLayer:
	var backdrop := TileMapLayer.new()
	backdrop.tile_set = tm.tile_set
	var ext := BOUNDS.grow(BACKDROP_MARGIN)
	_fill_sidewalk(backdrop, ext)
	# Blocks between the extended avenues: mostly roofs, some
	# parking lots and parks, chosen by block hash.
	for y_span in _segments(H_AVENUES_EXT, ext.position.y, ext.end.y):
		for x_span in _segments(V_AVENUES_EXT, ext.position.x, ext.end.x):
			var block := Rect2i(x_span[0], y_span[0],
					x_span[1] - x_span[0], y_span[1] - y_span[0])
			if block.size.x < 3 or block.size.y < 3:
				continue
			var inner := block.grow(-1)
			var roll := _block_hash(block, 77) % 10
			if roll < 6:
				var colour: int = [1, 2, 3, 4][_block_hash(block, 78) % 4]
				_paint_building(backdrop, inner, colour)
			elif roll < 8:
				_fill(backdrop, inner, T_ASPHALT)
				for y in range(inner.position.y, inner.end.y, 2):
					for x in range(inner.position.x, inner.end.x):
						var cell := Vector2i(x, y)
						if _hash(cell) % 3 == 0:
							backdrop.set_cell(cell, SRC_CITY, T_CAR_H)
			else:
				for y in range(inner.position.y, inner.end.y):
					for x in range(inner.position.x, inner.end.x):
						var cell := Vector2i(x, y)
						var tile := Vector2i(_hash(cell) % 4, 6)
						if _hash(cell + Vector2i(7, 3)) % 7 == 0:
							tile = T_TREE_GRASS
						backdrop.set_cell(cell, SRC_CITY, tile)
	# Avenues over the blocks, dashes down the middle lane.
	for avenue in V_AVENUES_EXT:
		for x in range(avenue[0], avenue[0] + avenue[1]):
			for y in range(ext.position.y, ext.end.y):
				var cell := Vector2i(x, y)
				var dash: bool = x == avenue[0] + avenue[1] / 2 \
						and posmod(y, 3) == 0
				backdrop.set_cell(cell, SRC_CITY,
						T_DASH_V if dash else T_ASPHALT)
	for avenue in H_AVENUES_EXT:
		for y in range(avenue[0], avenue[0] + avenue[1]):
			for x in range(ext.position.x, ext.end.x):
				var cell := Vector2i(x, y)
				var dash: bool = y == avenue[0] + avenue[1] / 2 \
						and posmod(x, 3) == 0
				backdrop.set_cell(cell, SRC_CITY,
						T_DASH_H if dash else T_ASPHALT)
	# The playable rect stays empty on the backdrop: the main layer
	# paints it, and an empty hole keeps spawn/surface probes honest.
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			backdrop.erase_cell(Vector2i(x, y))
	return backdrop


func _save_scene_text(tm: TileMapLayer, places: Dictionary,
		backdrop: TileMapLayer) -> Error:
	# Graft tile_map_data and regenerate the object nodes from the
	# placement table. Packing the instantiated scene would flatten every
	# instanced zombie/bush/portal child into City.tscn and break
	# instance inheritance; the header/ext_resources stay as authored.
	var path := "res://scenes/maps/City.tscn"
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return ERR_CANT_OPEN
	var tileset_id := "1_tileset"
	for line in text.split("\n"):
		if "tilemaps/tileset.tres" in line and ' id="' in line:
			tileset_id = line.split(' id="')[1].split('"')[0]
	var out: Array[String] = []
	var skipping := false
	for line in text.split("\n"):
		if line.begins_with("[node name=\"PlayerSpawn\""):
			break
		if line.begins_with("; Ocean backdrop") \
				or line.begins_with("; City backdrop") \
				or line.begins_with("; only, no collision") \
				or line.begins_with("; the grey void"):
			continue
		if line.begins_with("[node name=\"Backdrop\""):
			skipping = true
			continue
		if skipping and line.begins_with("[node"):
			skipping = false
		if skipping or line.begins_with("tile_map_data =") \
				or line.begins_with("rendering_quadrant_size =") \
				or "BoundaryShape" in line \
				or line.begins_with("size = Vector2("):
			continue
		if line.begins_with("[node name=\"TileMapLayer\""):
			# Backdrop first in tree order so it draws behind the
			# playable layer even after game.gd flattens z to -3.
			out.append("; City backdrop past the playable rect: visual")
			out.append("; only, no collision, so the camera never sees")
			out.append("; the grey void beyond the roadworks.")
			out.append("[node name=\"Backdrop\" type=\"TileMapLayer\" "
					+ "parent=\".\"]")
			out.append("position = Vector2(%d, %d)"
					% [int(tm.position.x), int(tm.position.y)])
			out.append("z_index = -4")
			out.append("tile_map_data = PackedByteArray(\"%s\")"
					% Marshalls.raw_to_base64(backdrop.tile_map_data))
			out.append("tile_set = ExtResource(\"%s\")" % tileset_id)
			out.append("rendering_quadrant_size = 16")
			out.append("collision_enabled = false")
			out.append("")
		out.append(line)
		if line.begins_with("[node name=\"TileMapLayer\""):
			out.append("tile_map_data = PackedByteArray(\"%s\")"
					% Marshalls.raw_to_base64(tm.tile_map_data))
			# 16-tile quadrants: bigger ones draw thousands of
			# off-screen primitives at street zoom (perf fix).
			out.append("rendering_quadrant_size = 16")
	while not out.is_empty() and out[out.size() - 1].strip_edges().is_empty():
		out.pop_back()

	# Invisible safety walls just outside the tile rect; roadworks
	# and buildings are the visible boundary.
	var x0 := BOUNDS.position.x * 50.0
	var x1 := BOUNDS.end.x * 50.0
	var y0 := BOUNDS.position.y * 50.0
	var y1 := BOUNDS.end.y * 50.0
	var thick := 120.0
	var walls := [
		["N", Vector2((x0 + x1) * 0.5, y0 - thick * 0.5),
			Vector2(x1 - x0 + thick * 2.0, thick)],
		["S", Vector2((x0 + x1) * 0.5, y1 + thick * 0.5),
			Vector2(x1 - x0 + thick * 2.0, thick)],
		["W", Vector2(x0 - thick * 0.5, (y0 + y1) * 0.5),
			Vector2(thick, y1 - y0)],
		["E", Vector2(x1 + thick * 0.5, (y0 + y1) * 0.5),
			Vector2(thick, y1 - y0)],
	]
	var first_node := 0
	for i in out.size():
		if out[i].begins_with("[node"):
			first_node = i
			break
	var shape_lines: Array[String] = []
	for wall in walls:
		shape_lines.append("[sub_resource type=\"RectangleShape2D\" "
				+ "id=\"BoundaryShape%s\"]" % wall[0])
		shape_lines.append("size = Vector2(%d, %d)"
				% [int(wall[2].x), int(wall[2].y)])
		shape_lines.append("")
	for i in range(shape_lines.size() - 1, -1, -1):
		out.insert(first_node, shape_lines[i])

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
	out.append("; Invisible safety walls just outside the tile rect.")
	out.append("[node name=\"BoundaryWalls\" type=\"StaticBody2D\" "
			+ "parent=\".\"]")
	out.append("collision_layer = 1")
	out.append("collision_mask = 0")
	for wall in walls:
		out.append("")
		out.append("[node name=\"Wall%s\" type=\"CollisionShape2D\" "
				% wall[0] + "parent=\"BoundaryWalls\"]")
		out.append("position = Vector2(%d, %d)"
				% [int(wall[1].x), int(wall[1].y)])
		out.append("shape = SubResource(\"BoundaryShape%s\")" % wall[0])
	out.append("")

	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(_collapse_blanks(out)))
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
	_paint_diagonal(tm)
	_paint_ring(tm)
	_paint_roundabout(tm)
	_close_avenue_segments(tm)
	_paint_boundary(tm)
	_seal_unreachable(tm)
	# Props may have landed on recorded feature/bush cells (a tree in a
	# park corner); only walkable cells may hold objects.
	var walkable := func(cell: Vector2i) -> bool:
		var data := tm.get_cell_tile_data(cell)
		if data == null or data.get_collision_polygons_count(0) > 0:
			return false
		var atlas := tm.get_cell_atlas_coords(cell)
		return not (atlas.y == 0 and atlas.x <= 5)  # not on a road
	_feature_cells = _feature_cells.filter(walkable)
	_bush_cells = _bush_cells.filter(walkable)
	var places := _placements()
	var err := _save_scene_text(tm, places, _make_backdrop(tm))
	if err != OK:
		push_error("Saving City failed: %d" % err)
		quit(1)
		return
	print("City rebuilt: %d cells, %d chests, %d bushes, %d zombie anchors"
			% [tm.get_used_cells().size(), places["chests"].size(),
			places["bushes"].size(), places["zombies"].size()])
	quit(0)
