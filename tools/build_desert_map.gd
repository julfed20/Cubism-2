extends SceneTree
## Builds the Desert Ruins map in scenes/maps/Desert.tscn from scratch.
## Run: godot --headless --path . --script res://tools/build_desert_map.gd
##
## Third map (backlog #7): 96x60 tiles (4800x3000 px) of open sand
## around a central ruined temple (mosaic floor, carpet aisle, pillar
## rows, sarcophagi), broken ruin clusters in the corners, an oasis
## with palms in the south-east, a raiders' camp in the south-west and
## stone paths linking spawn, temple, camp and oasis. Everything is
## source 4 (desert atlas, tools/generate_desert_tiles.py) on one
## TileMapLayer so canvas batching holds. The border ring is solid
## rock/rubble/wall-cap and a Backdrop layer continues the desert 36
## tiles past the rect -- same sand mix, prop scatter and ruin
## clusters as inside, plus a rocky apron fading out from the ring --
## so the camera never sees the grey void and the BR plane flight
## (route +-880 at zoom 0.44, border ring in frame) reads as flying
## over a rocky ridge in open desert, not over the map edge.
## The builder flood-fills from the spawn and refuses to save if any
## chest, zombie anchor or portal cell is unreachable.

const BOUNDS := Rect2i(-48, -30, 96, 60)
const SRC := 4
const BACKDROP_MARGIN := 36

const T_SAND := Vector2i(0, 0)
const T_RIPPLE := Vector2i(1, 0)
const T_DUNE_SHADE := Vector2i(2, 0)
const T_CRACKED := Vector2i(3, 0)
const T_PATH := Vector2i(4, 0)
const T_FLOOR := Vector2i(5, 0)
const T_MOSAIC := Vector2i(6, 0)
const T_WATER := Vector2i(7, 0)
const T_SHORE := Vector2i(8, 0)
const T_WALL := Vector2i(0, 1)
const T_WALL_CRACKED := Vector2i(1, 1)
const T_WALL_CAP := Vector2i(2, 1)
const T_PILLAR := Vector2i(3, 1)
const T_PILLAR_BROKEN := Vector2i(4, 1)
const T_RUBBLE := Vector2i(5, 1)
const T_ROCK := Vector2i(6, 1)
const T_CACTUS := Vector2i(7, 1)
const T_PALM := Vector2i(8, 1)
const T_LINTEL := Vector2i(0, 2)
const T_STATUE := Vector2i(1, 2)
const T_SARCOPHAGUS := Vector2i(2, 2)
const T_POTS := Vector2i(3, 2)
const T_CRATES := Vector2i(4, 2)
const T_TENT := Vector2i(5, 2)
const T_CAMPFIRE := Vector2i(6, 2)
const T_BONES := Vector2i(7, 2)
const T_TUFT := Vector2i(8, 2)
const T_STEPS := Vector2i(0, 3)
const T_GOLD_FLOOR := Vector2i(1, 3)
const T_CARPET := Vector2i(2, 3)
const T_PIT := Vector2i(3, 3)
const T_PLANKS := Vector2i(4, 3)
const T_CREST := Vector2i(5, 3)
const T_PEBBLES := Vector2i(6, 3)
const T_TRACKS := Vector2i(7, 3)
const T_SIGNPOST := Vector2i(8, 3)

const SPAWN_CELL := Vector2i(0, 20)
const CHEST_CELLS: Array[Vector2i] = [
	Vector2i(-8, -16), Vector2i(7, -16), Vector2i(0, -6),
	Vector2i(24, 10), Vector2i(-32, 13), Vector2i(-38, -20),
	Vector2i(38, -20), Vector2i(14, 24),
]
const ZOMBIE_CELLS: Array[Vector2i] = [
	Vector2i(-14, 6), Vector2i(14, 6), Vector2i(-24, -8),
	Vector2i(24, -8), Vector2i(0, -22), Vector2i(-38, 8),
	Vector2i(40, 2), Vector2i(-16, 24), Vector2i(20, 24),
	Vector2i(0, 2),
]
const PORTAL_A := Vector2i(-42, -24)
const PORTAL_B := Vector2i(40, 24)
const BUSH_CELLS: Array[Vector2i] = [
	Vector2i(-13, -2), Vector2i(12, -2), Vector2i(22, 13),
	Vector2i(36, 11), Vector2i(-28, 18), Vector2i(-36, -16),
	Vector2i(34, -16), Vector2i(-20, 12), Vector2i(18, 14),
	Vector2i(-6, 14), Vector2i(8, -24), Vector2i(-24, 24),
]

var _reserved: Dictionary = {}  # feature cells scatter must avoid


func _initialize() -> void:
	_run.call_deferred()


func _hash(cell: Vector2i) -> int:
	return posmod(cell.x * 31 + cell.y * 17 + cell.x * cell.y * 7, 9973)


func _paint(tm: TileMapLayer, cell: Vector2i, tile: Vector2i) -> void:
	if BOUNDS.has_point(cell):
		tm.set_cell(cell, SRC, tile)


func _reserve(cell: Vector2i, radius: int = 1) -> void:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			_reserved[cell + Vector2i(dx, dy)] = true


func _paint_base(tm: TileMapLayer) -> void:
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in range(BOUNDS.position.x, BOUNDS.end.x):
			var cell := Vector2i(x, y)
			var h := _hash(cell) % 100
			# Diagonal dune bands sweeping NW->SE.
			var band := posmod(x + y * 2, 23)
			if band < 2:
				_paint(tm, cell, T_DUNE_SHADE)
			elif band == 2:
				_paint(tm, cell, T_CREST)
			elif h < 58:
				_paint(tm, cell, T_SAND)
			elif h < 80:
				_paint(tm, cell, T_RIPPLE)
			elif h < 86:
				_paint(tm, cell, T_CRACKED)
			elif h < 91:
				_paint(tm, cell, T_PEBBLES)
			elif h < 95:
				_paint(tm, cell, T_TUFT)
			elif h < 98:
				_paint(tm, cell, T_TRACKS)
			else:
				_paint(tm, cell, T_BONES)


func _paint_paths(tm: TileMapLayer) -> void:
	# Spawn -> temple steps (2 wide), camp <-> oasis road, portal spurs.
	for y in range(-2, 21):
		for x in [-1, 0]:
			_paint(tm, Vector2i(x, y), T_PATH)
			_reserve(Vector2i(x, y), 0)
	for x in range(-32, 25):
		for y in [19, 20]:
			if x >= -1 and x <= 0:
				continue
			_paint(tm, Vector2i(x, y), T_PATH)
			_reserve(Vector2i(x, y), 0)
	for i in range(0, 18):
		_paint(tm, Vector2i(-24 - i, -6 - i), T_PATH)
		_paint(tm, Vector2i(24 + i, -6 - i), T_PATH)
	_reserve(SPAWN_CELL, 3)


func _paint_temple(tm: TileMapLayer) -> void:
	var rect := Rect2i(-10, -18, 20, 15)  # x -10..9, y -18..-4
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			_paint(tm, Vector2i(x, y), T_FLOOR)
			_reserve(Vector2i(x, y), 0)
	# Mosaic heart + gold trim ring + carpet aisle to the south door.
	for y in range(-13, -8):
		for x in range(-3, 3):
			_paint(tm, Vector2i(x, y), T_MOSAIC)
	for x in range(-4, 4):
		_paint(tm, Vector2i(x, -14), T_GOLD_FLOOR)
		_paint(tm, Vector2i(x, -7), T_GOLD_FLOOR)
	for y in range(-7, -3):
		for x in [-1, 0]:
			_paint(tm, Vector2i(x, y), T_CARPET)
	for x in range(-2, 2):
		_paint(tm, Vector2i(x, -3), T_STEPS)
		_reserve(Vector2i(x, -3), 0)
	# Perimeter walls with doors: south 4 wide, east/west 2 wide.
	for x in range(rect.position.x, rect.end.x):
		_paint(tm, Vector2i(x, rect.position.y),
				T_WALL_CAP if _hash(Vector2i(x, -18)) % 3 == 0 else T_WALL)
		if x < -2 or x > 1:
			_paint(tm, Vector2i(x, rect.end.y - 1),
					T_WALL_CRACKED if _hash(Vector2i(x, -4)) % 4 == 0 else T_WALL)
	for y in range(rect.position.y, rect.end.y):
		if y not in [-11, -10]:
			_paint(tm, Vector2i(rect.position.x, y), T_WALL)
			_paint(tm, Vector2i(rect.end.x - 1, y), T_WALL)
	# Pillar rows, sarcophagi, statue heads, lintel over the door.
	for y in [-16, -12, -8]:
		_paint(tm, Vector2i(-7, y), T_PILLAR)
		_paint(tm, Vector2i(6, y), T_PILLAR)
	_paint(tm, Vector2i(-7, -5), T_PILLAR_BROKEN)
	_paint(tm, Vector2i(6, -5), T_PILLAR_BROKEN)
	_paint(tm, Vector2i(-5, -16), T_SARCOPHAGUS)
	_paint(tm, Vector2i(4, -16), T_SARCOPHAGUS)
	_paint(tm, Vector2i(-5, -5), T_STATUE)
	_paint(tm, Vector2i(4, -5), T_STATUE)
	_paint(tm, Vector2i(-2, -4), T_LINTEL)
	_paint(tm, Vector2i(1, -4), T_LINTEL)
	for cell in [Vector2i(-8, -15), Vector2i(7, -15), Vector2i(-8, -7),
			Vector2i(7, -7), Vector2i(-6, -11), Vector2i(5, -11)]:
		_paint(tm, cell, T_RUBBLE)
	for x in range(-8, 8):
		_paint(tm, Vector2i(x, -17), T_GOLD_FLOOR)
	_paint(tm, Vector2i(-8, -10), T_POTS)
	_paint(tm, Vector2i(7, -10), T_POTS)


func _ruin_cluster(tm: TileMapLayer, origin: Vector2i, flip: int) -> void:
	# Broken L/U walls with pillars and rubble; always left open.
	var cells: Array = [
		[0, 0, T_WALL], [1, 0, T_WALL_CRACKED], [2, 0, T_WALL],
		[4, 0, T_WALL], [5, 0, T_WALL_CAP],
		[0, 1, T_WALL], [0, 2, T_WALL_CRACKED], [5, 1, T_WALL],
		[5, 3, T_PILLAR_BROKEN], [2, 3, T_PILLAR], [3, 4, T_RUBBLE],
		[1, 4, T_POTS], [4, 5, T_RUBBLE],
	]
	for entry in cells:
		var cell := origin + Vector2i(entry[0] * flip, entry[1])
		_paint(tm, cell, entry[2])
		_reserve(cell, 1)
	for y in range(0, 6):
		for x in range(0, 6):
			var cell := origin + Vector2i(x * flip, y)
			if tm.get_cell_atlas_coords(cell) in [T_SAND, T_RIPPLE, T_DUNE_SHADE, T_CREST]:
				_paint(tm, cell, T_FLOOR)
			_reserve(cell, 0)


func _paint_oasis(tm: TileMapLayer) -> void:
	var centre := Vector2i(30, 15)
	for dy in range(-8, 9):
		for dx in range(-9, 10):
			var cell := centre + Vector2i(dx, dy)
			var dist := Vector2(dx / 1.25, dy).length() + float(_hash(cell) % 10) * 0.09
			if dist <= 5.2:
				_paint(tm, cell, T_WATER)
				_reserve(cell, 0)
			elif dist <= 6.4:
				_paint(tm, cell, T_SHORE)
				_reserve(cell, 0)
	for cell in [Vector2i(22, 9), Vector2i(38, 9), Vector2i(21, 16),
			Vector2i(39, 17), Vector2i(26, 22), Vector2i(35, 22)]:
		_paint(tm, cell, T_PALM)
		_reserve(cell, 1)


func _paint_camp(tm: TileMapLayer) -> void:
	for cell in [Vector2i(-35, 14), Vector2i(-29, 14), Vector2i(-32, 17)]:
		_paint(tm, cell, T_TENT)
		_reserve(cell, 1)
	_paint(tm, Vector2i(-32, 15), T_CAMPFIRE)
	_paint(tm, Vector2i(-34, 16), T_CRATES)
	_paint(tm, Vector2i(-30, 16), T_CRATES)
	_paint(tm, Vector2i(-27, 18), T_SIGNPOST)
	_paint(tm, Vector2i(-36, 17), T_POTS)
	for cell in [Vector2i(-32, 15), Vector2i(-34, 16), Vector2i(-30, 16),
			Vector2i(-27, 18), Vector2i(-36, 17)]:
		_reserve(cell, 1)


func _scatter(tm: TileMapLayer) -> void:
	# Cacti, rocks and rubble as cover; spacing keeps lanes honest.
	var placed: Array[Vector2i] = []
	for y in range(BOUNDS.position.y + 2, BOUNDS.end.y - 2):
		for x in range(BOUNDS.position.x + 2, BOUNDS.end.x - 2):
			var cell := Vector2i(x, y)
			if _reserved.has(cell):
				continue
			var h := _hash(cell) % 1000
			if h >= 34:
				continue
			var crowded := false
			for other in placed:
				if absi(other.x - x) <= 2 and absi(other.y - y) <= 2:
					crowded = true
					break
			if crowded:
				continue
			placed.append(cell)
			_paint(tm, cell, [T_CACTUS, T_ROCK, T_RUBBLE, T_PILLAR_BROKEN][h % 4])


func _paint_border(tm: TileMapLayer) -> void:
	for x in range(BOUNDS.position.x, BOUNDS.end.x):
		for y in [BOUNDS.position.y, BOUNDS.end.y - 1]:
			var cell := Vector2i(x, y)
			_paint(tm, cell, [T_ROCK, T_RUBBLE, T_WALL_CAP][_hash(cell) % 3])
	for y in range(BOUNDS.position.y, BOUNDS.end.y):
		for x in [BOUNDS.position.x, BOUNDS.end.x - 1]:
			var cell := Vector2i(x, y)
			_paint(tm, cell, [T_ROCK, T_RUBBLE, T_WALL_CAP][_hash(cell) % 3])
	# Patchier second ring for depth (never on reserved feature cells).
	for x in range(BOUNDS.position.x + 1, BOUNDS.end.x - 1):
		for y in [BOUNDS.position.y + 1, BOUNDS.end.y - 2]:
			var cell := Vector2i(x, y)
			if _hash(cell) % 5 < 2 and not _reserved.has(cell):
				_paint(tm, cell, [T_ROCK, T_CACTUS][_hash(cell) % 2])
	for y in range(BOUNDS.position.y + 1, BOUNDS.end.y - 1):
		for x in [BOUNDS.position.x + 1, BOUNDS.end.x - 2]:
			var cell := Vector2i(x, y)
			if _hash(cell) % 5 < 2 and not _reserved.has(cell):
				_paint(tm, cell, [T_ROCK, T_CACTUS][_hash(cell) % 2])


## Chebyshev ring distance from a cell outside BOUNDS to the rect:
## 1 for the cells hugging the border ring, growing outwards.
func _outside_distance(cell: Vector2i) -> int:
	var dx := maxi(BOUNDS.position.x - cell.x, cell.x - (BOUNDS.end.x - 1))
	var dy := maxi(BOUNDS.position.y - cell.y, cell.y - (BOUNDS.end.y - 1))
	return maxi(maxi(dx, dy), 0)


func _backdrop_ruin(backdrop: TileMapLayer, origin: Vector2i, flip: int) -> void:
	# Same broken L/U ruin language as _ruin_cluster, visual only:
	# a landmark in the open desert past the border, seen from the
	# plane, so the outside is a place and not empty filler.
	var cells: Array = [
		[0, 0, T_WALL], [1, 0, T_WALL_CRACKED], [2, 0, T_WALL],
		[4, 0, T_WALL], [5, 0, T_WALL_CAP],
		[0, 1, T_WALL], [0, 2, T_WALL_CRACKED], [5, 1, T_WALL],
		[5, 3, T_PILLAR_BROKEN], [2, 3, T_PILLAR], [3, 4, T_RUBBLE],
		[1, 4, T_POTS], [4, 5, T_RUBBLE],
	]
	for y in range(0, 6):
		for x in range(0, 6):
			var cell := origin + Vector2i(x * flip, y)
			if not BOUNDS.has_point(cell):
				backdrop.set_cell(cell, SRC, T_FLOOR)
	for entry in cells:
		var cell := origin + Vector2i(entry[0] * flip, entry[1])
		if not BOUNDS.has_point(cell):
			backdrop.set_cell(cell, SRC, entry[2])


func _make_backdrop(tm: TileMapLayer) -> TileMapLayer:
	var backdrop := TileMapLayer.new()
	backdrop.tile_set = tm.tile_set
	var ext := BOUNDS.grow(BACKDROP_MARGIN)
	# Rocky apron density by ring distance: thick against the border
	# ring, fading into open desert, so the straight solid ring
	# thickens irregularly instead of ending at a clean rectangle.
	var apron := {1: 52, 2: 36, 3: 24, 4: 15, 5: 10, 6: 7}
	var placed: Array[Vector2i] = []
	for y in range(ext.position.y, ext.end.y):
		for x in range(ext.position.x, ext.end.x):
			var cell := Vector2i(x, y)
			if BOUNDS.has_point(cell):
				continue
			# Identical base mix to _paint_base: cracked sand,
			# pebbles, tufts, tracks and bones continue past the
			# ring instead of stopping at it.
			var h := _hash(cell) % 100
			var band := posmod(x + y * 2, 23)
			var tile := T_SAND
			if band < 2:
				tile = T_DUNE_SHADE
			elif band == 2:
				tile = T_CREST
			elif h < 58:
				tile = T_SAND
			elif h < 80:
				tile = T_RIPPLE
			elif h < 86:
				tile = T_CRACKED
			elif h < 91:
				tile = T_PEBBLES
			elif h < 95:
				tile = T_TUFT
			elif h < 98:
				tile = T_TRACKS
			else:
				tile = T_BONES
			var dist := _outside_distance(cell)
			var salted := _hash(cell + Vector2i(101, 57))
			if salted % 100 < int(apron.get(dist, 0)):
				tile = [T_ROCK, T_RUBBLE, T_WALL_CAP, T_CACTUS][salted % 4]
			elif _hash(cell) % 1000 < 34:
				# Same prop scatter (density + spacing) as inside.
				var crowded := false
				for other in placed:
					if absi(other.x - x) <= 2 and absi(other.y - y) <= 2:
						crowded = true
						break
				if not crowded:
					placed.append(cell)
					tile = [T_CACTUS, T_ROCK, T_RUBBLE,
							T_PILLAR_BROKEN][_hash(cell) % 4]
			backdrop.set_cell(cell, SRC, tile)
	# Ruin landmarks past the border, inside the plane-flight frame
	# (west/east) and for the overview (north/south).
	_backdrop_ruin(backdrop, Vector2i(-58, -14), 1)
	_backdrop_ruin(backdrop, Vector2i(-57, 15), 1)
	_backdrop_ruin(backdrop, Vector2i(57, -4), -1)
	_backdrop_ruin(backdrop, Vector2i(56, 17), -1)
	_backdrop_ruin(backdrop, Vector2i(-18, -43), 1)
	_backdrop_ruin(backdrop, Vector2i(16, 39), -1)
	return backdrop


func _walkable(tm: TileMapLayer, cell: Vector2i) -> bool:
	if not BOUNDS.has_point(cell):
		return false
	var data := tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) == 0


func _check_reachable(tm: TileMapLayer) -> Array:
	var seen := {SPAWN_CELL: true}
	var queue: Array[Vector2i] = [SPAWN_CELL]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for dir in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var next: Vector2i = cell + dir
			if not seen.has(next) and _walkable(tm, next):
				seen[next] = true
				queue.append(next)
	var missing: Array = []
	for cell in CHEST_CELLS + ZOMBIE_CELLS + [PORTAL_A, PORTAL_B]:
		if not seen.has(cell):
			missing.append(cell)
	return missing


func _cell_px(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * 50 + 25, cell.y * 50 + 36)


func _save_scene(tm: TileMapLayer, backdrop: TileMapLayer) -> Error:
	var lines: Array[String] = []
	lines.append("[gd_scene format=3]")
	lines.append("")
	lines.append("[ext_resource type=\"TileSet\" uid=\"uid://cwmc3m48ueddx\" "
			+ "path=\"res://tilemaps/tileset.tres\" id=\"1_tileset\"]")
	lines.append("[ext_resource type=\"PackedScene\" "
			+ "path=\"res://scenes/objects/PlayerSpawn.tscn\" id=\"2_spawn\"]")
	lines.append("[ext_resource type=\"PackedScene\" uid=\"uid://cpr72auxao65g\" "
			+ "path=\"res://scenes/objects/Zombie.tscn\" id=\"4_zombie\"]")
	lines.append("[ext_resource type=\"PackedScene\" "
			+ "path=\"res://scenes/objects/PortalPair.tscn\" id=\"5_portals\"]")
	lines.append("[ext_resource type=\"PackedScene\" "
			+ "path=\"res://scenes/objects/Bush.tscn\" id=\"6_bush\"]")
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
		lines.append("")
		lines.append("[sub_resource type=\"RectangleShape2D\" id=\"BoundaryShape%s\"]" % wall[0])
		lines.append("size = Vector2(%d, %d)" % [int(wall[2].x), int(wall[2].y)])
	lines.append("")
	lines.append("[node name=\"Desert\" type=\"Node2D\"]")
	lines.append("")
	lines.append("; Dune backdrop past the playable rect: visual only,")
	lines.append("; no collision, so the camera never sees the grey void.")
	lines.append("[node name=\"Backdrop\" type=\"TileMapLayer\" parent=\".\"]")
	lines.append("position = Vector2(0, 11)")
	lines.append("z_index = -4")
	lines.append("tile_map_data = PackedByteArray(\"%s\")"
			% Marshalls.raw_to_base64(backdrop.tile_map_data))
	lines.append("tile_set = ExtResource(\"1_tileset\")")
	lines.append("rendering_quadrant_size = 16")
	lines.append("collision_enabled = false")
	lines.append("")
	lines.append("[node name=\"TileMapLayer\" type=\"TileMapLayer\" parent=\".\" "
			+ "groups=[\"ground_tiles\"]]")
	lines.append("tile_map_data = PackedByteArray(\"%s\")"
			% Marshalls.raw_to_base64(tm.tile_map_data))
	lines.append("rendering_quadrant_size = 16")
	lines.append("position = Vector2(0, 11)")
	lines.append("tile_set = ExtResource(\"1_tileset\")")
	lines.append("")
	lines.append("[node name=\"PlayerSpawn\" parent=\".\" instance=ExtResource(\"2_spawn\")]")
	lines.append("position = Vector2(%d, %d)"
			% [int(_cell_px(SPAWN_CELL).x), int(_cell_px(SPAWN_CELL).y)])
	for i in CHEST_CELLS.size():
		var pos := _cell_px(CHEST_CELLS[i])
		lines.append("")
		lines.append("[node name=\"ChestSpawn%d\" type=\"Marker2D\" parent=\".\" "
				% (i + 1) + "groups=[\"chest_spawn\"]]")
		lines.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
	lines.append("")
	lines.append("[node name=\"PortalPair\" parent=\".\" instance=ExtResource(\"5_portals\")]")
	lines.append("point_a = Vector2(%d, %d)"
			% [int(_cell_px(PORTAL_A).x), int(_cell_px(PORTAL_A).y)])
	lines.append("point_b = Vector2(%d, %d)"
			% [int(_cell_px(PORTAL_B).x), int(_cell_px(PORTAL_B).y)])
	for i in ZOMBIE_CELLS.size():
		var pos := _cell_px(ZOMBIE_CELLS[i])
		lines.append("")
		lines.append("[node name=\"Zombie%d\" parent=\".\" instance=ExtResource(\"4_zombie\")]"
				% (i + 1))
		lines.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
	for i in BUSH_CELLS.size():
		var pos := _cell_px(BUSH_CELLS[i])
		lines.append("")
		lines.append("[node name=\"Bush%02d\" parent=\".\" instance=ExtResource(\"6_bush\")]"
				% (i + 1))
		lines.append("position = Vector2(%d, %d)" % [int(pos.x), int(pos.y)])
		lines.append("modulate = Color(1.3, 0.65, 0.25, 1)")
		lines.append("scale = Vector2(0.85, 0.85)")
	lines.append("")
	lines.append("; Invisible safety walls just outside the tile rect.")
	lines.append("[node name=\"BoundaryWalls\" type=\"StaticBody2D\" parent=\".\"]")
	lines.append("collision_layer = 1")
	lines.append("collision_mask = 0")
	for wall in walls:
		lines.append("")
		lines.append("[node name=\"Wall%s\" type=\"CollisionShape2D\" parent=\"BoundaryWalls\"]"
				% wall[0])
		lines.append("position = Vector2(%d, %d)" % [int(wall[1].x), int(wall[1].y)])
		lines.append("shape = SubResource(\"BoundaryShape%s\")" % wall[0])
	lines.append("")
	var file := FileAccess.open("res://scenes/maps/Desert.tscn", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string("\n".join(lines))
	print("Desert built: %d cells" % tm.get_used_cells().size())
	return OK


func _run() -> void:
	var tm := TileMapLayer.new()
	tm.tile_set = load("res://tilemaps/tileset.tres") as TileSet
	if tm.tile_set == null or tm.tile_set.get_source(SRC) == null:
		push_error("Desert TileSet source 4 missing")
		quit(1)
		return
	root.add_child(tm)
	for cell in CHEST_CELLS + ZOMBIE_CELLS + BUSH_CELLS + [PORTAL_A, PORTAL_B]:
		_reserve(cell, 1)
	_paint_base(tm)
	_paint_paths(tm)
	_paint_temple(tm)
	_ruin_cluster(tm, Vector2i(-42, -24), 1)
	_ruin_cluster(tm, Vector2i(42, -24), -1)
	_ruin_cluster(tm, Vector2i(-42, 2), 1)
	_ruin_cluster(tm, Vector2i(42, -2), -1)
	_paint_oasis(tm)
	_paint_camp(tm)
	_scatter(tm)
	_paint_border(tm)
	# Feature cells must stay walkable even if scatter/border touched them.
	for cell in CHEST_CELLS + ZOMBIE_CELLS + BUSH_CELLS + [PORTAL_A, PORTAL_B, SPAWN_CELL]:
		if not _walkable(tm, cell):
			_paint(tm, cell, T_SAND)
	var missing := _check_reachable(tm)
	if not missing.is_empty():
		push_error("Desert unreachable cells: %s" % str(missing))
		quit(1)
		return
	var err := _save_scene(tm, _make_backdrop(tm))
	quit(0 if err == OK else 1)
