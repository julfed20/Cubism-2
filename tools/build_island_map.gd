extends SceneTree
## Rebuilds the Island (classic) map in scenes/maps/Island.tscn.
## Run: godot --headless --path . --script res://tools/build_island_map.gd
##
## Owner feedback 2026-12-23: classic was one flat grass ellipse with
## visible void borders the hero could walk off. The island now sits
## in a sea that fills the whole tile rect (sand beach, foam shore,
## shallow ring, deep water), mountains and dense pine forest close
## the north rim, and invisible walls ring the rect as a safety net.
## Inside: a lake in the south-east with sandy shores, reeds and
## lilies; a river running from the lake west to the sea with two
## wooden bridges and two shallow fords (a river with bridges only
## would split the arena and invite infinite kiting); dirt paths
## linking spawn, ruins, hut, lake and portals; the forester's hut
## north-west of spawn (log walls, lit windows, roof with chimney,
## porch, fenced yard with gaps, campfire, woodpile, well); forest
## masses in the corners with clearings, mushroom groves, flower
## meadows and stealth bushes. Tree spacing is >= 2 tiles and every
## placed object keeps a clearing, so wave spawns and zombie paths
## stay honest. Bounds stay 79x52 so the BR zone/drop radii derived
## from the tile rect do not move. A separate Backdrop TileMapLayer
## (collision off, painted first) extends the sea 36 tiles past the
## rect on every side, so standing at the shore the camera sees
## ocean to the horizon, never the grey void beyond the map; the
## deep-water border ring plus the invisible walls keep the hero
## out of the water.
##
## The original hand-drawn land shape (grass '.' / ruins '#') is
## embedded below, so the builder is idempotent and deterministic.

const BOUNDS := Rect2i(-40, -25, 79, 52)
const SRC_GRASS := 3  # grass lives in the island atlas (batching)
const SRC_NATURE := 3
const LAND_ROWS: Array[String] = [
	"                     ......................                                    ",
	"                  ............................                                 ",
	"                 ...............................                               ",
	"              ......................................                           ",
	"            ...........................................                        ",
	"          .................................................                    ",
	"         .....................................................                 ",
	"      ..........................................................               ",
	"     ............................................................              ",
	"     .............................................................             ",
	"    ...............................................................            ",
	"   .................................................................           ",
	"  ....................................................................         ",
	"  .....................................................................        ",
	" .......................................................................       ",
	" ........................................................................      ",
	" .........................................................................     ",
	" .........................................................................     ",
	".................................#######...................................    ",
	".................................#.....#....................................   ",
	".................................#.....#.....................................  ",
	".................................###.###.....................................  ",
	" ............................................................................. ",
	" ............................................................................. ",
	" ............................................................................. ",
	" ..............................................................................",
	" ..............................................................................",
	"  .............................................................................",
	"  .............................................................................",
	"  .............................................................................",
	"  .............................................................................",
	"   ............................................................................",
	"   ............................................................................",
	"   ............................................................................",
	"    ...........................................................................",
	"    ...........................................................................",
	"     ..........................................................................",
	"     ......................................................................... ",
	"      .......................................................................  ",
	"      .......................................................................  ",
	"       .....................................................................   ",
	"        ...................................................................    ",
	"         .................................................................     ",
	"          ..............................................................       ",
	"           ............................................................        ",
	"            .........................................................          ",
	"             ...................................................               ",
	"               ..............................................                  ",
	"                 .........................................                     ",
	"                      .................................                        ",
	"                           .......................                             ",
	"                                .......                                        ",
]

# Nature atlas tiles (tools/generate_nature_tiles.py).
const T_SAND := Vector2i(0, 0)
const T_DIRT := Vector2i(1, 0)
const T_DIRT_STONES := Vector2i(2, 0)
const T_DEEP := Vector2i(3, 0)
const T_SPARKLE := Vector2i(4, 0)
const T_SHALLOW := Vector2i(5, 0)
const T_LILY := Vector2i(6, 0)
const T_BRIDGE_H := Vector2i(7, 0)
const T_BRIDGE_V := Vector2i(8, 0)
const T_REEDS := Vector2i(8, 1)
const T_PINE := Vector2i(0, 2)
const T_PINE_DARK := Vector2i(1, 2)
const T_OAK := Vector2i(2, 2)
const T_BIRCH := Vector2i(3, 2)
const T_AUTUMN := Vector2i(4, 2)
const T_STUMP := Vector2i(5, 2)
const T_ROCK := Vector2i(6, 2)
const T_BIG_MUSHROOM := Vector2i(7, 2)
const T_BERRY_BUSH := Vector2i(8, 2)
const T_MUSHROOMS := Vector2i(0, 3)
const T_MUSHROOMS_BROWN := Vector2i(1, 3)
const T_FLOWERS := Vector2i(2, 3)
const T_FERN := Vector2i(3, 3)
const T_TALL_GRASS := Vector2i(4, 3)
const T_FALLEN_LOG := Vector2i(5, 3)
const T_SMALL_STONES := Vector2i(6, 3)
const T_CAMPFIRE := Vector2i(7, 3)
const T_SIGNPOST := Vector2i(8, 3)
const T_WALL := Vector2i(0, 4)
const T_WINDOW := Vector2i(1, 4)
const T_DOOR := Vector2i(2, 4)
const T_ROOF := Vector2i(3, 4)
const T_RIDGE := Vector2i(4, 4)
const T_EAVE := Vector2i(5, 4)
const T_CHIMNEY := Vector2i(6, 4)
const T_PORCH := Vector2i(7, 4)
const T_WOODPILE := Vector2i(8, 4)
const T_MOUNTAIN := Vector2i(0, 5)
const T_MOUNTAIN_L := Vector2i(1, 5)
const T_MOUNTAIN_R := Vector2i(2, 5)
const T_CLIFF := Vector2i(3, 5)
const T_DENSE_PINES := Vector2i(4, 5)
const T_FENCE_H := Vector2i(5, 5)
const T_FENCE_V := Vector2i(6, 5)
const T_FENCE_CORNER := Vector2i(7, 5)
const T_BOULDERS := Vector2i(8, 5)
const T_FOREST_FLOOR := Vector2i(0, 6)
const T_NEEDLES := Vector2i(1, 6)
const T_WET_SAND := Vector2i(2, 6)
const T_FOAM := Vector2i(3, 6)
const T_BARRELS := Vector2i(5, 6)
const T_HAYSTACK := Vector2i(6, 6)
const T_WELL := Vector2i(8, 6)
# Water variants (tools/generate_water_variants.py): the retexture
# left a big lily flower on sparkle that repeated across the sea, so
# sparkle was repainted clean and row 8 gained glint/ripple water
# plus two lake lily variants.  Lilies paint only inside the lake;
# sea/river/backdrop draw from the deep group by hash with a
# neighbour anti-repeat, so no motif tiles the ocean in a grid.
const T_DEEP_GLINT := Vector2i(4, 8)
const T_DEEP_RIPPLE := Vector2i(5, 8)
const T_LILY_PADS := Vector2i(6, 8)
const T_LILY_FLOWER := Vector2i(7, 8)
const DEEP_GROUP: Array[Vector2i] = [T_DEEP, T_DEEP_GLINT,
		T_DEEP_RIPPLE, T_SPARKLE]
const LILY_GROUP: Array[Vector2i] = [T_LILY_FLOWER, T_LILY_PADS, T_LILY]
const WATER_TILES: Array[Vector2i] = [T_DEEP, T_SPARKLE, T_SHALLOW,
		T_LILY, T_FOAM, T_DEEP_GLINT, T_DEEP_RIPPLE, T_LILY_PADS,
		T_LILY_FLOWER]

const RIVER: Array[Vector2] = [
	Vector2(13, 10), Vector2(8, 8), Vector2(3, 9), Vector2(-3, 11),
	Vector2(-9, 10), Vector2(-15, 13), Vector2(-21, 15),
	Vector2(-27, 17), Vector2(-34, 19), Vector2(-40, 21),
]
const BRIDGES: Array[Vector2i] = [Vector2i(3, 9), Vector2i(-15, 13)]
const FORDS: Array[Vector2i] = [Vector2i(8, 8), Vector2i(-9, 10)]
const PATHS: Array = [
	# spawn -> hut porch
	[Vector2(0, 1), Vector2(-4, -1), Vector2(-8, -4), Vector2(-11, -7)],
	# spawn -> ruins gate
	[Vector2(0, -1), Vector2(-2, -3), Vector2(-4, -5)],
	# spawn -> bridge -> lake west shore
	[Vector2(1, 3), Vector2(3, 6), Vector2(3, 9), Vector2(5, 11),
		Vector2(9, 11), Vector2(11, 10)],
	# spawn -> west portal -> hut yard gap
	[Vector2(-3, 0), Vector2(-8, -2), Vector2(-12, -3), Vector2(-13, -5)],
	# hut -> north-west chest (through the west fence gap)
	[Vector2(-15, -9), Vector2(-16, -9)],
	# spawn -> ford -> south-west meadow
	[Vector2(-1, 5), Vector2(-5, 8), Vector2(-9, 10), Vector2(-13, 14),
		Vector2(-17, 17)],
	# east meadow -> lake north shore
	[Vector2(10, 1), Vector2(13, 4), Vector2(15, 6)],
]
# Forest masses: [centre, radii, tree tiles, density percent]
const FORESTS: Array = [
	[Vector2(-24, -14), Vector2(9, 6), [T_PINE, T_PINE_DARK, T_BIRCH], 78],
	[Vector2(22, -14), Vector2(10, 6), [T_OAK, T_AUTUMN, T_PINE], 76],
	[Vector2(-26, 7), Vector2(8, 7), [T_OAK, T_PINE, T_BIRCH], 70],
	[Vector2(29, 1), Vector2(6, 8), [T_AUTUMN, T_OAK, T_PINE], 74],
	[Vector2(4, 18), Vector2(13, 4), [T_OAK, T_BIRCH, T_AUTUMN], 48],
	[Vector2(-2, -18), Vector2(15, 3), [T_PINE_DARK, T_PINE], 66],
	[Vector2(16, -5), Vector2(7, 4), [T_OAK, T_BIRCH], 44],
]
const GROVES: Array[Vector2i] = [
	Vector2i(-20, -5), Vector2i(25, 5), Vector2i(-19, 16),
	Vector2i(13, -15), Vector2i(-29, -8),
]
const BUSH_CELLS: Array[Vector2i] = [
	Vector2i(-20, -3), Vector2i(-6, -14), Vector2i(10, -12),
	Vector2i(24, -8), Vector2i(28, 9), Vector2i(8, 15),
	Vector2i(-14, 19), Vector2i(-29, 1), Vector2i(17, 18),
	Vector2i(-3, 19), Vector2i(31, -13), Vector2i(-31, -10),
	Vector2i(12, 2), Vector2i(-19, -17), Vector2i(26, 14),
]

var _land: Dictionary = {}
var _ruins: Dictionary = {}
var _water: Dictionary = {}
var _protected: Dictionary = {}  # bridge/ford/path/hut cells
var _clear: Dictionary = {}  # object clearings: no solid props
var _solid_props: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _hash(cell: Vector2i, salt: int = 0) -> int:
	return posmod(cell.x * 31 + cell.y * 17 + cell.x * cell.y * 7
			+ salt * 1013, 9973)


func _paint(tm: TileMapLayer, cell: Vector2i, tile: Vector2i,
		source := SRC_NATURE) -> void:
	tm.set_cell(cell, source, tile)


func _tile(tm: TileMapLayer, cell: Vector2i) -> Vector2i:
	# Nature tile at the cell, or (-1, -1) for plain grass (rows 7+).
	# Row-8 water variants are real tiles, not grass: without the
	# WATER_TILES exception the shore ring and scatter would treat
	# them as meadow and leave them unpainted against the foam.
	if tm.get_cell_source_id(cell) != SRC_NATURE:
		return Vector2i(-1, -1)
	var atlas := tm.get_cell_atlas_coords(cell)
	return atlas if atlas.y < 7 or atlas in WATER_TILES \
			else Vector2i(-1, -1)


func _variant_tile(tm: TileMapLayer, cell: Vector2i,
		group: Array[Vector2i], index: int) -> Vector2i:
	# Neighbour anti-repeat: painting runs in scan order (y, x), so
	# the left and upper cells are already final.  The hash alone
	# clusters, and two identical motifs side by side are exactly
	# the grid repetition the variants exist to break; step to the
	# next variant of the same group instead.
	var tile := group[index]
	var guard := 0
	while guard < group.size() and (tile == _tile(tm, cell + Vector2i.LEFT)
			or tile == _tile(tm, cell + Vector2i.UP)):
		index = (index + 1) % group.size()
		tile = group[index]
		guard += 1
	return tile


func _deep_group_tile(tm: TileMapLayer, cell: Vector2i,
		salt: int) -> Vector2i:
	# Sea / river / backdrop water mix: deep 45 / glint 25 /
	# ripple 18 / sparkle 12.  No lilies outside the lake.
	var roll := _hash(cell, salt) % 100
	var index := 0
	if roll >= 88:
		index = 3
	elif roll >= 70:
		index = 2
	elif roll >= 45:
		index = 1
	return _variant_tile(tm, cell, DEEP_GROUP, index)


func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := 0.0
	if ab.length_squared() > 0.0:
		t = clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _dist_to_polyline(p: Vector2, line: Array) -> float:
	var best := INF
	for i in range(line.size() - 1):
		best = minf(best, _dist_to_segment(p, line[i], line[i + 1]))
	return best


func _in_ellipse(cell: Vector2i, centre: Vector2, radii: Vector2) -> float:
	var d := (Vector2(cell) - centre) / radii
	return d.length()


func _grass_variant(cell: Vector2i) -> int:
	var roll := _hash(cell, 3) % 100
	if roll < 20:
		return 0
	if roll < 38:
		return 1
	if roll < 55:
		return 2
	if roll < 69:
		return 3
	if roll < 81:
		return 4
	if roll < 92:
		return 5
	if roll < 98:
		return 6
	return 7


func _parse_land() -> void:
	for row in LAND_ROWS.size():
		var line := LAND_ROWS[row]
		for col in line.length():
			var cell := BOUNDS.position + Vector2i(col, row)
			if line[col] == ".":
				_land[cell] = true
			elif line[col] == "#":
				_land[cell] = true
				_ruins[cell] = true


func _object_cells(island: Node, tm: TileMapLayer) -> void:
	# Clearings around every placed object so nothing spawns inside a
	# tree, the hut or the lake; spawn gets the widest clearing.
	for child in island.get_children():
		if child is Node2D and child.name != "TileMapLayer":
			var node := child as Node2D
			var cell := tm.local_to_map(tm.to_local(node.global_position))
			var radius := 4 if node.name == "PlayerSpawn" else 2
			_mark_clear(cell, radius)
	var portal := island.get_node_or_null("PortalPair")
	if portal != null:
		for key in ["point_a", "point_b"]:
			var cell := tm.local_to_map(tm.to_local(portal.get(key)))
			_mark_clear(cell, 2)


func _mark_clear(centre: Vector2i, radius: int) -> void:
	for y in range(centre.y - radius, centre.y + radius + 1):
		for x in range(centre.x - radius, centre.x + radius + 1):
			_clear[Vector2i(x, y)] = true


func _paint_base(tm: TileMapLayer) -> void:
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if _ruins.has(cell):
				tm.set_cell(cell, SRC_NATURE, Vector2i(4, 7))
			elif _land.has(cell):
				tm.set_cell(cell, SRC_GRASS,
						Vector2i(0, 7 + _grass_variant(cell)))
			else:
				_water[cell] = true
				_paint(tm, cell, _deep_group_tile(tm, cell, 5))


func _paint_coast(tm: TileMapLayer) -> void:
	# Sand rim on the land edge, wet sand just inside it, foam and
	# shallow water just outside it: the island reads as an island,
	# not as a grass shape floating on the clear colour.
	var beach: Dictionary = {}
	for cell in _land:
		if _ruins.has(cell):
			continue
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
				Vector2i.DOWN]:
			if not _land.has(cell + step):
				beach[cell] = true
				break
	for cell in beach:
		_paint(tm, cell, T_SAND)
	for cell in _land:
		if beach.has(cell) or _ruins.has(cell):
			continue
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
				Vector2i.DOWN]:
			if beach.has(cell + step) and _hash(cell, 6) % 2 == 0:
				_paint(tm, cell, T_WET_SAND)
				break
	for cell in _water:
		var near_land := false
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
				Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1),
				Vector2i(1, -1), Vector2i(-1, -1)]:
			if _land.has(cell + step):
				near_land = true
				break
		if near_land:
			_paint(tm, cell, T_FOAM if _hash(cell, 7) % 3 == 0 else T_SHALLOW)


func _paint_mountains(tm: TileMapLayer) -> void:
	# North rim: snow-capped peaks with a dense pine skirt, so the
	# top border is a mountain wall instead of a beach into the void.
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if not _land.has(cell) or _ruins.has(cell) or _clear.has(cell):
				continue
			var north := _in_ellipse(cell, Vector2(0, -24), Vector2(34, 7))
			var north_east := _in_ellipse(cell, Vector2(31, -19),
					Vector2(8, 5))
			var north_west := _in_ellipse(cell, Vector2(-32, -18),
					Vector2(7, 5))
			var depth := minf(north, minf(north_east, north_west))
			if depth < 0.72:
				var tile := T_MOUNTAIN
				var roll := _hash(cell, 8) % 10
				if roll >= 7:
					tile = T_DENSE_PINES
				elif roll >= 5:
					tile = T_CLIFF
				if roll == 1:
					tile = T_MOUNTAIN_L
				elif roll == 2:
					tile = T_MOUNTAIN_R
				elif roll == 3:
					tile = T_CLIFF
				_paint(tm, cell, tile)
				_solid_props[cell] = true
			elif depth < 0.92 and _hash(cell, 9) % 3 != 0:
				_paint(tm, cell, T_DENSE_PINES)
				_solid_props[cell] = true
	# Rocky south-east and south-west rims.
	for cell in [Vector2i(33, 13), Vector2i(35, 11), Vector2i(31, 16),
			Vector2i(-34, 12), Vector2i(-32, 15), Vector2i(28, 18)]:
		if _land.has(cell) and not _clear.has(cell):
			_paint(tm, cell, T_BOULDERS if _hash(cell, 10) % 2 == 0 else T_ROCK)
			_solid_props[cell] = true


func _paint_lake_and_river(tm: TileMapLayer) -> void:
	var lake_centre := Vector2(20, 11)
	var lake_radii := Vector2(8.5, 5.0)
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if _ruins.has(cell):
				continue
			var lake_d := _in_ellipse(cell, lake_centre, lake_radii)
			var river_d := _dist_to_polyline(Vector2(cell), RIVER)
			if lake_d < 1.0 or river_d <= 1.05:
				_water[cell] = true
				_land.erase(cell)
				# Lilies only inside the lake (flower 3 / pads 5 /
				# classic lily 4 of every 100 cells); the rest of
				# the lake and the river use the sea mix under a
				# different salt so the pattern does not match the
				# ocean cell for cell.
				var roll := _hash(cell, 11) % 100
				var tile: Vector2i
				if lake_d < 0.8 and roll < 12:
					var index := 0
					if roll >= 8:
						index = 2
					elif roll >= 3:
						index = 1
					tile = _variant_tile(tm, cell, LILY_GROUP, index)
				else:
					tile = _deep_group_tile(tm, cell, 23)
				_paint(tm, cell, tile)
			elif lake_d < 1.22 or river_d <= 1.75:
				# Sandy shore ring around lake and river banks.
				if _land.has(cell) and not _solid_props.has(cell):
					_paint(tm, cell, T_SAND if _hash(cell, 12) % 3 != 0
							else T_WET_SAND)
	# Bridges and fords punch walkable crossings through the river.
	for cell in BRIDGES:
		for crossing in [cell, cell + Vector2i.UP, cell + Vector2i.DOWN]:
			if crossing != cell and not _water.has(crossing):
				continue
			_water.erase(crossing)
			_land[crossing] = true
			_protected[crossing] = true
			_paint(tm, crossing, T_BRIDGE_V)
	for cell in FORDS:
		for crossing in [cell, cell + Vector2i.UP, cell + Vector2i.DOWN]:
			if crossing != cell and not _water.has(crossing):
				continue
			_water.erase(crossing)
			_land[crossing] = true
			_protected[crossing] = true
			_paint(tm, crossing, T_SHALLOW)


func _paint_shores(tm: TileMapLayer) -> void:
	# Water cells touching land become foam-edged shore tiles with
	# the sand band on the land side; their collision keeps heroes
	# and zombies out of the sea/lake/river except at crossings.
	var shore_by_mask := {
		1: Vector2i(0, 1), 2: Vector2i(1, 1), 4: Vector2i(2, 1),
		8: Vector2i(3, 1), 5: Vector2i(4, 1), 9: Vector2i(5, 1),
		6: Vector2i(6, 1), 10: Vector2i(7, 1),
	}
	var steps := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	for cell in _water.keys():
		var mask := 0
		for i in steps.size():
			if _land.has(cell + steps[i]):
				mask |= 1 << i
		if mask == 0:
			continue
		if shore_by_mask.has(mask):
			_paint(tm, cell, shore_by_mask[mask])
		else:
			for i in steps.size():
				if mask & (1 << i):
					_paint(tm, cell, shore_by_mask[1 << i])
					break
	# Reeds on some lake/river shore cells.
	for cell in _water.keys():
		if _tile(tm, cell).y == 1 and _hash(cell, 13) % 6 == 0:
			_paint(tm, cell, T_REEDS)
	# Remaining shallow cells are enclosed pockets (fords are
	# protected land, not water): make them solid foam so nobody
	# wades into a sealed ring or off the rect edge.
	for cell in _water.keys():
		if _tile(tm, cell) == T_SHALLOW:
			_paint(tm, cell, T_FOAM)
	# Medium-water ring one cell out from every shore, so the sea
	# grades sand -> turquoise shallows -> medium -> deep ocean
	# instead of jumping from pale beach water to dark blue.
	var ring: Array[Vector2i] = []
	for cell in _water.keys():
		if _tile(tm, cell) not in DEEP_GROUP:
			continue
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var near: Vector2i = cell + Vector2i(dx, dy)
				if _tile(tm, near).y == 1 or _tile(tm, near) == T_FOAM:
					ring.append(cell)
					dy = 2
					break
			if dy == 2:
				break
	for cell in ring:
		_paint(tm, cell, T_FOAM)


func _paint_paths(tm: TileMapLayer) -> void:
	for line in PATHS:
		for y in range(BOUNDS.position.y, BOUNDS.end.y):
			for x in range(BOUNDS.position.x, BOUNDS.end.x):
				var cell := Vector2i(x, y)
				if _water.has(cell) or _ruins.has(cell) \
						or _solid_props.has(cell):
					continue
				if _dist_to_polyline(Vector2(cell), line) <= 0.62:
					_protected[cell] = true
					if _tile(tm, cell) not in [T_BRIDGE_V, T_BRIDGE_H,
							T_SHALLOW]:
						_paint(tm, cell, T_DIRT_STONES
								if _hash(cell, 14) % 4 == 0 else T_DIRT)


func _paint_hut(tm: TileMapLayer) -> void:
	# Forester's hut, 6x4 tiles north-west of spawn: ridge, roof with
	# chimney, eave, log wall with lit windows and a door, porch.
	var hut := Rect2i(-14, -12, 6, 4)
	for x in range(hut.position.x, hut.end.x):
		_paint(tm, Vector2i(x, -12), T_RIDGE)
		_paint(tm, Vector2i(x, -11), T_ROOF)
		_paint(tm, Vector2i(x, -10), T_EAVE)
	_paint(tm, Vector2i(-10, -11), T_CHIMNEY)
	var wall := [T_WINDOW, T_WALL, T_WINDOW, T_DOOR, T_WALL, T_WINDOW]
	for i in wall.size():
		_paint(tm, Vector2i(hut.position.x + i, -9), wall[i])
	for y in range(hut.position.y - 1, hut.end.y + 2):
		for x in range(hut.position.x - 2, hut.end.x + 2):
			_protected[Vector2i(x, y)] = true
			_solid_props[Vector2i(x, y)] = true
	for x in range(-13, -9):
		_paint(tm, Vector2i(x, -8), T_PORCH)
		_protected[Vector2i(x, -8)] = true
	# Yard: fence with a south gap for the path and a west gap to the
	# north-west chest; campfire, woodpile, barrels, well, signpost.
	for x in range(-15, -12):
		_paint(tm, Vector2i(x, -6), T_FENCE_H)
	for x in range(-9, -7):
		_paint(tm, Vector2i(x, -6), T_FENCE_H)
	for y in range(-12, -6):
		if y != -9:
			_paint(tm, Vector2i(-15, y), T_FENCE_V)
	_paint(tm, Vector2i(-15, -6), T_FENCE_CORNER)
	_paint(tm, Vector2i(-8, -7), T_CAMPFIRE)
	_paint(tm, Vector2i(-8, -10), T_WOODPILE)
	_paint(tm, Vector2i(-8, -8), T_BARRELS)
	_paint(tm, Vector2i(-16, -13), T_WELL)
	_paint(tm, Vector2i(-6, -11), T_HAYSTACK)
	_paint(tm, Vector2i(-9, -5), T_SIGNPOST)
	for cell in [Vector2i(-8, -7), Vector2i(-8, -10), Vector2i(-8, -8),
			Vector2i(-16, -13), Vector2i(-6, -11), Vector2i(-9, -5)]:
		_protected[cell] = true
		_solid_props[cell] = true


func _can_place_solid(cell: Vector2i) -> bool:
	if not _land.has(cell) or _water.has(cell) or _ruins.has(cell):
		return false
	if _protected.has(cell) or _clear.has(cell) or _solid_props.has(cell):
		return false
	# No orthogonal neighbours between solid props: diagonal trees
	# still leave a wide trunk gap, orthogonal ones make 1-tile
	# cracks for zombies to wedge into.
	for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i.DOWN]:
		if _solid_props.has(cell + step):
			return false
	return true


func _paint_forest(tm: TileMapLayer) -> void:
	for forest in FORESTS:
		var centre: Vector2 = forest[0]
		var radii: Vector2 = forest[1]
		var tiles: Array = forest[2]
		var density: int = forest[3]
		var cells: Array[Vector2i] = []
		for y in range(BOUNDS.position.y, BOUNDS.end.y):
			for x in range(BOUNDS.position.x, BOUNDS.end.x):
				cells.append(Vector2i(x, y))
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return _hash(a, 21) < _hash(b, 21))
		for cell in cells:
			var d := _in_ellipse(cell, centre, radii)
			if d >= 1.0 or not _land.has(cell) or _water.has(cell) \
					or _ruins.has(cell):
				continue
			var roll := _hash(cell, 15) % 100
			var local_density := int(density * (1.25 - d))
			if roll < local_density and _can_place_solid(cell):
				_paint(tm, cell, tiles[_hash(cell, 16) % tiles.size()])
				_solid_props[cell] = true
			elif not _protected.has(cell) and not _solid_props.has(cell) \
					and _tile(tm, cell) == Vector2i(-1, -1):
				# Forest floor under the canopy edge.
				if roll < 46:
					_paint(tm, cell, T_NEEDLES
							if _hash(cell, 17) % 6 == 0
							else T_FOREST_FLOOR)


func _paint_groves_and_meadows(tm: TileMapLayer) -> void:
	for centre in GROVES:
		for y in range(centre.y - 3, centre.y + 4):
			for x in range(centre.x - 3, centre.x + 4):
				var cell := Vector2i(x, y)
				if Vector2(cell - centre).length() > 3.2:
					continue
				if not _land.has(cell) or _water.has(cell) \
						or _protected.has(cell) or _solid_props.has(cell) \
						or _ruins.has(cell):
					continue
				var roll := _hash(cell, 18) % 100
				if cell == centre and _can_place_solid(cell):
					_paint(tm, cell, T_BIG_MUSHROOM)
					_solid_props[cell] = true
				elif roll < 34:
					_paint(tm, cell, T_MUSHROOMS if roll % 2 == 0
							else T_MUSHROOMS_BROWN)
				elif roll < 52:
					_paint(tm, cell, T_FERN)
				elif roll < 66:
					_paint(tm, cell, T_TALL_GRASS)
	# Flower meadows south and east of spawn.
	for meadow in [[Vector2(1, 14), Vector2(9, 3)],
			[Vector2(15, -3), Vector2(6, 3)],
			[Vector2(-18, 3), Vector2(6, 4)]]:
		for y in range(BOUNDS.position.y, BOUNDS.end.y):
			for x in range(BOUNDS.position.x, BOUNDS.end.x):
				var cell := Vector2i(x, y)
				if _in_ellipse(cell, meadow[0], meadow[1]) >= 1.0:
					continue
				if not _land.has(cell) or _water.has(cell) \
						or _protected.has(cell) or _solid_props.has(cell) \
						or _ruins.has(cell):
					continue
				var roll := _hash(cell, 19) % 100
				if roll < 30:
					_paint(tm, cell, T_FLOWERS)
				elif roll < 42:
					_paint(tm, cell, T_TALL_GRASS)
	# Sparse scatter over the open grass so no field reads empty.
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			if not _land.has(cell) or _water.has(cell) \
					or _protected.has(cell) or _solid_props.has(cell) \
					or _clear.has(cell) or _ruins.has(cell):
				continue
			if _tile(tm, cell) != Vector2i(-1, -1):
				continue
			var roll := _hash(cell, 20) % 1000
			if roll < 14:
				_paint(tm, cell, T_FLOWERS)
			elif roll < 26:
				_paint(tm, cell, T_TALL_GRASS)
			elif roll < 34:
				_paint(tm, cell, T_SMALL_STONES)
			elif roll < 39:
				_paint(tm, cell, T_FERN)
			elif roll < 43 and _can_place_solid(cell):
				_paint(tm, cell, T_STUMP)
				_solid_props[cell] = true
			elif roll < 46:
				_paint(tm, cell, T_FALLEN_LOG)
			elif roll < 50 and _can_place_solid(cell):
				_paint(tm, cell, T_BERRY_BUSH)
				_solid_props[cell] = true
			elif roll < 54 and _can_place_solid(cell):
				_paint(tm, cell, T_ROCK)
				_solid_props[cell] = true


func _paint_border_ring(tm: TileMapLayer) -> void:
	# The land ellipse touches the rect edge in the north; every
	# border cell must be solid scenery (mountains, dense pines,
	# boulders, deep sea), never walkable ground facing the void.
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			if x != BOUNDS.position.x and x != BOUNDS.end.x - 1 \
					and y != BOUNDS.position.y and y != BOUNDS.end.y - 1:
				continue
			var cell := Vector2i(x, y)
			var data := tm.get_cell_tile_data(cell)
			if data != null and data.get_collision_polygons_count(0) > 0:
				continue
			if y == BOUNDS.position.y:
				_paint(tm, cell, T_MOUNTAIN if _hash(cell, 22) % 3 != 0
						else T_DENSE_PINES)
			elif _land.has(cell):
				_paint(tm, cell, T_DENSE_PINES
						if _hash(cell, 22) % 2 == 0 else T_BOULDERS)
			else:
				_paint(tm, cell, T_DEEP)
			_solid_props[cell] = true


func _seal_unreachable(tm: TileMapLayer, spawn_cell: Vector2i) -> void:
	# Any walkable cell the hero cannot reach (pockets behind the
	# boundary, sealed shore rings) becomes solid scenery, so wave
	# spawns and zombie paths never target dead ground.
	var seen := {spawn_cell: true}
	var queue: Array[Vector2i] = [spawn_cell]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
				Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if seen.has(next) or tm.get_cell_source_id(next) == -1:
				continue
			var data := tm.get_cell_tile_data(next)
			if data != null and data.get_collision_polygons_count(0) > 0:
				continue
			seen[next] = true
			queue.append(next)
	for cell in tm.get_used_cells():
		if seen.has(cell):
			continue
		var data := tm.get_cell_tile_data(cell)
		if data != null and data.get_collision_polygons_count(0) == 0:
			_paint(tm, cell, T_DENSE_PINES if _land.has(cell) else T_FOAM)


func _collapse_blanks(lines: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for line in lines:
		if line.strip_edges().is_empty() and not result.is_empty() \
				and result[result.size() - 1].strip_edges().is_empty():
			continue
		result.append(line)
	return result


const BACKDROP_MARGIN := 36


func _make_backdrop(tm: TileMapLayer) -> TileMapLayer:
	# Ocean past the playable rect: deep water with sparkle patches,
	# deterministic by cell hash. Only cells outside BOUNDS; the main
	# layer already paints sea right up to the rect edge. The first
	# ring past the rect is medium water so a shore sitting on the
	# rect edge still grades turquoise -> medium -> deep instead of
	# jumping straight into dark ocean.
	var backdrop := TileMapLayer.new()
	backdrop.tile_set = tm.tile_set
	var ext := BOUNDS.grow(BACKDROP_MARGIN)
	for y in range(ext.position.y, ext.end.y):
		for x in range(ext.position.x, ext.end.x):
			var cell := Vector2i(x, y)
			if BOUNDS.has_point(cell):
				continue
			var dist := maxi(
					maxi(BOUNDS.position.x - x, x - (BOUNDS.end.x - 1)),
					maxi(BOUNDS.position.y - y, y - (BOUNDS.end.y - 1)))
			if dist <= 1:
				backdrop.set_cell(cell, SRC_NATURE, T_FOAM)
				continue
			backdrop.set_cell(cell, SRC_NATURE,
					_deep_group_tile(backdrop, cell, 5))
	return backdrop


func _save_scene_text(tm: TileMapLayer, backdrop: TileMapLayer) -> Error:
	# Graft tile_map_data into the authored scene, refresh the bush
	# nodes and the invisible boundary walls; everything else (spawn,
	# chests, portals, zombies) stays exactly as authored.
	var path := "res://scenes/maps/Island.tscn"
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
		if line.begins_with("[node name=\"Bush") \
				or line.begins_with("[node name=\"Backdrop\"") \
				or line.begins_with("[node name=\"BoundaryWalls\"") \
				or line.begins_with("[node name=\"Wall"):
			skipping = true
			continue
		if skipping and line.begins_with("[node"):
			skipping = false
		if skipping or "BoundaryShape" in line \
				or line.begins_with("size = Vector2("):
			continue
		if line.begins_with("tile_map_data =") \
				or line.begins_with("rendering_quadrant_size ="):
			continue
		if line.begins_with("[node name=\"TileMapLayer\""):
			# Backdrop first in tree order so it draws behind the
			# playable layer even after game.gd flattens z to -3.
			out.append("; Ocean backdrop past the playable rect: visual")
			out.append("; only, no collision, so the camera never sees")
			out.append("; the grey void beyond the shore.")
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
			out.append("rendering_quadrant_size = 16")
	while not out.is_empty() and out[out.size() - 1].strip_edges().is_empty():
		out.pop_back()
	# Bush ext_resource + boundary shape sub-resources before nodes.
	var header: Array[String] = []
	var body: Array[String] = []
	var in_body := false
	for line in out:
		if line.begins_with("[node"):
			in_body = true
		if in_body:
			body.append(line)
		else:
			header.append(line)
	var has_bush := false
	for line in header:
		if "Bush.tscn" in line:
			has_bush = true
	if not has_bush:
		header.append("[ext_resource type=\"PackedScene\" "
				+ "path=\"res://scenes/objects/Bush.tscn\" id=\"6_bush\"]")
	# Tile rect in world px (tilemap sits at y +11).
	var x0 := BOUNDS.position.x * 50.0
	var x1 := BOUNDS.end.x * 50.0
	var y0 := BOUNDS.position.y * 50.0 + 11.0
	var y1 := BOUNDS.end.y * 50.0 + 11.0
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
	for wall in walls:
		header.append("")
		header.append("[sub_resource type=\"RectangleShape2D\" "
				+ "id=\"BoundaryShape%s\"]" % wall[0])
		header.append("size = Vector2(%d, %d)"
				% [int(wall[2].x), int(wall[2].y)])
	var lines: Array[String] = []
	lines.append_array(header)
	lines.append("")
	lines.append_array(body)
	var bush_index := 0
	for cell in BUSH_CELLS:
		if not _land.has(cell) or _water.has(cell) \
				or _solid_props.has(cell):
			continue
		bush_index += 1
		var pos := Vector2(cell.x * 50 + 25, cell.y * 50 + 36)
		lines.append("")
		lines.append("[node name=\"Bush%02d\" parent=\".\" "
				% bush_index + "instance=ExtResource(\"6_bush\")]")
		lines.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
		lines.append("scale = Vector2(0.85, 0.85)")
	lines.append("")
	lines.append("; Invisible safety walls just outside the tile rect: "
			+ "sea, lake, river, mountains and fences are the visible "
			+ "boundary, these guarantee nobody leaves the map.")
	lines.append("[node name=\"BoundaryWalls\" type=\"StaticBody2D\" "
			+ "parent=\".\"]")
	lines.append("collision_layer = 1")
	lines.append("collision_mask = 0")
	for wall in walls:
		lines.append("")
		lines.append("[node name=\"Wall%s\" type=\"CollisionShape2D\" "
				% wall[0] + "parent=\"BoundaryWalls\"]")
		lines.append("position = Vector2(%d, %d)"
				% [int(wall[1].x), int(wall[1].y)])
		lines.append("shape = SubResource(\"BoundaryShape%s\")" % wall[0])
	lines.append("")
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(_collapse_blanks(lines)))
	print("Island rebuilt: %d cells, %d bushes" % [
			tm.get_used_cells().size(), bush_index])
	return OK


func _run() -> void:
	var scene := load("res://scenes/maps/Island.tscn") as PackedScene
	if scene == null:
		push_error("Island scene failed to load")
		quit(1)
		return
	var island := scene.instantiate()
	root.add_child(island)
	var tm := island.get_node_or_null("TileMapLayer") as TileMapLayer
	if tm == null or tm.tile_set == null \
			or tm.tile_set.get_source(SRC_NATURE) == null:
		push_error("Island TileMapLayer or nature TileSet source missing")
		quit(1)
		return
	_parse_land()
	_object_cells(island, tm)
	tm.clear()
	_paint_base(tm)
	_paint_coast(tm)
	_paint_mountains(tm)
	_paint_lake_and_river(tm)
	_paint_shores(tm)
	_paint_paths(tm)
	_paint_hut(tm)
	_paint_forest(tm)
	_paint_groves_and_meadows(tm)
	_paint_border_ring(tm)
	_seal_unreachable(tm, Vector2i(0, 0))
	var err := _save_scene_text(tm, _make_backdrop(tm))
	if err != OK:
		push_error("Saving Island failed: %d" % err)
		quit(1)
		return
	quit(0)
