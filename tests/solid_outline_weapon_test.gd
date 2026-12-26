extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: owner play-test 2026-12-23, three readability fixes.
# 1. Every impassable object reads as a raised volume (shadow, warm
#    side face, light rim) — owner 2026-12-25 removed the black
#    contour everywhere; walk-through decoration gets no volume.
# 2. The held weapon draws in front of worn armor (it used to hide
#    behind the vest/helmet: WeaponPivot z 0 < armor z 1/2).
# 3. All four weapon sprites are chunky and readable in one style
#    (shotgun/rifle used to be ~7 px tall sticks on a 40x16 canvas;
#    pistol/SMG were redrawn to match at the owner's request).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena

	# --- 1. Solid outline on both maps. ---
	for map_path: String in ["res://scenes/maps/Island.tscn",
			"res://scenes/maps/City.tscn"]:
		var map_instance: Node = load(map_path).instantiate()
		arena.add_child(map_instance)
		var outline := SolidOutline.build_for_map(map_instance)
		map_instance.add_child(outline)
		_check(outline.z_index == -1,
				"%s outline z is %d, expected -1 (above tiles, below hero)"
				% [map_path, outline.z_index])
		# Island legitimately has few runtime segments now:
		# obstacle objects are iso sprites and water/shore get
		# no rim, so only hut/ruin walls remain (17 at 1.0.91).
		var min_segments := 10 if map_path.contains("Island") else 200
		_check(outline.segment_count > min_segments,
				"%s outline has only %d segments" % [map_path,
						outline.segment_count])
		_check(outline.get_child_count() > 1,
				"%s outline is not split into culling chunks" % map_path)
		# Merging must actually happen: raw perimeter edges number in
		# the thousands, merged wall runs far fewer.
		var layers: Array[TileMapLayer] = []
		for node: Node in map_instance.find_children("*", "TileMapLayer",
				true, false):
			if node.is_in_group("ground_tiles"):
				layers.append(node as TileMapLayer)
		_check(layers.size() == 1,
				"%s has %d ground tile layers" % [map_path, layers.size()])
		var raw := SolidOutline.perimeter_segments(layers, map_instance)
		_check(raw.size() > outline.segment_count,
				"%s collinear merge did nothing (%d raw, %d merged)"
				% [map_path, raw.size(), outline.segment_count])
		# No segment may run through the middle of a solid block:
		# every segment midpoint borders walkable space on at least
		# one side (sampled 2 px perpendicular to the segment — some
		# objects, like a car against a building, leave only a ~3 px
		# sliver of walkable space next to the neighbouring wall).
		var layer: TileMapLayer = layers[0]
		var interior := 0
		for chunk: Node in outline.get_children():
			for segment: Vector4 in (chunk as SolidOutline).segments:
				var a := Vector2(segment.x, segment.y)
				var b := Vector2(segment.z, segment.w)
				var normal := (b - a).normalized().orthogonal()
				# Sample along the segment (a merged wall can pass a
				# corner junction or an overlapping planter): it only
				# counts as buried if nearly all of it has solid
				# ground on both sides.
				var samples := maxi(5, int(a.distance_to(b) / 10.0))
				var buried_samples := 0
				for i in samples:
					var point := a.lerp(b, (float(i) + 0.5) / samples)
					if _is_solid(layer, point + normal * 2.0) \
							and _is_solid(layer, point - normal * 2.0):
						buried_samples += 1
				if buried_samples >= samples * 4 / 5:
					interior += 1
		_check(interior == 0,
				"%s outline has %d segments buried inside solid blocks"
				% [map_path, interior])
		map_instance.queue_free()
		await process_frame

	# Obstacle outlines are baked into the atlas around the object's
	# own silhouette (owner playtests 2026-12-23: hitbox squares and
	# runtime octagons were both "not by the texture"), and the
	# runtime layer must not draw a second contour around them.
	_check(SolidOutline.is_baked_outline_tile(3, Vector2i(0, 2)),
			"pine tile must be a baked-outline tile")
	_check(SolidOutline.is_baked_outline_tile(2, Vector2i(0, 11)),
			"city car tile must be a baked-outline tile")
	_check(not SolidOutline.is_baked_outline_tile(3, Vector2i(0, 4)),
			"hut wall keeps the runtime perimeter, not a baked border")
	for atlas_path: String in ["res://sprites/island_tiles.png",
			"res://sprites/winter/island_tiles.png"]:
		var atlas_image: Image = (load(atlas_path) as Texture2D).get_image()
		if atlas_image.is_compressed():
			atlas_image.decompress()
		var black := 0
		var shaded := 0
		for y in range(100, 150):
			for x in range(0, 50):
				var c := atlas_image.get_pixel(x, y)
				if maxf(c.r, maxf(c.g, c.b)) < 0.08:
					black += 1
				if maxf(c.r, maxf(c.g, c.b)) < 0.45:
					shaded += 1
		# Owner 2026-12-25: no black outline; the pine is an
		# isometric 3D sprite now and this tile is plain floor.
		_check(black == 0,
				"%s pine tile still has %d black outline px" % [atlas_path, black])
	var island: Node = load("res://scenes/maps/Island.tscn").instantiate()
	arena.add_child(island)
	await process_frame
	var island_layer: TileMapLayer = null
	for node: Node in island.find_children("*", "TileMapLayer", true, false):
		if node.is_in_group("ground_tiles"):
			island_layer = node as TileMapLayer
	_check(island_layer != null, "island ground layer missing")
	if island_layer != null:
		var tree_cell := Vector2i(9999, 9999)
		for cell: Vector2i in island_layer.get_used_cells():
			if island_layer.get_cell_atlas_coords(cell) == Vector2i(0, 2):
				tree_cell = cell
				break
		_check(tree_cell.x != 9999, "no pine tree cell on Island")
		if tree_cell.x != 9999:
			var outline := SolidOutline.build_for_map(island)
			var center := island_layer.map_to_local(tree_cell)
			var stray := 0
			for chunk: Node in outline.get_children():
				for segment: Vector4 in (chunk as SolidOutline).segments:
					var a := Vector2(segment.x, segment.y)
					var b := Vector2(segment.z, segment.w)
					if a.distance_to(center) < 24.0 \
							and b.distance_to(center) < 24.0:
						stray += 1
			_check(stray == 0,
					"runtime outline draws %d segments over the baked pine" % stray)
			outline.free()

	island.queue_free()
	await process_frame

	# Owner 2026-12-25: black contour removed everywhere; volume
	# (shadow + warm side face + light rim) shows collision instead.
	_check(SolidOutline.OUTLINE_COLOR.r > 0.2
			and SolidOutline.OUTLINE_COLOR.a < 0.8,
			"side face is black/opaque contour again")
	_check(SolidOutline.SHADOW_COLOR.a < 0.5
			and SolidOutline.RIM_COLOR.r > 0.9,
			"volume shadow/rim missing")
	_check(SolidOutline.OUTLINE_WIDTH >= 4.0,
			"side face too thin to read on a phone")
	# Owner 2026-12-25 "еще объемнее": full-solid blocks extrude a
	# real textured face along their south/east perimeter, and
	# obstacle-object tiles carry the extrusion baked into the
	# atlas (lifted top, dark frontal face band at the tile base).
	_check(SolidOutline.FACE_HEIGHT >= 12.0,
			"extruded face height %f too flat" % SolidOutline.FACE_HEIGHT)
	_check(SolidOutline.FACE_TEXTURE != null
			and SolidOutline.FACE_TEXTURE_WINTER != null,
			"wall face textures missing")
	for map_path: String in ["res://scenes/maps/Island.tscn",
			"res://scenes/maps/City.tscn",
			"res://scenes/maps/Desert.tscn"]:
		var inst: Node = load(map_path).instantiate()
		arena.add_child(inst)
		var face_outline := SolidOutline.build_for_map(inst)
		var min_faces := 5 if map_path.contains("Island") else 20
		_check(face_outline.face_count > min_faces,
				"%s extruded only %d wall faces"
				% [map_path, face_outline.face_count])
		face_outline.free()
		inst.queue_free()
		await process_frame
	# Isometric 3D obstacles (owner 2026-12-25, rejecting the
	# extruded pixel tiles): obstacle atlas tiles are plain floor
	# now, the object is an iso-render sprite from sprites/iso/.
	# The iso frame must carry a real object (opaque, tall, no
	# magenta screen left, no near-black contour).
	for tile_spec: Array in [
			["res://sprites/island_tiles.png", Vector2i(0, 2)],
			["res://sprites/winter/island_tiles.png", Vector2i(0, 2)],
			["res://sprites/city_tiles.png", Vector2i(0, 11)],
			["res://sprites/desert_tiles.png", Vector2i(7, 1)]]:
		var img: Image = (load(tile_spec[0]) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		var cell: Vector2i = tile_spec[1]
		var black_px := 0
		for y in range(0, 50):
			for x in range(0, 50):
				var c := img.get_pixel(cell.x * 50 + x, cell.y * 50 + y)
				if maxf(c.r, maxf(c.g, c.b)) < 0.09:
					black_px += 1
		_check(black_px == 0,
				"%s tile %s floor has %d near-black px"
				% [tile_spec[0], cell, black_px])
	for iso_path: String in ["res://sprites/iso/island.png",
			"res://sprites/winter/iso/island.png",
			"res://sprites/iso/city.png",
			"res://sprites/winter/iso/city.png",
			"res://sprites/iso/desert.png"]:
		var iso_img: Image = (load(iso_path) as Texture2D).get_image()
		if iso_img.is_compressed():
			iso_img.decompress()
		var opaque := 0
		var magenta := 0
		for y in range(0, iso_img.get_height(), 2):
			for x in range(0, iso_img.get_width(), 2):
				var c := iso_img.get_pixel(x, y)
				if c.a > 0.6:
					opaque += 1
					if c.r > 0.78 and c.g < 0.31 and c.b > 0.78:
						magenta += 1
		_check(opaque > 4000,
				"%s iso atlas nearly empty (%d opaque samples)"
				% [iso_path, opaque])
		_check(magenta == 0,
				"%s iso atlas still has %d magenta screen px"
				% [iso_path, magenta])
	# Every obstacle tile maps to an iso frame, and building a map
	# places hundreds of y-sorted iso sprites under Entities.
	_check(IsoObstacles.frame_for(3, Vector2i(0, 2)) == 0,
			"pine tile must map to iso frame 0")
	_check(IsoObstacles.frame_for(2, Vector2i(0, 11)) == 20,
			"city car tile must map to iso frame 20")
	_check(IsoObstacles.frame_for(4, Vector2i(7, 1)) == 4,
			"desert cactus tile must map to iso frame 4")
	for map_path: String in ["res://scenes/maps/Island.tscn",
			"res://scenes/maps/City.tscn",
			"res://scenes/maps/Desert.tscn"]:
		var inst: Node = load(map_path).instantiate()
		arena.add_child(inst)
		var entities := Node2D.new()
		arena.add_child(entities)
		var placed := IsoObstacles.build_for_map(inst, entities)
		_check(placed > 200,
				"%s placed only %d iso obstacles" % [map_path, placed])
		_check(entities.y_sort_enabled,
				"%s entities must y-sort iso obstacles" % map_path)
		entities.free()
		inst.queue_free()
		await process_frame

	# Visual debts 2026-12-25 (tools/rootring_visual_debts.py):
	# desert walls are sandstone block tops without near-black
	# ink, city lawn is textured (not flat bright green), island
	# foam is aqua again, dense pines get an iso pine per cell,
	# and water/shore tiles get no runtime platform rectangle.
	_check(IsoObstacles.frame_for(3, Vector2i(4, 5)) == 0,
			"dense pines must map to the iso pine frame")
	_check(SolidOutline.is_baked_outline_tile(3, Vector2i(4, 5)),
			"dense pines must not get a runtime rectangle")
	_check(SolidOutline.is_water_tile(3, Vector2i(3, 6)),
			"foam tile must count as water (no rim/face)")
	_check(SolidOutline.is_water_tile(3, Vector2i(5, 8)),
			"row-8 deep variant must count as water")
	_check(SolidOutline.is_water_tile(4, Vector2i(7, 0)),
			"desert oasis must count as water")
	_check(not SolidOutline.is_water_tile(3, Vector2i(0, 7)),
			"grass must not count as water")
	_check(SolidOutline.RIM_COLOR.a <= 0.45,
			"rim is a crisp drawn rectangle again")
	var desert_img: Image = (load("res://sprites/desert_tiles.png")
			as Texture2D).get_image()
	if desert_img.is_compressed():
		desert_img.decompress()
	for wall_x: int in [0, 1, 2]:
		var ink := 0
		for y in range(50):
			for x in range(50):
				var c := desert_img.get_pixel(wall_x * 50 + x, 50 + y)
				if maxf(c.r, maxf(c.g, c.b)) < 0.10:
					ink += 1
		_check(ink == 0,
				"desert wall (%d,1) has %d near-black px" % [wall_x, ink])
	var city_img: Image = (load("res://sprites/city_tiles.png")
			as Texture2D).get_image()
	if city_img.is_compressed():
		city_img.decompress()
	var lawn_min := 1.0
	var lawn_max := 0.0
	for lawn_x: int in range(8):
		var total := 0.0
		var total_sq := 0.0
		for y in range(50):
			for x in range(50):
				var c := city_img.get_pixel(lawn_x * 50 + x, 300 + y)
				var v := (c.r + c.g + c.b) / 3.0
				total += v
				total_sq += v * v
		var mean := total / 2500.0
		var variance := total_sq / 2500.0 - mean * mean
		_check(variance > 0.0008,
				"city lawn (%d,6) is flat again (var %f)"
				% [lawn_x, variance])
		lawn_min = minf(lawn_min, mean)
		lawn_max = maxf(lawn_max, mean)
	_check(lawn_max - lawn_min < 0.06,
			"city lawn variants checkerboard (%f..%f)"
			% [lawn_min, lawn_max])
	var island_img: Image = (load("res://sprites/island_tiles.png")
			as Texture2D).get_image()
	if island_img.is_compressed():
		island_img.decompress()
	var foam_total := Color(0, 0, 0)
	for y in range(50):
		for x in range(50):
			foam_total += island_img.get_pixel(150 + x, 300 + y)
	var foam_mean := foam_total / 2500.0
	_check(foam_mean.b > foam_mean.r + 0.08,
			"island foam is grass-green again (%s)" % foam_mean)

	# Visual debts v2 2026-12-26: city bark roofs carried a faint
	# light grid (border ~5/255 brighter than the tile mean) and
	# desert sand variants checkerboarded / repeated one motif
	# stamp.  Borders must sit at the tile mean, sand means must
	# match, motif stamps must differ.
	for roof_x: int in range(9):
		var roof_total := 0.0
		var border_total := 0.0
		var border_n := 0
		for y in range(50):
			for x in range(50):
				var c := city_img.get_pixel(roof_x * 50 + x, 50 + y)
				var v := (c.r + c.g + c.b) / 3.0
				roof_total += v
				if x == 0 or y == 0 or x == 49 or y == 49:
					border_total += v
					border_n += 1
		var gap := border_total / border_n - roof_total / 2500.0
		_check(gap < 0.012,
				"city roof (%d,1) light grid is back (gap %f)"
				% [roof_x, gap])
	var sand_min := 1.0
	var sand_max := 0.0
	for sand_tile: Vector2i in [Vector2i(0, 0), Vector2i(1, 0),
			Vector2i(2, 0), Vector2i(3, 0), Vector2i(8, 0),
			Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3),
			Vector2i(7, 2), Vector2i(8, 2), Vector2i(1, 3)]:
		var sand_total := 0.0
		for y in range(50):
			for x in range(50):
				var c := desert_img.get_pixel(
						sand_tile.x * 50 + x, sand_tile.y * 50 + y)
				sand_total += (c.r + c.g + c.b) / 3.0
		var sand_mean := sand_total / 2500.0
		sand_min = minf(sand_min, sand_mean)
		sand_max = maxf(sand_max, sand_mean)
	_check(sand_max - sand_min < 0.032,
			"desert sand variants checkerboard (%f..%f)"
			% [sand_min, sand_max])
	var stamp_diff := 0.0
	for y in range(50):
		for x in range(50):
			var a := desert_img.get_pixel(150 + x, 50 + y)
			var b := desert_img.get_pixel(200 + x, 50 + y)
			stamp_diff += absf(a.r - b.r) + absf(a.g - b.g) \
					+ absf(a.b - b.b)
	_check(stamp_diff / 2500.0 > 0.04,
			"desert motif stamps identical again (%f)"
			% (stamp_diff / 2500.0))

	# Visual debts v3 2026-12-26: winter city street checkerboarded
	# with hard-edged pure-white snow blobs (winterized markings /
	# sidewalk) and snow roofs were flat white rectangles.  Street
	# tiles must carry almost no near-white pixels, roofs must sit
	# at shadowed-snow luminance.
	var winter_city_img: Image = (load(
			"res://sprites/winter/city_tiles.png")
			as Texture2D).get_image()
	if winter_city_img.is_compressed():
		winter_city_img.decompress()
	for street_y: int in [0, 4]:
		for street_x: int in range(9):
			var white := 0
			for y in range(50):
				for x in range(50):
					var c := winter_city_img.get_pixel(
							street_x * 50 + x, street_y * 50 + y)
					if (c.r + c.g + c.b) / 3.0 > 0.88:
						white += 1
			_check(white < 50,
					"winter city (%d,%d) white-blob px %d"
					% [street_x, street_y, white])
	for snow_roof_x: int in range(9):
		var snow_total := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_city_img.get_pixel(
						snow_roof_x * 50 + x, 100 + y)
				snow_total += (c.r + c.g + c.b) / 3.0
		_check(snow_total / 2500.0 < 0.89,
				"winter city snow roof (%d,2) blank white (%f)"
				% [snow_roof_x, snow_total / 2500.0])

	# Visual debts v6 2026-12-26: winter city plain-asphalt
	# stamp rows (5, 10-12) were one identical tile with a hard
	# white bird-shaped snow blob repeated every 50 px -- the
	# floor checkerboard in the iso frame.  Stamp tiles must
	# carry almost no bright pixels and must differ from each
	# other; snow lawn must not glare against the asphalt.
	var stamp_first: Array = []
	var stamp_is_first := true
	for stamp_y: int in [5, 10, 11, 12]:
		for stamp_x: int in range(9):
			if stamp_x == 6 and stamp_y == 12:
				continue
			var bright := 0
			var v6_stamp_diff := 0.0
			for y in range(50):
				for x in range(50):
					var c := winter_city_img.get_pixel(
							stamp_x * 50 + x, stamp_y * 50 + y)
					if (c.r + c.g + c.b) / 3.0 > 0.67:
						bright += 1
					if stamp_is_first:
						stamp_first.append(c)
					else:
						var a: Color = stamp_first[y * 50 + x]
						v6_stamp_diff += absf(a.r - c.r) \
								+ absf(a.g - c.g) + absf(a.b - c.b)
			stamp_is_first = false
			_check(bright < 125,
					"winter city stamp (%d,%d) white motif px %d"
					% [stamp_x, stamp_y, bright])
			if v6_stamp_diff > 0.0:
				_check(v6_stamp_diff / 2500.0 > 0.03,
						"winter city stamp (%d,%d) identical again (%f)"
						% [stamp_x, stamp_y, v6_stamp_diff / 2500.0])
	for lawn_x: int in range(8):
		var lawn_total := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_city_img.get_pixel(
						lawn_x * 50 + x, 300 + y)
				lawn_total += (c.r + c.g + c.b) / 3.0
		_check(lawn_total / 2500.0 < 0.80,
				"winter city snow lawn (%d,6) glares (%f)"
				% [lawn_x, lawn_total / 2500.0])

	# Visual debts v9 2026-12-26: snow-lawn plazas sat at
	# ~194 lum against ~72 asphalt -- pale checker squares
	# dotted with hard brown tuft speckles.  Shadowed snow
	# now: mean in a narrow band well under the old glare,
	# almost no brown speckle pixels, texture alive.
	for lawn_x: int in range(8):
		var lawn_total := 0.0
		var lawn_sq := 0.0
		var brown := 0
		for y in range(50):
			for x in range(50):
				var c := winter_city_img.get_pixel(
						lawn_x * 50 + x, 300 + y)
				var v := (c.r + c.g + c.b) / 3.0
				lawn_total += v
				lawn_sq += v * v
				if c.r > c.b + 0.10 and v < 0.63:
					brown += 1
		var lawn_mean := lawn_total / 2500.0
		var lawn_std := sqrt(maxf(
				lawn_sq / 2500.0 - lawn_mean * lawn_mean, 0.0))
		_check(lawn_mean > 0.50 and lawn_mean < 0.65,
				"winter city snow lawn (%d,6) v9 mean (%f)"
				% [lawn_x, lawn_mean])
		_check(brown < 15,
				"winter city snow lawn (%d,6) brown speckle px %d"
				% [lawn_x, brown])
		_check(lawn_std > 0.02,
				"winter city snow lawn (%d,6) flat again (%f)"
				% [lawn_x, lawn_std])

	# Visual debts v10 2026-12-26: desert temple walls/cap
	# (0..2,1) were flat orange procedural brick, and tile
	# (2,2) carried a cyan chroma strip visible in game.
	# Textured sandstone now: inner variance alive, no cyan.
	for wall_x: int in [0, 1, 2]:
		var wall_total := 0.0
		var wall_sq := 0.0
		for y in range(6, 44):
			for x in range(6, 44):
				var c := desert_img.get_pixel(
						wall_x * 50 + x, 50 + y)
				var v := (c.r + c.g + c.b) / 3.0
				wall_total += v
				wall_sq += v * v
		var wall_mean := wall_total / 1444.0
		var wall_std := sqrt(maxf(
				wall_sq / 1444.0 - wall_mean * wall_mean, 0.0))
		_check(wall_std > 0.04,
				"desert wall (%d,1) flat again (%f)"
				% [wall_x, wall_std])
	var cyan_px := 0
	for y in range(50):
		for x in range(50):
			var c := desert_img.get_pixel(100 + x, 100 + y)
			if c.g > 0.70 and c.b > 0.43 and c.r < 0.31:
				cyan_px += 1
	_check(cyan_px == 0, "desert (2,2) cyan strip is back (%d px)"
			% cyan_px)

	# Visual debts v11 2026-12-26: the winter island floor
	# was bleached flat near-white (mean lum 246, std ~2) --
	# a white void, unlike the shadowed winter city.  Ground
	# variants must sit in a narrow shadow-snow band with
	# alive texture and no near-white px; the shore row must
	# carry no hard white blotches; the dense-pine floor
	# must sit darker than the open ground.
	var winter_island_img: Image = (load(
			"res://sprites/winter/island_tiles.png")
			as Texture2D).get_image()
	if winter_island_img.is_compressed():
		winter_island_img.decompress()
	for ground_y: int in [2, 9, 12]:
		for ground_x: int in range(9):
			var g_total := 0.0
			var g_sq := 0.0
			var g_white := 0
			for y in range(50):
				for x in range(50):
					var c := winter_island_img.get_pixel(
							ground_x * 50 + x,
							ground_y * 50 + y)
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					g_total += v
					g_sq += v * v
					if v > 0.87:
						g_white += 1
			var g_mean := g_total / 2500.0
			var g_std := sqrt(maxf(
					g_sq / 2500.0 - g_mean * g_mean, 0.0))
			_check(g_mean > 0.62 and g_mean < 0.79,
					"winter island ground (%d,%d) mean (%f)"
					% [ground_x, ground_y, g_mean])
			_check(g_std > 0.018,
					"winter island ground (%d,%d) flat (%f)"
					% [ground_x, ground_y, g_std])
			_check(g_white < 25,
					"winter island ground (%d,%d) white px %d"
					% [ground_x, ground_y, g_white])
	var shore_white := 0
	for y in range(50):
		for x in range(450):
			var c := winter_island_img.get_pixel(x, 50 + y)
			if 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.87:
				shore_white += 1
	_check(shore_white < 225,
			"winter island shore white blotches (%d px)"
			% shore_white)
	var dense_total := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(
					200 + x, 250 + y)
			dense_total += 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
	_check(dense_total / 2500.0 < 0.66,
			"winter island dense-pine floor glares (%f)"
			% (dense_total / 2500.0))

	# Visual debts v12 2026-12-26: winter foam/ice (3,6)
	# was the one tile v11 spared -- flat near-white (mean
	# lum 239) with green speckles, a glaring strip along
	# the south shore against the shadow snow.  It must
	# stay ice lace: mean between snow and the old bleach,
	# blue-dominant, alive texture, almost no near-white
	# px, no green-dominant speckles.
	var wfoam_total := 0.0
	var wfoam_sq := 0.0
	var wfoam_white := 0
	var wfoam_green := 0
	var wfoam_rgb := Color(0, 0, 0)
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(150 + x, 300 + y)
			var v := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			wfoam_total += v
			wfoam_sq += v * v
			wfoam_rgb += c
			if v > 0.87:
				wfoam_white += 1
			if c.g > c.r + 0.098 and c.b < c.g:
				wfoam_green += 1
	var wfoam_mean_v := wfoam_total / 2500.0
	var wfoam_std := sqrt(maxf(
			wfoam_sq / 2500.0 - wfoam_mean_v * wfoam_mean_v, 0.0))
	wfoam_rgb /= 2500.0
	_check(wfoam_mean_v > 0.68 and wfoam_mean_v < 0.73,
			"winter foam mean glares or sinks (%f)" % wfoam_mean_v)
	_check(wfoam_std > 0.023,
			"winter foam flat (%f)" % wfoam_std)
	_check(wfoam_white < 50,
			"winter foam white px %d" % wfoam_white)
	_check(wfoam_rgb.b > wfoam_rgb.r + 0.13,
			"winter foam not blue ice (%s)" % wfoam_rgb)
	_check(wfoam_green == 0,
			"winter foam green speckles %d" % wfoam_green)

	# Visual debts v13 2026-12-26: winter dirt/mound/dock/
	# cliff/rock tiles were raw brown checker squares
	# (means 86-128, up to 76% brown px) against the
	# shadow snow, with hard white blotches.  They must
	# stay frozen snow-dusted earth: almost no raw-brown
	# px, dirt/dock means lifted but still darker than
	# open snow, no white chunks; bark row 4 stays dark.
	var earth_tiles := [Vector2i(0, 0), Vector2i(1, 0),
			Vector2i(2, 0), Vector2i(7, 0), Vector2i(8, 0),
			Vector2i(6, 3), Vector2i(1, 6), Vector2i(2, 6),
			Vector2i(4, 6), Vector2i(7, 6), Vector2i(4, 7)]
	for earth_tile: Vector2i in earth_tiles:
		var brown := 0
		var white := 0
		var total := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						earth_tile.x * 50 + x,
						earth_tile.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
				total += v
				if c.r - c.b > 0.098 and c.r > c.g and v < 0.63:
					brown += 1
				if v > 0.87:
					white += 1
		_check(brown < 150,
				"winter earth %s raw brown px %d"
				% [earth_tile, brown])
		_check(white < 25,
				"winter earth %s white px %d"
				% [earth_tile, white])
		if earth_tile in [Vector2i(1, 0), Vector2i(2, 0),
				Vector2i(7, 0), Vector2i(8, 0),
				Vector2i(4, 6), Vector2i(4, 7)]:
			var mean_v := total / 2500.0
			_check(mean_v > 0.44 and mean_v < 0.64,
					"winter dirt/dock %s mean (%f)"
					% [earth_tile, mean_v])
	var bark_total := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(200 + x, 200 + y)
			bark_total += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
	_check(bark_total / 2500.0 < 0.37,
			"winter bark row lost obstacle dark (%f)"
			% (bark_total / 2500.0))

	# Visual debts v14 2026-12-26: the winter shore row and
	# pond tiles still carried summer -- saturated teal
	# water, dark-green grass remnants, flat grey stamp
	# blobs -- against the shadow snow.  They must stay
	# frozen: almost no green-dominant or over-saturated
	# px, no flat grey stamps, shore means in the snow
	# band; cliff grey rock (4,6) stays grey.
	var shore_tiles: Array = []
	for shore_x: int in range(9):
		shore_tiles.append(Vector2i(shore_x, 1))
	shore_tiles.append_array([Vector2i(3, 0), Vector2i(4, 0),
			Vector2i(6, 0)])
	for shore_tile: Vector2i in shore_tiles:
		var green := 0
		var saturated := 0
		var grey := 0
		var shore_total := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						shore_tile.x * 50 + x,
						shore_tile.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				shore_total += v
				var mx := maxf(c.r, maxf(c.g, c.b))
				var sat := (mx - minf(c.r, minf(c.g, c.b))) \
						/ maxf(mx, 0.004)
				if c.g > c.r + 0.098 and c.g >= c.b - 0.02:
					green += 1
				if sat > 0.30 and v < 0.78:
					saturated += 1
				if sat < 0.08 and v > 0.37 and v < 0.73:
					grey += 1
		_check(green < 25,
				"winter shore %s summer green px %d"
				% [shore_tile, green])
		_check(saturated < 50,
				"winter shore %s open teal water px %d"
				% [shore_tile, saturated])
		_check(grey < 75,
				"winter shore %s grey stamp px %d"
				% [shore_tile, grey])
		if shore_tile.y == 1:
			var shore_mean := shore_total / 2500.0
			_check(shore_mean > 0.59 and shore_mean < 0.73,
					"winter shore %s mean (%f)"
					% [shore_tile, shore_mean])
	var cliff_grey := 0
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(200 + x, 300 + y)
			var v := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			var mx := maxf(c.r, maxf(c.g, c.b))
			var sat := (mx - minf(c.r, minf(c.g, c.b))) \
					/ maxf(mx, 0.004)
			if sat < 0.10 and v > 0.35 and v < 0.67:
				cliff_grey += 1
	_check(cliff_grey > 625,
			"winter cliff grey rock lost (%d px)" % cliff_grey)

	# Visual debts v15 2026-12-26: the backdrop ocean deep
	# group (deep/sparkle/glint/ripple) was bright flat
	# cyan tiling the winter sea as a checkerboard, foam
	# was saturated cyan, and the sand mound (0,0) repeated
	# as grey-brown blobs in rows.  Sea must stay frozen
	# blue-grey ice darker than shore/snow with no cyan
	# px, foam bright desaturated lace, sand a faint drift
	# (snow-band mean, low spread).
	for sea_tile: Vector2i in [Vector2i(3, 0), Vector2i(4, 0),
			Vector2i(4, 8), Vector2i(5, 8)]:
		var sea_total := 0.0
		var sea_sq := 0.0
		var cyan := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						sea_tile.x * 50 + x,
						sea_tile.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				sea_total += v
				sea_sq += v * v
				var mx := maxf(c.r, maxf(c.g, c.b))
				var sat := (mx - minf(c.r, minf(c.g, c.b))) \
						/ maxf(mx, 0.004)
				if sat > 0.30:
					cyan += 1
		var sea_mean := sea_total / 2500.0
		var sea_std := sqrt(maxf(
				sea_sq / 2500.0 - sea_mean * sea_mean, 0.0))
		_check(sea_mean > 0.47 and sea_mean < 0.59,
				"winter sea %s mean (%f)"
				% [sea_tile, sea_mean])
		_check(cyan < 50,
				"winter sea %s cyan px %d"
				% [sea_tile, cyan])
		_check(sea_std > 0.012,
				"winter sea %s flat (%f)"
				% [sea_tile, sea_std])
	# Visual debts v16 2026-12-26: the lake lily tiles
	# (6,8)/(7,8) were the last summer water in the winter
	# island -- bright cyan squares with green pads and a
	# pink flower inside the frozen lake.  They must stay
	# lake ice: mean a step above the deep group, no
	# saturated cyan px, no summer-green px, motif grain
	# kept (not flattened to plain ice).
	for lily_tile: Vector2i in [Vector2i(6, 8),
			Vector2i(7, 8)]:
		var lily_total := 0.0
		var lily_sq := 0.0
		var lily_cyan := 0
		var lily_green := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						lily_tile.x * 50 + x,
						lily_tile.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				lily_total += v
				lily_sq += v * v
				var mx := maxf(c.r, maxf(c.g, c.b))
				var sat := (mx - minf(c.r, minf(c.g, c.b))) \
						/ maxf(mx, 0.004)
				if sat > 0.30:
					lily_cyan += 1
				if c.g > c.r + 0.098 and c.g >= c.b - 0.02:
					lily_green += 1
		var lily_mean := lily_total / 2500.0
		var lily_std := sqrt(maxf(
				lily_sq / 2500.0 - lily_mean * lily_mean, 0.0))
		_check(lily_mean > 0.54 and lily_mean < 0.64,
				"winter lily %s mean (%f)"
				% [lily_tile, lily_mean])
		_check(lily_cyan < 50,
				"winter lily %s cyan px %d"
				% [lily_tile, lily_cyan])
		_check(lily_green < 25,
				"winter lily %s summer green px %d"
				% [lily_tile, lily_green])
		_check(lily_std > 0.016,
				"winter lily %s motif flattened (%f)"
				% [lily_tile, lily_std])
	# Visual debts v17 2026-12-26: the winter shore row
	# read as ragged stamped squares -- rectangular frame
	# outline, speckle dots, hard waterline, sand and
	# water both pale.  Rebuilt from summer semantics:
	# shadow snow / darker ice / frost pads.  Shore tiles
	# must stay textured with a real value step (std) and
	# no saturated summer px; the root/driftwood stamps
	# (1,6)/(2,6) must fade to snow at the border; the
	# dense-pine floor (4,5) is textured shadow snow.
	for shore_x in range(9):
		var shore_total := 0.0
		var shore_sq := 0.0
		var shore_sat := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						shore_x * 50 + x, 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				shore_total += v
				shore_sq += v * v
				var mx := maxf(c.r, maxf(c.g, c.b))
				var sat := (mx - minf(c.r, minf(c.g, c.b))) \
						/ maxf(mx, 0.004)
				if sat > 0.30:
					shore_sat += 1
		var shore_mean := shore_total / 2500.0
		var shore_std := sqrt(maxf(
				shore_sq / 2500.0 - shore_mean * shore_mean, 0.0))
		_check(shore_mean > 0.56 and shore_mean < 0.70,
				"winter shore v17 (%d,1) mean (%f)"
				% [shore_x, shore_mean])
		_check(shore_std > 0.030,
				"winter shore v17 (%d,1) flat (%f)"
				% [shore_x, shore_std])
		_check(shore_sat < 50,
				"winter shore v17 (%d,1) saturated px %d"
				% [shore_x, shore_sat])
	for stamp_tile: Vector2i in [Vector2i(1, 6),
			Vector2i(2, 6), Vector2i(4, 5)]:
		var stamp_total := 0.0
		var stamp_sq := 0.0
		var border_total := 0.0
		var border_n := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						stamp_tile.x * 50 + x,
						stamp_tile.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				stamp_total += v
				stamp_sq += v * v
				if x == 0 or y == 0 or x == 49 or y == 49:
					border_total += v
					border_n += 1
		var stamp_mean := stamp_total / 2500.0
		var stamp_std := sqrt(maxf(
				stamp_sq / 2500.0 - stamp_mean * stamp_mean, 0.0))
		if stamp_tile == Vector2i(4, 5):
			_check(stamp_mean > 0.55 and stamp_mean < 0.67,
					"winter pine floor mean (%f)" % stamp_mean)
			_check(stamp_std > 0.015,
					"winter pine floor flat (%f)" % stamp_std)
		else:
			_check(border_total / border_n > 0.64,
					"winter stamp %s border not snow (%f)"
					% [stamp_tile, border_total / border_n])
			_check(stamp_mean > 0.58 and stamp_mean < 0.72,
					"winter stamp %s mean (%f)"
					% [stamp_tile, stamp_mean])
	var sand_total := 0.0
	var sand_sq := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(x, y)
			var v := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			sand_total += v
			sand_sq += v * v
	var sand_mean := sand_total / 2500.0
	var sand_std := sqrt(maxf(
			sand_sq / 2500.0 - sand_mean * sand_mean, 0.0))
	_check(sand_mean > 0.65 and sand_mean < 0.74,
			"winter sand mound mean (%f)" % sand_mean)
	_check(sand_std < 0.035,
			"winter sand mound stamp back (%f)" % sand_std)

	# Visual debts v18 2026-12-26: the last hard-white
	# winter stamps -- dirt/cliff/dock/rock blotches,
	# decor row 3 white circles, bark row 4 white window
	# and dotted columns.  Bright stamps are feathered
	# shadow-snow drifts / a dim warm glow now; bark
	# stays dark (obstacle reading).
	for earth_tile: Vector2i in [Vector2i(1, 0),
			Vector2i(2, 0), Vector2i(7, 0), Vector2i(8, 0),
			Vector2i(4, 6), Vector2i(7, 6), Vector2i(4, 7)]:
		var earth_white := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						earth_tile.x * 50 + x,
						earth_tile.y * 50 + y)
				if 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b > 0.78:
					earth_white += 1
		_check(earth_white < 25,
				"winter earth v18 %s white px %d"
				% [earth_tile, earth_white])
	for decor_x in range(9):
		var decor_white := 0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						decor_x * 50 + x, 150 + y)
				if 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b > 0.80:
					decor_white += 1
		_check(decor_white < 25,
				"winter decor v18 (%d,3) white px %d"
				% [decor_x, decor_white])
	for bark_x in range(8):
		var bark_white := 0
		var bark_v18_total := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						bark_x * 50 + x, 200 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				bark_v18_total += v
				if v > 0.69:
					bark_white += 1
		_check(bark_white < 25,
				"winter bark v18 (%d,4) white px %d"
				% [bark_x, bark_white])
		_check(bark_v18_total / 2500.0 < 0.45,
				"winter bark v18 (%d,4) mean (%f)"
				% [bark_x, bark_v18_total / 2500.0])

	# Visual debts v19 2026-12-26: snow-ground row 14
	# kept the summer flower clusters as hard white dot
	# clumps (up to 119 px >200) and (5,0) white grass
	# dots against the shadow snow; the root patch (1,6)
	# read as a flat tan disc (895 warm px).  Dots are
	# dissolved snow drifts now, the root is a frosted
	# blue-grey silhouette under snow, no warm px.
	for snow_tile_v19: Vector2i in [Vector2i(5, 0),
			Vector2i(0, 14), Vector2i(1, 14),
			Vector2i(2, 14), Vector2i(3, 14),
			Vector2i(4, 14), Vector2i(5, 14),
			Vector2i(6, 14), Vector2i(7, 14),
			Vector2i(8, 14)]:
		var snow_white_v19 := 0
		var snow_total_v19 := 0.0
		var snow_sq_v19 := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_island_img.get_pixel(
						snow_tile_v19.x * 50 + x,
						snow_tile_v19.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				snow_total_v19 += v
				snow_sq_v19 += v * v
				if v > 0.78:
					snow_white_v19 += 1
		var snow_mean_v19 := snow_total_v19 / 2500.0
		var snow_std_v19 := sqrt(maxf(
				snow_sq_v19 / 2500.0
				- snow_mean_v19 * snow_mean_v19, 0.0))
		_check(snow_white_v19 < 25,
				"winter snow v19 %s white px %d"
				% [snow_tile_v19, snow_white_v19])
		_check(snow_mean_v19 > 0.66 and snow_mean_v19 < 0.73,
				"winter snow v19 %s mean (%f)"
				% [snow_tile_v19, snow_mean_v19])
		_check(snow_std_v19 > 0.018,
				"winter snow v19 %s flat (%f)"
				% [snow_tile_v19, snow_std_v19])
	var root_warm_v19 := 0
	var root_total_v19 := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(
					50 + x, 300 + y)
			root_total_v19 += 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
			if c.r > c.b + 0.02:
				root_warm_v19 += 1
	_check(root_warm_v19 < 25,
			"winter root v19 warm px %d" % root_warm_v19)
	_check(root_total_v19 / 2500.0 > 0.62
			and root_total_v19 / 2500.0 < 0.72,
			"winter root v19 mean (%f)"
			% (root_total_v19 / 2500.0))

	# Visual debts v20 2026-12-26: winter foam/ice (3,6)
	# was the last glare in the winter island atlas --
	# mean 187.5 against the shadow snow 177, 292 px
	# over 200, hard white crescents repeating along the
	# shore.  It must stay just above the snow, bluer,
	# lace texture alive, no white crescents.
	var foam_white_v20 := 0
	var foam_total_v20 := 0.0
	var foam_sq_v20 := 0.0
	var foam_rgb_v20 := Color(0, 0, 0)
	for y in range(50):
		for x in range(50):
			var c := winter_island_img.get_pixel(
					150 + x, 300 + y)
			var v := 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
			foam_total_v20 += v
			foam_sq_v20 += v * v
			foam_rgb_v20 += c
			if v > 0.78:
				foam_white_v20 += 1
	var foam_mean_v20 := foam_total_v20 / 2500.0
	var foam_std_v20 := sqrt(maxf(
			foam_sq_v20 / 2500.0
			- foam_mean_v20 * foam_mean_v20, 0.0))
	foam_rgb_v20 /= 2500.0
	_check(foam_white_v20 < 25,
			"winter foam v20 white px %d" % foam_white_v20)
	_check(foam_mean_v20 > 0.68 and foam_mean_v20 < 0.73,
			"winter foam v20 mean (%f)" % foam_mean_v20)
	_check(foam_std_v20 > 0.023,
			"winter foam v20 flat (%f)" % foam_std_v20)
	_check(foam_rgb_v20.b > foam_rgb_v20.r + 0.11,
			"winter foam v20 not blue ice (%s)"
			% foam_rgb_v20)


	# Visual debts v21 2026-12-26: the desert was the one
	# map with no winter twin -- no atlas, no iso sheet,
	# no swap -- so the winter event played on orange
	# sand with an open teal oasis.  The winter desert
	# must stay winter: snow ground in the island band,
	# frozen oasis, almost no warm sand px, no white
	# glare, pit still dark, swaps wired.
	_check(WinterTheme.winter_path(
			"res://sprites/desert_tiles.png")
			== "res://sprites/winter/desert_tiles.png",
			"winter desert atlas swap missing")
	_check(WinterTheme.winter_path(
			"res://sprites/maps/desert_preview.png")
			== "res://sprites/winter/desert_preview.png",
			"winter desert preview swap missing")
	var winter_desert_img: Image = (load(
		"res://sprites/winter/desert_tiles.png")
		as Texture2D).get_image()
	if winter_desert_img.is_compressed():
		winter_desert_img.decompress()
	var desert_warm_v21 := 0
	var desert_white_v21 := 0
	for y in range(winter_desert_img.get_height()):
		for x in range(winter_desert_img.get_width()):
			var c := winter_desert_img.get_pixel(x, y)
			if c.r > c.b + 0.157:
				desert_warm_v21 += 1
			if 0.299 * c.r + 0.587 * c.g + 0.114 * c.b > 0.82:
				desert_white_v21 += 1
	_check(desert_warm_v21 < 1500,
			"winter desert v21 warm sand px %d"
			% desert_warm_v21)
	_check(desert_white_v21 == 0,
			"winter desert v21 white glare px %d"
			% desert_white_v21)
	for ground_tile_v21: Vector2i in [Vector2i(0, 0),
			Vector2i(3, 1), Vector2i(5, 3), Vector2i(8, 3)]:
		var ground_total_v21 := 0.0
		var ground_sq_v21 := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_desert_img.get_pixel(
						ground_tile_v21.x * 50 + x,
						ground_tile_v21.y * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				ground_total_v21 += v
				ground_sq_v21 += v * v
		var ground_mean_v21 := ground_total_v21 / 2500.0
		var ground_std_v21 := sqrt(maxf(
			ground_sq_v21 / 2500.0
			- ground_mean_v21 * ground_mean_v21, 0.0))
		_check(ground_mean_v21 > 0.66
				and ground_mean_v21 < 0.74
				and ground_std_v21 > 0.012,
				"winter desert v21 ground %s mean %f std %f"
				% [ground_tile_v21, ground_mean_v21,
					ground_std_v21])
	var oasis_total_v21 := 0.0
	var oasis_rgb_v21 := Color(0, 0, 0)
	for y in range(50):
		for x in range(50):
			var c := winter_desert_img.get_pixel(
					350 + x, y)
			oasis_total_v21 += 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
			oasis_rgb_v21 += c
	oasis_rgb_v21 /= 2500.0
	_check(oasis_total_v21 / 2500.0 > 0.53
			and oasis_total_v21 / 2500.0 < 0.64
			and oasis_rgb_v21.b > oasis_rgb_v21.r + 0.1,
			"winter desert v21 oasis not frozen ice (%f %s)"
			% [oasis_total_v21 / 2500.0, oasis_rgb_v21])
	var pit_total_v21 := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_desert_img.get_pixel(
					150 + x, 150 + y)
			pit_total_v21 += 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
	_check(pit_total_v21 / 2500.0 < 0.34,
			"winter desert v21 pit lost dark (%f)"
			% (pit_total_v21 / 2500.0))

	# Visual debts v22 2026-12-26: city roof rows 1-4
	# tiled as a quilt -- one dark bark blob with a light
	# arc per tile, fill column repeating hundreds of
	# times per building.  Roofs keep fine bark texture
	# over their mean colour; edge seam and low-frequency
	# block std must stay low, texture std alive.
	for roof_img_v22: Image in [city_img, winter_city_img]:
		for roof_y_v22: int in [1, 2, 3, 4]:
			var seam_v22 := 0.0
			var block_sq_v22 := 0.0
			var block_n_v22 := 0
			var total_v22 := 0.0
			var sq_v22 := 0.0
			for tile_x_v22 in range(9):
				for y in range(50):
					var cl := roof_img_v22.get_pixel(
							tile_x_v22 * 50, roof_y_v22 * 50 + y)
					var cr := roof_img_v22.get_pixel(
							tile_x_v22 * 50 + 49,
							roof_y_v22 * 50 + y)
					seam_v22 += absf(
							(0.299 * cl.r + 0.587 * cl.g
								+ 0.114 * cl.b)
							- (0.299 * cr.r + 0.587 * cr.g
								+ 0.114 * cr.b))
				for by in range(5):
					for bx in range(5):
						var block_total_v22 := 0.0
						for y in range(10):
							for x in range(10):
								var c := roof_img_v22.get_pixel(
										tile_x_v22 * 50 + bx * 10 + x,
										roof_y_v22 * 50 + by * 10 + y)
								var v := 0.299 * c.r \
										+ 0.587 * c.g + 0.114 * c.b
								block_total_v22 += v
								total_v22 += v
								sq_v22 += v * v
						var block_mean_v22 := \
								block_total_v22 / 100.0
						block_sq_v22 += block_mean_v22 \
								* block_mean_v22
						block_n_v22 += 1
			var mean_v22 := total_v22 / 22500.0
			var block_std_v22 := sqrt(maxf(
					block_sq_v22 / float(block_n_v22)
					- mean_v22 * mean_v22, 0.0))
			var std_v22 := sqrt(maxf(
					sq_v22 / 22500.0
					- mean_v22 * mean_v22, 0.0))
			_check(seam_v22 / 450.0 < 0.014,
					"city roof v22 row %d seam (%f)"
					% [roof_y_v22, seam_v22 / 450.0])
			_check(block_std_v22 < 0.014,
					"city roof v22 row %d quilt block std (%f)"
					% [roof_y_v22, block_std_v22])
			_check(std_v22 > 0.018,
					"city roof v22 row %d flat (%f)"
					% [roof_y_v22, std_v22])


	# Visual debts v23 2026-12-26: roof-detail row 9 sat
	# on roofs as teal stamp squares and the disabled
	# parking bay (3,8) repeated as blue outlines under
	# the cars.  No tealish pixels left on those tiles in
	# either season; bay paint stays warm and readable.
	for detail_img_v23: Image in [city_img, winter_city_img]:
		for detail_tile_v23: Vector2i in [Vector2i(3, 8),
				Vector2i(1, 9), Vector2i(2, 9),
				Vector2i(3, 9), Vector2i(5, 9),
				Vector2i(6, 9)]:
			var teal_v23 := 0
			var total_v23 := 0.0
			var sq_v23 := 0.0
			for y in range(50):
				for x in range(50):
					var c := detail_img_v23.get_pixel(
							detail_tile_v23.x * 50 + x,
							detail_tile_v23.y * 50 + y)
					if c.g - c.r > 0.024 \
							and c.b - c.r > 0.012:
						teal_v23 += 1
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					total_v23 += v
					sq_v23 += v * v
			var std_v23 := sqrt(maxf(sq_v23 / 2500.0
					- pow(total_v23 / 2500.0, 2.0), 0.0))
			_check(teal_v23 < 75 and std_v23 > 0.03,
					"city v23 %s teal px %d std %f"
					% [detail_tile_v23, teal_v23, std_v23])

	# Visual debts v24 2026-12-26: shopfront row 7 glass
	# was pond teal (mall glass wall (8,7) 74% tealish
	# summer / 86% winter) and the skylight (3,9) /
	# helipad (7,9)/(8,9) tiles sat on roofs as bright
	# beige stamp squares.  Window band must carry no
	# pond-teal (green not clearly below blue), beige
	# background must be bark-dark, helipad paint stays.
	for shop_img_v24: Image in [city_img, winter_city_img]:
		for shop_x_v24 in range(9):
			var pond_v24 := 0
			var win_n_v24 := 0
			for y in range(50):
				if shop_x_v24 < 8 and y < 14:
					continue
				for x in range(50):
					var c := shop_img_v24.get_pixel(
							shop_x_v24 * 50 + x, 7 * 50 + y)
					win_n_v24 += 1
					if c.g - c.r > 0.024 and c.g > c.b - 0.04:
						pond_v24 += 1
			_check(float(pond_v24) / float(win_n_v24) < 0.03,
					"city v24 (%d,7) pond glass %d/%d"
					% [shop_x_v24, pond_v24, win_n_v24])
		for roof_x_v24: int in [3, 7, 8]:
			var beige_v24 := 0
			var outer_n_v24 := 0
			var total_v24 := 0.0
			for y in range(50):
				for x in range(50):
					var c := shop_img_v24.get_pixel(
							roof_x_v24 * 50 + x, 9 * 50 + y)
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					total_v24 += v
					var d := Vector2(x - 24.5, y - 24.5).length()
					if roof_x_v24 == 3 or d > 21.0:
						outer_n_v24 += 1
						if c.r - c.b > 0.118 and v > 0.45:
							beige_v24 += 1
			_check(float(beige_v24) / float(outer_n_v24) < 0.16
						and total_v24 / 2500.0 < 0.44,
					"city v24 (%d,9) beige stamp %d/%d mean %f"
					% [roof_x_v24, beige_v24, outer_n_v24,
						total_v24 / 2500.0])

	# Visual debts v25 2026-12-26: the city overview was
	# ruled by lime park blocks (row 6 summer sat 0.57,
	# blue-starved vs island grass sat 0.46) and mauve
	# slate roofs (row 3 hue 342 summer / 260 winter, the
	# only purple field among warm roofs).  Park must read
	# as meadow, slate as warm stone-grey, texture kept.
	for park_img_v25: Image in [city_img, winter_city_img]:
		var park_sat_v25 := 0.0
		var park_mean_v25 := Color(0, 0, 0)
		var park_total_v25 := 0.0
		var park_sq_v25 := 0.0
		for y in range(50):
			for x in range(400):
				var c := park_img_v25.get_pixel(x, 300 + y)
				park_mean_v25 += c
				var mx := maxf(c.r, maxf(c.g, c.b))
				var mn := minf(c.r, minf(c.g, c.b))
				park_sat_v25 += (mx - mn) / maxf(mx, 0.004)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				park_total_v25 += v
				park_sq_v25 += v * v
		park_mean_v25 /= 20000.0
		var park_std_v25 := sqrt(maxf(
			park_sq_v25 / 20000.0
			- pow(park_total_v25 / 20000.0, 2.0), 0.0))
		var park_winter_v25 := park_img_v25 == winter_city_img
		_check(park_sat_v25 / 20000.0
				< (0.20 if park_winter_v25 else 0.50)
				and park_std_v25 > 0.027,
			"city v25 park lime sat %f std %f"
			% [park_sat_v25 / 20000.0, park_std_v25])
		if not park_winter_v25:
			_check(park_mean_v25.g - park_mean_v25.b < 0.29
					and park_total_v25 / 20000.0 > 0.44
					and park_total_v25 / 20000.0 < 0.52,
				"city v25 summer park gap %f mean %f"
				% [park_mean_v25.g - park_mean_v25.b,
					park_total_v25 / 20000.0])
		var slate_purple_v25 := 0
		var slate_mean_v25 := Color(0, 0, 0)
		var slate_total_v25 := 0.0
		var slate_sq_v25 := 0.0
		for y in range(50):
			for x in range(450):
				var c := park_img_v25.get_pixel(x, 150 + y)
				slate_mean_v25 += c
				if c.b >= c.r - 0.008 and c.r > c.g + 0.008:
					slate_purple_v25 += 1
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				slate_total_v25 += v
				slate_sq_v25 += v * v
		slate_mean_v25 /= 22500.0
		var slate_std_v25 := sqrt(maxf(
			slate_sq_v25 / 22500.0
			- pow(slate_total_v25 / 22500.0, 2.0), 0.0))
		_check(slate_purple_v25 < 450
				and slate_mean_v25.b < slate_mean_v25.r - 0.03
				and slate_std_v25 > 0.018
				and slate_total_v25 / 22500.0 > 0.28
				and slate_total_v25 / 22500.0 < 0.36,
			"city v25 slate purple %d mean %s std %f"
			% [slate_purple_v25, slate_mean_v25, slate_std_v25])

	# Visual debts v26 2026-12-26: rust-amber roof rows
	# 1 and 4 ruled the city overview (summer sat
	# 0.63/0.66 vs moss 0.51, park 0.47, bark 0.37;
	# winter 0.45/0.53 vs 0.06-0.20 elsewhere).  They
	# must stay the warmest roofs, not rust slabs.
	for amber_img_v26: Image in [city_img, winter_city_img]:
		var amber_winter_v26 := amber_img_v26 == winter_city_img
		for amber_row_v26: int in [1, 4]:
			var amber_sat_v26 := 0.0
			var amber_mean_v26 := Color(0, 0, 0)
			var amber_total_v26 := 0.0
			var amber_sq_v26 := 0.0
			for y in range(50):
				for x in range(450):
					var c := amber_img_v26.get_pixel(
							x, amber_row_v26 * 50 + y)
					amber_mean_v26 += c
					var mx := maxf(c.r, maxf(c.g, c.b))
					var mn := minf(c.r, minf(c.g, c.b))
					amber_sat_v26 += (mx - mn) / maxf(mx, 0.004)
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					amber_total_v26 += v
					amber_sq_v26 += v * v
			amber_mean_v26 /= 22500.0
			var amber_std_v26 := sqrt(maxf(
				amber_sq_v26 / 22500.0
				- pow(amber_total_v26 / 22500.0, 2.0), 0.0))
			_check(amber_sat_v26 / 22500.0
						< (0.38 if amber_winter_v26 else 0.50)
						and amber_mean_v26.r > amber_mean_v26.g + 0.047
						and amber_mean_v26.g > amber_mean_v26.b + 0.031
						and amber_std_v26 > 0.019
						and amber_total_v26 / 22500.0 > 0.24
						and amber_total_v26 / 22500.0 < 0.35,
					"city v26 row %d amber sat %f mean %s std %f"
					% [amber_row_v26, amber_sat_v26 / 22500.0,
						amber_mean_v26, amber_std_v26])


	# Visual debts v27 2026-12-26: moss row 2 was the
	# most saturated field left (summer sat 0.505 vs
	# park 0.475, amber 0.467/0.475) and shopfront
	# row 7 the brightest warm field (mean 128/111/90,
	# lum 113).  Moss must stay G>R but calmer, tan
	# facades deeper, slate mall glass untouched.
	for v27_img: Image in [city_img, winter_city_img]:
		var v27_winter := v27_img == winter_city_img
		for v27_row: int in [2, 7]:
			var v27_sat := 0.0
			var v27_mean := Color(0, 0, 0)
			var v27_total := 0.0
			var v27_sq := 0.0
			for y in range(50):
				for x in range(450):
					var c := v27_img.get_pixel(
							x, v27_row * 50 + y)
					v27_mean += c
					var mx := maxf(c.r, maxf(c.g, c.b))
					var mn := minf(c.r, minf(c.g, c.b))
					v27_sat += (mx - mn) / maxf(mx, 0.004)
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					v27_total += v
					v27_sq += v * v
			v27_mean /= 22500.0
			var v27_std := sqrt(maxf(
				v27_sq / 22500.0
				- pow(v27_total / 22500.0, 2.0), 0.0))
			if v27_row == 2:
				_check(v27_sat / 22500.0
							< (0.16 if v27_winter else 0.45)
							and v27_mean.g >= v27_mean.r - 0.008
							and v27_mean.g > v27_mean.b + 0.024
							and v27_std > 0.017
							and v27_total / 22500.0 > 0.24
							and v27_total / 22500.0 < 0.33,
						"city v27 moss sat %f mean %s std %f"
						% [v27_sat / 22500.0, v27_mean,
							v27_std])
			else:
				var mall_mean_v27 := Color(0, 0, 0)
				for y in range(50):
					for x in range(50):
						mall_mean_v27 += v27_img.get_pixel(
								400 + x, 350 + y)
				mall_mean_v27 /= 2500.0
				_check(v27_total / 22500.0 < 0.44
							and v27_mean.r > v27_mean.g
							and v27_mean.g > v27_mean.b
							and v27_std > 0.09
							and mall_mean_v27.b
								> mall_mean_v27.r + 0.024,
						"city v27 shopfront lum %f mean %s "
						+ "std %f mall %s"
						% [v27_total / 22500.0, v27_mean,
							v27_std, mall_mean_v27])

	# Visual debts v28 2026-12-26: park row 6 was the
	# brightest, most saturated summer field (lum 121,
	# sat 0.475) and its winter snow version the bluest
	# bright field (hue 210); winter asphalt stamp rows
	# 5/10/11/12 sat at hue ~196 among warm fields.  Park
	# must stay the brightest green / shadow snow but
	# calmer, winter asphalt warm neutral at kept lum.
	for v28_img: Image in [city_img, winter_city_img]:
		var v28_winter := v28_img == winter_city_img
		var v28_sat := 0.0
		var v28_mean := Color(0, 0, 0)
		var v28_total := 0.0
		var v28_sq := 0.0
		for y in range(50):
			for x in range(400):
				var c := v28_img.get_pixel(x, 300 + y)
				v28_mean += c
				var mx := maxf(c.r, maxf(c.g, c.b))
				var mn := minf(c.r, minf(c.g, c.b))
				v28_sat += (mx - mn) / maxf(mx, 0.004)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v28_total += v
				v28_sq += v * v
		v28_mean /= 20000.0
		var v28_std := sqrt(maxf(
				v28_sq / 20000.0
				- pow(v28_total / 20000.0, 2.0), 0.0))
		_check(v28_sat / 20000.0
					< (0.12 if v28_winter else 0.44)
				and v28_total / 20000.0
					< (0.557 if v28_winter else 0.463)
				and v28_std > 0.027
				and (v28_mean.b - v28_mean.r < 0.071
					if v28_winter else
					v28_mean.g > v28_mean.r + 0.047
					and v28_mean.g > v28_mean.b + 0.137),
				"city v28 park sat %f mean %s std %f"
				% [v28_sat / 20000.0, v28_mean, v28_std])
		if v28_winter:
			for v28_row: int in [5, 10, 11, 12]:
				var road_mean := Color(0, 0, 0)
				var road_total := 0.0
				for y in range(50):
					for x in range(450):
						var c := v28_img.get_pixel(
								x, v28_row * 50 + y)
						road_mean += c
						road_total += 0.299 * c.r \
								+ 0.587 * c.g + 0.114 * c.b
				road_mean /= 22500.0
				_check(road_mean.r >= road_mean.g - 0.004
						and road_mean.g >= road_mean.b
						and road_total / 22500.0 > 0.251
						and road_total / 22500.0 < 0.329,
						"city v28 winter road row %d mean %s"
						% [v28_row, road_mean])

	# Visual debts v29 2026-12-26: slate roof row 3 was
	# the washed-out roof (summer sat 0.150 vs bark
	# 0.377, moss 0.414, amber 0.467/0.475, brightest
	# roof lum 77.7; winter lum 82.0) and parking row 8
	# missed the v28 winter warming (bays neutral grey
	# sat 0.009-0.013, B >= R; summer hazard tile (5,8)
	# lum 95.0, 9.9% of pixels over lum 150).  Slate
	# must read warm stone, parking warm with readable
	# paint that no longer glares.
	for v29_img: Image in [city_img, winter_city_img]:
		var v29_winter := v29_img == winter_city_img
		for v29_row: int in [3, 8]:
			var v29_sat := 0.0
			var v29_mean := Color(0, 0, 0)
			var v29_total := 0.0
			var v29_sq := 0.0
			for y in range(50):
				for x in range(450):
					var c := v29_img.get_pixel(
							x, v29_row * 50 + y)
					v29_mean += c
					var mx := maxf(c.r, maxf(c.g, c.b))
					var mn := minf(c.r, minf(c.g, c.b))
					v29_sat += (mx - mn) / maxf(mx, 0.004)
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					v29_total += v
					v29_sq += v * v
			v29_mean /= 22500.0
			var v29_std := sqrt(maxf(
				v29_sq / 22500.0
				- pow(v29_total / 22500.0, 2.0), 0.0))
			if v29_row == 3:
				_check(v29_sat / 22500.0
							> (0.15 if v29_winter else 0.23)
						and v29_total / 22500.0
							< (0.318 if v29_winter else 0.302)
						and v29_mean.r > v29_mean.g
						and v29_mean.g > v29_mean.b
						and v29_std > 0.016,
						"city v29 slate sat %f mean %s std %f"
						% [v29_sat / 22500.0, v29_mean,
							v29_std])
			else:
				_check(v29_mean.r > v29_mean.g
						and v29_mean.g > v29_mean.b
						and v29_std > 0.059,
						"city v29 parking mean %s std %f"
						% [v29_mean, v29_std])
				if v29_winter:
					for v29_tx: int in [0, 1, 2, 4, 7, 8]:
						var bay_mean := Color(0, 0, 0)
						for y in range(50):
							for x in range(50):
								bay_mean += v29_img.get_pixel(
										v29_tx * 50 + x,
										400 + y)
						bay_mean /= 2500.0
						_check(bay_mean.r > bay_mean.g
								and bay_mean.g > bay_mean.b,
								"city v29 winter parking "
								+ "(%d,8) mean %s"
								% [v29_tx, bay_mean])
				else:
					var hazard_bright := 0
					var hazard_total := 0.0
					for y in range(50):
						for x in range(50):
							var c := v29_img.get_pixel(
									250 + x, 400 + y)
							var v := 0.299 * c.r \
									+ 0.587 * c.g \
									+ 0.114 * c.b
							hazard_total += v
							if v > 0.588:
								hazard_bright += 1
					_check(float(hazard_bright) / 2500.0 < 0.06
							and hazard_total / 2500.0 < 0.369,
							"city v29 hazard bright %d lum %f"
							% [hazard_bright,
								hazard_total / 2500.0])

	# Visual debts v30 2026-12-26: street row 0 and
	# roof-detail row 9 were outside the calmed family
	# -- winter avenue asphalt (0,0)/(1,0) blue-grey
	# (hue 188/201) after the v28/v29 warming, winter
	# zebra (4,0)/(5,0) hard white snow stamps (21-24%
	# of px over lum 150), summer sidewalk/plaza lum
	# 96-97 with plaza sat 0.552, summer roof details
	# (0,9)/(4,9)/(7,9)/(8,9) sat 0.53-0.58 with the
	# helipad at lum 98 / 18% bright paint.  Asphalt
	# must read warm, zebra shadowed but readable,
	# plaza/details in family, helipad paint kept.
	for v30_tx: int in [0, 1]:
		var v30_mean := Color(0, 0, 0)
		for y in range(50):
			for x in range(50):
				v30_mean += winter_city_img.get_pixel(
						v30_tx * 50 + x, y)
		v30_mean /= 2500.0
		_check(v30_mean.r > v30_mean.g
				and v30_mean.g > v30_mean.b,
				"city v30 winter asphalt (%d,0) mean %s"
				% [v30_tx, v30_mean])
	for v30_tx: int in [4, 5]:
		var v30_bright := 0
		var v30_total := 0.0
		var v30_sq := 0.0
		for y in range(50):
			for x in range(50):
				var c := winter_city_img.get_pixel(
						v30_tx * 50 + x, y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v30_total += v
				v30_sq += v * v
				if v > 0.588:
					v30_bright += 1
		var v30_std := sqrt(maxf(
			v30_sq / 2500.0
			- pow(v30_total / 2500.0, 2.0), 0.0))
		_check(float(v30_bright) / 2500.0 < 0.02
				and v30_total / 2500.0 > 0.361
				and v30_total / 2500.0 < 0.439
				and v30_std > 0.070,
				"city v30 winter zebra (%d,0) bright %d "
				% [v30_tx, v30_bright]
				+ "lum %f std %f"
				% [v30_total / 2500.0, v30_std])
	for v30_tx: int in [6, 7, 8]:
		var v30_total := 0.0
		var v30_sq := 0.0
		var v30_sat := 0.0
		for y in range(50):
			for x in range(50):
				var c := city_img.get_pixel(
						v30_tx * 50 + x, y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v30_total += v
				v30_sq += v * v
				var mx := maxf(c.r, maxf(c.g, c.b))
				var mn := minf(c.r, minf(c.g, c.b))
				v30_sat += (mx - mn) / maxf(mx, 0.004)
		var v30_std := sqrt(maxf(
			v30_sq / 2500.0
			- pow(v30_total / 2500.0, 2.0), 0.0))
		_check(v30_total / 2500.0 < 0.376
				and v30_sat / 2500.0 < 0.50
				and v30_std > 0.020,
				"city v30 summer street (%d,0) lum %f "
				% [v30_tx, v30_total / 2500.0]
				+ "sat %f std %f"
				% [v30_sat / 2500.0, v30_std])
	for v30_tx: int in [0, 4, 7, 8]:
		var v30_mean := Color(0, 0, 0)
		var v30_total := 0.0
		var v30_sq := 0.0
		var v30_bright := 0
		for y in range(50):
			for x in range(50):
				var c := city_img.get_pixel(
						v30_tx * 50 + x, 450 + y)
				v30_mean += c
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v30_total += v
				v30_sq += v * v
				if v > 0.588:
					v30_bright += 1
		v30_mean /= 2500.0
		var v30_mx := maxf(v30_mean.r,
				maxf(v30_mean.g, v30_mean.b))
		var v30_mn := minf(v30_mean.r,
				minf(v30_mean.g, v30_mean.b))
		var v30_std := sqrt(maxf(
			v30_sq / 2500.0
			- pow(v30_total / 2500.0, 2.0), 0.0))
		_check((v30_mx - v30_mn) / maxf(v30_mx, 0.004)
					< 0.51
				and v30_std > 0.039,
				"city v30 summer detail (%d,9) mean %s "
				% [v30_tx, v30_mean]
				+ "std %f" % v30_std)
		if v30_tx == 8:
			_check(float(v30_bright) / 2500.0 < 0.09
					and v30_total / 2500.0 < 0.369,
					"city v30 helipad bright %d lum %f"
					% [v30_bright, v30_total / 2500.0])

	# Visual debts v31 2026-12-26: park-extras row 10 /
	# cars row 11 floor fields are the calmed row-5 stamp
	# (summer row 11 pixel-identical, winter warm); the
	# outliers were the iso frames on them -- taxi frame
	# 22 (summer lum 115, 25% bright px), soccer goal
	# frame 16 (lum 114), pond frame 11 (lum 113; winter
	# ice lum 151, 49% bright).  Glare calmed, identity
	# kept: taxi still yellow, pond/goal still readable.
	for v31_x: int in [0, 8]:
		var v31_same := true
		for y in range(50):
			for x in range(50):
				if city_img.get_pixel(v31_x * 50 + x,
						550 + y) != city_img.get_pixel(
						v31_x * 50 + x, 250 + y):
					v31_same = false
		_check(v31_same,
				"city v31 summer cars tile (%d,11) "
				% v31_x + "is not the row-5 stamp")
	for v31_row: int in [10, 11]:
		var v31_mean := Color(0, 0, 0)
		for v31_tx: int in range(9):
			for y in range(50):
				for x in range(50):
					v31_mean += winter_city_img.get_pixel(
							v31_tx * 50 + x,
							v31_row * 50 + y)
		v31_mean /= 22500.0
		_check(v31_mean.r >= v31_mean.g - 0.004
				and v31_mean.g >= v31_mean.b,
				"city v31 winter row %d mean %s"
				% [v31_row, v31_mean])
	for v31_spec: Array in [
			["res://sprites/iso/city.png", false],
			["res://sprites/winter/iso/city.png", true]]:
		var v31_img: Image = (load(v31_spec[0])
				as Texture2D).get_image()
		if v31_img.is_compressed():
			v31_img.decompress()
		var v31_winter: bool = v31_spec[1]
		for v31_frame: int in [11, 16, 22]:
			var v31_fx := v31_frame % 6
			var v31_fy := v31_frame / 6
			var v31_total := 0.0
			var v31_bright := 0
			var v31_opaque := 0
			var v31_mean := Color(0, 0, 0)
			for y in range(128):
				for x in range(128):
					var c := v31_img.get_pixel(
							v31_fx * 128 + x,
							v31_fy * 128 + y)
					if c.a <= 0.5:
						continue
					v31_opaque += 1
					v31_mean += c
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					v31_total += v
					if v > 0.667:
						v31_bright += 1
			v31_mean /= float(maxi(v31_opaque, 1))
			var v31_lum_cap := 0.439
			var v31_bright_cap := 0.06
			if v31_frame == 16:
				v31_lum_cap = 0.518 if v31_winter else 0.443
				v31_bright_cap = 0.19 if v31_winter else 0.09
			elif v31_frame == 22:
				v31_lum_cap = 0.518 if v31_winter else 0.431
				v31_bright_cap = 0.32 if v31_winter else 0.08
			elif v31_winter:
				v31_lum_cap = 0.569
				v31_bright_cap = 0.40
			_check(v31_opaque > 1000
					and v31_total / float(v31_opaque)
						< v31_lum_cap
					and float(v31_bright)
						/ float(v31_opaque)
						< v31_bright_cap,
					"iso v31 %s frame %d lum %f bright %f"
					% [v31_spec[0], v31_frame,
						v31_total / float(v31_opaque),
						float(v31_bright)
							/ float(v31_opaque)])
			if v31_frame == 22:
				_check(v31_mean.r > v31_mean.g + 0.098
						and v31_mean.g
							> v31_mean.b + 0.137,
						"iso v31 %s taxi mean %s"
						% [v31_spec[0], v31_mean])

	# Visual debts v32 2026-12-26: roadworks row 12 iso
	# frames -- striped barrier 29 (summer lum 130, 28.9%
	# bright px; winter lum 152, 44.3% bright) and
	# concrete blocks 32 (summer lum 126; winter lum 159,
	# brightest frame of the sheet) glared against the
	# calmed family; statue 30 and pipes 35 at its bright
	# edge.  Glare calmed, identity kept: barrier stripes
	# still red, blocks/pipes still pale concrete.
	for v32_spec: Array in [
			["res://sprites/iso/city.png", false],
			["res://sprites/winter/iso/city.png", true]]:
		var v32_img: Image = (load(v32_spec[0])
				as Texture2D).get_image()
		if v32_img.is_compressed():
			v32_img.decompress()
		var v32_winter: bool = v32_spec[1]
		for v32_frame: int in [29, 30, 32, 35]:
			var v32_fx := v32_frame % 6
			var v32_fy := v32_frame / 6
			var v32_total := 0.0
			var v32_bright := 0
			var v32_red := 0
			var v32_opaque := 0
			for y in range(128):
				for x in range(128):
					var c := v32_img.get_pixel(
							v32_fx * 128 + x,
							v32_fy * 128 + y)
					if c.a <= 0.5:
						continue
					v32_opaque += 1
					var v := 0.299 * c.r + 0.587 * c.g \
							+ 0.114 * c.b
					v32_total += v
					if v > 0.667:
						v32_bright += 1
					if c.r > c.g + 0.235:
						v32_red += 1
			var v32_lum_cap := 0.467
			var v32_bright_cap := 0.07
			if v32_frame == 30:
				v32_lum_cap = 0.478 if v32_winter else 0.392
				v32_bright_cap = 0.21 if v32_winter else 0.07
			elif v32_frame == 32:
				v32_lum_cap = 0.580 if v32_winter else 0.459
				v32_bright_cap = 0.37 if v32_winter else 0.04
			elif v32_frame == 35:
				v32_lum_cap = 0.490 if v32_winter else 0.416
				v32_bright_cap = 0.24 if v32_winter else 0.14
			elif v32_winter:
				v32_lum_cap = 0.557
				v32_bright_cap = 0.26
			_check(v32_opaque > 1000
					and v32_total / float(v32_opaque)
						< v32_lum_cap
					and float(v32_bright)
						/ float(v32_opaque)
						< v32_bright_cap,
					"iso v32 %s frame %d lum %f bright %f"
					% [v32_spec[0], v32_frame,
						v32_total / float(v32_opaque),
						float(v32_bright)
							/ float(v32_opaque)])
			if v32_frame == 29:
				_check(float(v32_red) / float(v32_opaque)
						> (0.15 if v32_winter else 0.20),
						"iso v32 %s barrier red %f"
						% [v32_spec[0],
							float(v32_red)
								/ float(v32_opaque)])

	# Visual debts v33 2026-12-26: remaining bright iso
	# frames -- city fountain 5 / rubble 8 and island
	# tent 21 (summer lum 139, 46.1% bright, lone outlier
	# of its sheet; winter tent 155 and snow boulder 19
	# at lum 158) glared against the calmed family.
	# Desert sandstone frames audit in family against
	# the sand floor and stay.  Glare calmed, identity
	# kept: tent still cream canvas.
	for v33_spec: Array in [
			["res://sprites/iso/city.png", 5, 0.416, 0.09],
			["res://sprites/iso/city.png", 8, 0.396, 0.08],
			["res://sprites/winter/iso/city.png", 5,
				0.518, 0.29],
			["res://sprites/winter/iso/city.png", 8,
				0.494, 0.29],
			["res://sprites/iso/island.png", 21,
				0.475, 0.07],
			["res://sprites/winter/iso/island.png", 19,
				0.514, 0.30],
			["res://sprites/winter/iso/island.png", 21,
				0.518, 0.30]]:
		var v33_img: Image = (load(v33_spec[0])
				as Texture2D).get_image()
		if v33_img.is_compressed():
			v33_img.decompress()
		var v33_frame: int = v33_spec[1]
		var v33_fx := v33_frame % 6
		var v33_fy := v33_frame / 6
		var v33_total := 0.0
		var v33_bright := 0
		var v33_opaque := 0
		var v33_mean := Color(0, 0, 0)
		for y in range(128):
			for x in range(128):
				var c := v33_img.get_pixel(
						v33_fx * 128 + x,
						v33_fy * 128 + y)
				if c.a <= 0.5:
					continue
				v33_opaque += 1
				v33_mean += c
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v33_total += v
				if v > 0.667:
					v33_bright += 1
		v33_mean /= float(maxi(v33_opaque, 1))
		_check(v33_opaque > 1000
				and v33_total / float(v33_opaque)
					< float(v33_spec[2])
				and float(v33_bright)
					/ float(v33_opaque)
					< float(v33_spec[3]),
				"iso v33 %s frame %d lum %f bright %f"
				% [v33_spec[0], v33_frame,
					v33_total / float(v33_opaque),
					float(v33_bright)
						/ float(v33_opaque)])
		if v33_frame == 21 \
				and "island" in String(v33_spec[0]):
			_check(v33_mean.r > v33_mean.g + 0.059
					and v33_mean.g
						> v33_mean.b + 0.059,
					"iso v33 %s tent mean %s"
					% [v33_spec[0], v33_mean])

	# Visual debts v34 2026-12-26: the winter desert iso
	# sheet was barely winter -- warm px 55-99% of every
	# frame, snow px 0-6%, against ~45% warm and 8-25%
	# snow on the winter island/city sheets, so summer
	# sandstone stood on the snow floor.  Stone/tent
	# frames must carry snow caps and stop reading
	# summer-warm; wood stays warm, campfire flame stays.
	var v34_img: Image = (load(
			"res://sprites/winter/iso/desert.png")
			as Texture2D).get_image()
	if v34_img.is_compressed():
		v34_img.decompress()
	for v34_spec: Array in [
			[1, 0.45, 0.12], [2, 0.32, 0.25],
			[3, 0.65, 0.15], [6, 0.40, 0.17],
			[9, 0.54, 0.18], [11, 0.62, 0.14]]:
		var v34_frame: int = v34_spec[0]
		var v34_warm := 0
		var v34_snow := 0
		var v34_opaque := 0
		for y in range(128):
			for x in range(128):
				var c := v34_img.get_pixel(
						(v34_frame % 6) * 128 + x,
						(v34_frame / 6) * 128 + y)
				if c.a <= 0.5:
					continue
				v34_opaque += 1
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				if c.r - c.b > 0.157:
					v34_warm += 1
				if v > 0.588 and c.b >= c.r - 0.059:
					v34_snow += 1
		_check(v34_opaque > 1000
				and float(v34_warm) / float(v34_opaque)
					< float(v34_spec[1])
				and float(v34_snow) / float(v34_opaque)
					> float(v34_spec[2]),
				"iso v34 winter desert frame %d warm %f snow %f"
				% [v34_frame,
					float(v34_warm) / float(v34_opaque),
					float(v34_snow) / float(v34_opaque)])
	for v34_frame: int in [0, 7]:
		var v34_warm := 0
		var v34_opaque := 0
		for y in range(128):
			for x in range(128):
				var c := v34_img.get_pixel(
						(v34_frame % 6) * 128 + x,
						(v34_frame / 6) * 128 + y)
				if c.a <= 0.5:
					continue
				v34_opaque += 1
				if c.r - c.b > 0.157:
					v34_warm += 1
		_check(float(v34_warm) / float(maxi(v34_opaque, 1))
				> 0.65,
				"iso v34 winter desert wood frame %d warm %f"
				% [v34_frame,
					float(v34_warm)
						/ float(maxi(v34_opaque, 1))])
	var v34_flame := 0
	var v34_fire_opaque := 0
	for y in range(128):
		for x in range(128):
			var c := v34_img.get_pixel(4 * 128 + x, 128 + y)
			if c.a <= 0.5:
				continue
			v34_fire_opaque += 1
			var v := 0.299 * c.r + 0.587 * c.g \
					+ 0.114 * c.b
			if c.r - c.g > 0.314 and v > 0.431:
				v34_flame += 1
	_check(float(v34_flame)
			/ float(maxi(v34_fire_opaque, 1)) > 0.03,
			"iso v34 campfire flame %f"
			% (float(v34_flame)
				/ float(maxi(v34_fire_opaque, 1))))

	# Visual debts v35 2026-12-26: winter desert temple
	# wall/top tiles and path slabs glared over the v34
	# iso stone family (lum 152-176, bright 35-70%
	# against iso stone lum 134-147).  They must sit in
	# that family now: mean lum 130-156, bright < 16%.
	var v35_img: Image = (load(
			"res://sprites/winter/desert_tiles.png")
			as Texture2D).get_image()
	if v35_img.is_compressed():
		v35_img.decompress()
	for v35_tile: Array in [[0, 1], [1, 1], [2, 1],
			[4, 0], [5, 0]]:
		var v35_lum_sum := 0.0
		var v35_bright := 0
		for y in range(50):
			for x in range(50):
				var c := v35_img.get_pixel(
						int(v35_tile[0]) * 50 + x,
						int(v35_tile[1]) * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v35_lum_sum += v
				if v > 0.667:
					v35_bright += 1
		var v35_mean := v35_lum_sum / 2500.0
		_check(v35_mean > 0.51 and v35_mean < 0.612
				and float(v35_bright) / 2500.0 < 0.16,
				"atlas v35 winter desert tile %s lum %f bright %f"
				% [v35_tile, v35_mean * 255.0,
					float(v35_bright) / 2500.0])

	# Visual debts v36 2026-12-26: summer desert temple
	# top (2,1) and path slabs (4,0)/(5,0) sat at lum
	# 155-158, above the temple walls (139-142) and
	# nearly at the sand floor (164-165), so the stone
	# path read as pale sand.  They must stay in the
	# wall family: mean lum 138-152, bright < 20%.
	var v36_img: Image = (load(
			"res://sprites/desert_tiles.png")
			as Texture2D).get_image()
	if v36_img.is_compressed():
		v36_img.decompress()
	for v36_tile: Array in [[2, 1], [4, 0], [5, 0]]:
		var v36_lum_sum := 0.0
		var v36_bright := 0
		for y in range(50):
			for x in range(50):
				var c := v36_img.get_pixel(
						int(v36_tile[0]) * 50 + x,
						int(v36_tile[1]) * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v36_lum_sum += v
				if v > 0.667:
					v36_bright += 1
		var v36_mean := v36_lum_sum / 2500.0
		_check(v36_mean > 0.541 and v36_mean < 0.596
				and float(v36_bright) / 2500.0 < 0.20,
				"atlas v36 summer desert tile %s lum %f bright %f"
				% [v36_tile, v36_mean * 255.0,
					float(v36_bright) / 2500.0])

	# Visual debts v37 2026-12-26: summer city cream
	# shopfront (2,7) sat at lum 130 / 20% bright
	# against sibling facades 98-115, lawn 114 and
	# asphalt 64; (4,7) was next at 115.  Both must
	# stay in the facade family: lum 100-118, bright
	# < 8%.  Island structure audit was clean.
	var v37_img: Image = (load(
			"res://sprites/city_tiles.png")
			as Texture2D).get_image()
	if v37_img.is_compressed():
		v37_img.decompress()
	for v37_tile: Array in [[2, 7], [4, 7]]:
		var v37_lum_sum := 0.0
		var v37_bright := 0
		for y in range(50):
			for x in range(50):
				var c := v37_img.get_pixel(
						int(v37_tile[0]) * 50 + x,
						int(v37_tile[1]) * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v37_lum_sum += v
				if v > 0.667:
					v37_bright += 1
		var v37_mean := v37_lum_sum / 2500.0
		_check(v37_mean > 0.392 and v37_mean < 0.463
				and float(v37_bright) / 2500.0 < 0.08,
				"atlas v37 summer city tile %s lum %f bright %f"
				% [v37_tile, v37_mean * 255.0,
					float(v37_bright) / 2500.0])

	# Visual debts v38 2026-12-26: winter city mesh
	# tile (6,12) carried a hard pale splat (16% px
	# over lum 170 vs <= 3% on every other winter
	# city structure tile); disabled bay (3,8) lum
	# 98 over parking siblings 71-83.  Both must
	# stay toned: bright < 2%, lum in family.
	# Winter island structure audit was clean.
	var v38_img: Image = (load(
			"res://sprites/winter/city_tiles.png")
			as Texture2D).get_image()
	if v38_img.is_compressed():
		v38_img.decompress()
	for v38_tile: Array in [[6, 12, 0.282, 0.353],
			[3, 8, 0.314, 0.369]]:
		var v38_lum_sum := 0.0
		var v38_bright := 0
		for y in range(50):
			for x in range(50):
				var c := v38_img.get_pixel(
						int(v38_tile[0]) * 50 + x,
						int(v38_tile[1]) * 50 + y)
				var v := 0.299 * c.r + 0.587 * c.g \
						+ 0.114 * c.b
				v38_lum_sum += v
				if v > 0.667:
					v38_bright += 1
		var v38_mean := v38_lum_sum / 2500.0
		_check(v38_mean > float(v38_tile[2])
				and v38_mean < float(v38_tile[3])
				and float(v38_bright) / 2500.0 < 0.02,
				"atlas v38 winter city tile %s lum %f bright %f"
				% [v38_tile, v38_mean * 255.0,
					float(v38_bright) / 2500.0])

	# Visual debts v39 2026-12-26: perk/item icons
	# duplicated each other byte-for-byte (tar_trail
	# == armor_nova, portal_blast == portal_dash,
	# combat_helmet == miner_helmet), field_bargain
	# was a flat vector tag among wooden medallions,
	# and stray sheet fragments floated beside the
	# pistol/shotgun/smg/sentry/tar_bomb/ammo sprites.
	# Pairs must differ on >4% of opaque px and the
	# old fragment zones must stay transparent.
	for v39_pair: Array in [
			["tar_trail", "armor_nova"],
			["portal_blast", "portal_dash"]]:
		var v39_a: Image = (load("res://sprites/ui/perks/"
				+ v39_pair[0] + ".png") as Texture2D).get_image()
		var v39_b: Image = (load("res://sprites/ui/perks/"
				+ v39_pair[1] + ".png") as Texture2D).get_image()
		if v39_a.is_compressed():
			v39_a.decompress()
		if v39_b.is_compressed():
			v39_b.decompress()
		var v39_both := 0
		var v39_changed := 0
		for y in range(128):
			for x in range(128):
				var ca := v39_a.get_pixel(x, y)
				var cb := v39_b.get_pixel(x, y)
				if ca.a > 0.5 and cb.a > 0.5:
					v39_both += 1
					if maxf(absf(ca.r - cb.r),
							maxf(absf(ca.g - cb.g),
							absf(ca.b - cb.b))) > 0.157:
						v39_changed += 1
		_check(v39_both > 0
				and float(v39_changed) / float(v39_both) > 0.04,
				"icon v39 %s vs %s changed %f"
				% [v39_pair[0], v39_pair[1],
				float(v39_changed) / maxf(float(v39_both), 1.0)])
	for v39_zone: Array in [
			["res://sprites/weapons/pistol.png", 62, 0, 80, 48],
			["res://sprites/weapons/shotgun.png", 76, 0, 96, 56],
			["res://sprites/items/tar_bomb.png", 0, 40, 14, 96],
			["res://sprites/items/sentry_tower.png", 0, 0, 12, 96]]:
		var v39_img: Image = (load(v39_zone[0])
				as Texture2D).get_image()
		if v39_img.is_compressed():
			v39_img.decompress()
		var v39_alpha := 0.0
		for y in range(int(v39_zone[2]), int(v39_zone[4])):
			for x in range(int(v39_zone[1]), int(v39_zone[3])):
				v39_alpha += v39_img.get_pixel(x, y).a
		_check(v39_alpha < 4.0,
				"icon v39 %s fragment zone alpha %f"
				% [v39_zone[0], v39_alpha])

	# Visual debts v40 2026-12-26: winter runner/
	# spitter sheets were byte-identical summer copies
	# (no Santa hats), the portal sheet held five
	# poses in a 4-column grid (neighbour slivers in
	# every frame, explosion clipped), rootring_logo
	# had a stray right-edge line and the summer
	# Classic card wore Santa hats.  Winter sheets
	# must differ from summer, portal cells must keep
	# clear edges, logo edge must stay transparent.
	for v40_style: String in ["runner", "spitter"]:
		var v40_w: Image = (load(
				"res://sprites/winter/characters/"
				+ v40_style + "_idle.png")
				as Texture2D).get_image()
		var v40_s: Image = (load("res://sprites/zombie/"
				+ v40_style + "_idle.png")
				as Texture2D).get_image()
		if v40_w.is_compressed():
			v40_w.decompress()
		if v40_s.is_compressed():
			v40_s.decompress()
		var v40_changed := 0
		for y in range(96):
			for x in range(384):
				var cw := v40_w.get_pixel(x, y)
				var cs := v40_s.get_pixel(x, y)
				if maxf(absf(cw.r - cs.r),
						maxf(absf(cw.g - cs.g),
							absf(cw.b - cs.b))) > 0.157:
					v40_changed += 1
		_check(float(v40_changed) / (384.0 * 96.0) > 0.01,
				"winter v40 %s idle differs %f"
				% [v40_style,
				float(v40_changed) / (384.0 * 96.0)])
	var v40_portal: Image = (load(
			"res://sprites/effects/portal_animation.png")
			as Texture2D).get_image()
	if v40_portal.is_compressed():
		v40_portal.decompress()
	for v40_col in range(4):
		var v40_edge := 0.0
		for y in range(256):
			v40_edge += v40_portal.get_pixel(
					v40_col * 256, y).a
			v40_edge += v40_portal.get_pixel(
					v40_col * 256 + 255, y).a
		_check(v40_edge < 2.0,
				"portal v40 cell %d edge alpha %f"
				% [v40_col, v40_edge])
	var v40_logo: Image = (load(
			"res://sprites/ui/rootring_logo.png")
			as Texture2D).get_image()
	if v40_logo.is_compressed():
		v40_logo.decompress()
	var v40_logo_edge := 0.0
	for y in range(v40_logo.get_height()):
		for x in range(760, v40_logo.get_width()):
			v40_logo_edge += v40_logo.get_pixel(x, y).a
	_check(v40_logo_edge < 1.0,
			"logo v40 stray edge alpha %f" % v40_logo_edge)

	# Visual debts v41 2026-12-26: character sheets
	# were keyed from a white ground and kept
	# enclosed blue-grey sky-matte fills in the
	# silhouette gaps (boss beside the beard and
	# between arm and leg, spitter flank sliver)
	# plus a pale semi-transparent fringe.  Almost
	# no opaque blue-grey matte may remain (the
	# beard is warm, b-r strongly negative).
	for v41_path: String in [
			"res://sprites/zombie/boss_idle.png",
			"res://sprites/zombie/spitter_idle.png",
			"res://sprites/winter/characters/"
				+ "boss_idle.png"]:
		var v41_img: Image = (load(v41_path)
				as Texture2D).get_image()
		if v41_img.is_compressed():
			v41_img.decompress()
		var v41_matte := 0
		for y in range(v41_img.get_height()):
			for x in range(v41_img.get_width()):
				var c := v41_img.get_pixel(x, y)
				if c.a > 0.78 \
						and minf(c.r, minf(c.g, c.b)) > 0.63 \
						and c.b - c.r > 0.03 \
						and maxf(c.r, maxf(c.g, c.b)) \
							- minf(c.r, minf(c.g, c.b)) < 0.18:
					v41_matte += 1
		_check(v41_matte < 150,
				"matte v41 %s blue-grey %d px"
				% [v41_path, v41_matte])

	# Visual debts v42 2026-12-26: winter plane_top
	# was a byte-identical copy of the summer sprite
	# while winter plane_side is snow/garland/Santa
	# art, so the BR drop top view lost winter.  The
	# winter top view must carry real snow mass the
	# summer one does not.
	var v42_snow: Array = []
	for v42_path: String in [
			"res://sprites/plane_top.png",
			"res://sprites/winter/plane_top.png"]:
		var v42_img: Image = (load(v42_path)
				as Texture2D).get_image()
		if v42_img.is_compressed():
			v42_img.decompress()
		var v42_white := 0
		for y in range(v42_img.get_height()):
			for x in range(v42_img.get_width()):
				var c := v42_img.get_pixel(x, y)
				if c.a > 0.78 \
						and minf(c.r, minf(c.g, c.b)) > 0.78 \
						and maxf(c.r, maxf(c.g, c.b)) \
							- minf(c.r, minf(c.g, c.b)) < 0.16:
					v42_white += 1
		v42_snow.append(v42_white)
	_check(v42_snow[1] > 1000 and v42_snow[1] > v42_snow[0] * 5,
			"plane v42 winter snow %d px vs summer %d px"
			% [v42_snow[1], v42_snow[0]])

	# Visual debts v43 2026-12-26: boss_throw was a
	# byte-identical copy of boss_bat (summer and
	# winter), so the stone-throw windup read as a bat
	# swing.  The throw sheet must differ from the bat
	# sheet pixel-wise and carry grey stone mass in
	# the windup frames 1-2.
	for v43_pair: Array in [
			["res://sprites/zombie/boss_throw.png",
				"res://sprites/zombie/boss_bat.png"],
			["res://sprites/winter/characters/boss_throw.png",
				"res://sprites/winter/characters/boss_bat.png"]]:
		var v43_throw: Image = (load(v43_pair[0])
				as Texture2D).get_image()
		var v43_bat: Image = (load(v43_pair[1])
				as Texture2D).get_image()
		if v43_throw.is_compressed():
			v43_throw.decompress()
		if v43_bat.is_compressed():
			v43_bat.decompress()
		_check(v43_throw.get_size() == Vector2i(960, 192),
				"boss throw v43 %s sheet size" % v43_pair[0])
		var v43_diff := 0
		var v43_stone := [0, 0]
		for y in range(192):
			for x in range(960):
				var c := v43_throw.get_pixel(x, y)
				var d := v43_bat.get_pixel(x, y)
				if absf(c.r - d.r) + absf(c.g - d.g) \
						+ absf(c.b - d.b) \
						+ absf(c.a - d.a) > 0.2:
					v43_diff += 1
				var frame43 := x / 192
				if frame43 == 1 or frame43 == 2:
					var mn43 := minf(c.r, minf(c.g, c.b))
					var mx43 := maxf(c.r, maxf(c.g, c.b))
					if c.a > 0.78 and mn43 > 0.27 \
							and mn43 < 0.69 \
							and mx43 - mn43 < 0.11:
						v43_stone[frame43 - 1] += 1
		_check(v43_diff > 20000,
				"boss throw v43 %s differs from bat (%d px)"
				% [v43_pair[0], v43_diff])
		_check(v43_stone[0] > 200 and v43_stone[1] > 200,
				"boss throw v43 %s stone %d/%d px"
				% [v43_pair[0], v43_stone[0], v43_stone[1]])


	# Visual debts v44 2026-12-26: the summer menu
	# hero wore a backwards blue cap, orange hoodie
	# and blue jeans while the in-game hero (and the
	# winter menu hero) wears a brown wide-brim hat,
	# red scarf, khaki jacket and brown trousers.
	# Blue cap/jeans mass must be gone, red scarf
	# mass present, canvas unchanged.
	var v44_img: Image = (load(
			"res://sprites/ui/menu_hero.png")
			as Texture2D).get_image()
	if v44_img.is_compressed():
		v44_img.decompress()
	_check(v44_img.get_size() == Vector2i(638, 990),
			"menu hero v44 canvas size")
	var v44_blue := 0
	var v44_red := 0
	for y in range(v44_img.get_height()):
		for x in range(v44_img.get_width()):
			var c := v44_img.get_pixel(x, y)
			if c.a > 0.78:
				if c.b > c.r + 0.16 and c.b > c.g + 0.08:
					v44_blue += 1
				if c.r > 0.47 and c.r > c.g + 0.24 \
						and c.r > c.b + 0.24:
					v44_red += 1
	_check(v44_blue < 300,
			"menu hero v44 blue cap/jeans %d px" % v44_blue)
	_check(v44_red > 8000,
			"menu hero v44 red scarf %d px" % v44_red)

	# Visual debts v45 2026-12-26: the winter menu
	# logo carried its painted backdrop (blue sky
	# disc inside the ring, cloud blobs, sparkles)
	# while the warm logo is a transparent cutout;
	# over the winter clearing it read as a pasted
	# rectangle of summer sky. Sky blue must be
	# gone, orange letters intact, canvas unchanged.
	var v45_img: Image = (load(
			"res://sprites/ui/menu_logo.png")
			as Texture2D).get_image()
	if v45_img.is_compressed():
		v45_img.decompress()
	_check(v45_img.get_size() == Vector2i(660, 490),
			"menu logo v45 canvas size")
	var v45_sky := 0
	var v45_orange := 0
	for y in range(v45_img.get_height()):
		for x in range(v45_img.get_width()):
			var c := v45_img.get_pixel(x, y)
			if c.a > 0.78:
				if c.b > c.r + 0.16 and c.b >= c.g:
					v45_sky += 1
				if c.r > 0.59 and c.r > c.b + 0.31:
					v45_orange += 1
	_check(v45_sky < 300,
			"menu logo v45 sky blue %d px" % v45_sky)
	_check(v45_orange > 20000,
			"menu logo v45 letters %d px" % v45_orange)

	# Visual debts v46 2026-12-27: the winter desert
	# map preview was a generic snow field -- the
	# amber crystal clusters that name the map were
	# buried pale (warm px 0%), unlike winter island
	# /city which keep their reading. Crystals must
	# be back, snow ground stays, canvas unchanged.
	var v46_img: Image = (load(
			"res://sprites/winter/desert_preview.png")
			as Texture2D).get_image()
	if v46_img.is_compressed():
		v46_img.decompress()
	_check(v46_img.get_size() == Vector2i(800, 360),
			"winter desert preview v46 canvas size")
	var v46_amber := 0
	var v46_lum := 0.0
	for y in range(v46_img.get_height()):
		for x in range(v46_img.get_width()):
			var c := v46_img.get_pixel(x, y)
			v46_lum += (c.r + c.g + c.b) / 3.0
			if c.r > c.b + 0.20 and c.r > 0.47:
				v46_amber += 1
	v46_lum /= float(v46_img.get_width()
			* v46_img.get_height())
	_check(v46_amber > 8000,
			"winter desert preview v46 amber %d px"
			% v46_amber)
	_check(v46_lum > 0.47 and v46_lum < 0.65,
			"winter desert preview v46 snow lum %f"
			% v46_lum)

	# Visual debts v7 2026-12-26: city roof rows 2-4 were
	# retextured by colour family -- grass, pond water with
	# lotus flowers, sand -- so a slate-roof building read as
	# a pond in the commercial district.  Rows 2-4 must stay
	# bark roofs (moss/slate/amber tints of row 1): almost no
	# pond-teal or lotus-pink pixels, no white mosaic, and the
	# three rows must remain distinct from each other.
	for roof_img: Image in [city_img, winter_city_img]:
		var row_means: Array = []
		for roof_y: int in [2, 3, 4]:
			var teal := 0
			var pink := 0
			var white := 0
			var mean := Color(0, 0, 0)
			for y in range(50):
				for x in range(450):
					var c := roof_img.get_pixel(x, roof_y * 50 + y)
					mean += c
					if c.b > c.g + 0.06 and c.g > c.r + 0.06:
						teal += 1
					if c.r > 0.67 and c.b > 0.51 \
							and c.g > 0.39 and c.g < 0.78:
						pink += 1
					if (c.r + c.g + c.b) / 3.0 > 0.88:
						white += 1
			mean /= 22500.0
			row_means.append(mean)
			_check(teal < 225,
					"city roof row %d pond water is back (%d px)"
					% [roof_y, teal])
			_check(pink < 45,
					"city roof row %d lotus flowers are back (%d px)"
					% [roof_y, pink])
			_check(white < 450,
					"city roof row %d white mosaic (%d px)"
					% [roof_y, white])
		for i in range(3):
			for j in range(i + 1, 3):
				var a: Color = row_means[i]
				var b: Color = row_means[j]
				var diff := (absf(a.r - b.r) + absf(a.g - b.g)
						+ absf(a.b - b.b)) / 3.0
				_check(diff > 0.024,
						"city roof rows %d/%d merged (%f)"
						% [i + 2, j + 2, diff])

	# Visual debts v8 2026-12-26: winter city rows 7-9 were
	# the last untreated atlas rows -- hard white painted over
	# the shopfronts (22-62% near-white px per tile), parking
	# bay lines as white square outlines, arrow/helipad as
	# white stamps.  Rows must carry almost no near-white px
	# and the road arrow must stay readable.
	for facade_y: int in [7, 8, 9]:
		var facade_white := 0
		for y in range(50):
			for x in range(450):
				var c := winter_city_img.get_pixel(
						x, facade_y * 50 + y)
				if (c.r + c.g + c.b) / 3.0 > 0.78:
					facade_white += 1
		_check(facade_white < 225,
				"winter city row %d hard-white paint (%d px)"
				% [facade_y, facade_white])
	var arrow_max := 0.0
	var arrow_total := 0.0
	for y in range(50):
		for x in range(50):
			var c := winter_city_img.get_pixel(100 + x, 400 + y)
			var v := (c.r + c.g + c.b) / 3.0
			arrow_max = maxf(arrow_max, v)
			arrow_total += v
	_check(arrow_max > arrow_total / 2500.0 + 0.18,
			"winter city road arrow washed out (%f vs %f)"
			% [arrow_max, arrow_total / 2500.0])

	# Visual debts v4 2026-12-26: island decor patches (1,3)
	# brown mushrooms and (6,3) small stones sat on dark ground
	# (mean lum 91 vs grass 141) and read as hard dark squares;
	# the summer bush was a cropped sheet (sliced second bush,
	# straight left cut) with a magenta chroma fringe.  Decor
	# means/borders must sit near the grass, bush must carry
	# almost no purple pixels and one centred canopy.
	var grass_total := 0.0
	for y in range(50):
		for x in range(50):
			var c := island_img.get_pixel(x, 450 + y)
			grass_total += (c.r + c.g + c.b) / 3.0
	var grass_mean := grass_total / 2500.0
	for decor_tile: Vector2i in [Vector2i(1, 3), Vector2i(6, 3)]:
		var decor_total := 0.0
		var decor_border := 0.0
		var decor_border_n := 0
		for y in range(50):
			for x in range(50):
				var c := island_img.get_pixel(
						decor_tile.x * 50 + x,
						decor_tile.y * 50 + y)
				var v := (c.r + c.g + c.b) / 3.0
				decor_total += v
				if x == 0 or y == 0 or x == 49 or y == 49:
					decor_border += v
					decor_border_n += 1
		_check(decor_total / 2500.0 > grass_mean - 0.10,
				"island decor %s dark square again (%f vs %f)"
				% [decor_tile, decor_total / 2500.0, grass_mean])
		_check(absf(decor_border / decor_border_n - grass_mean) < 0.06,
				"island decor %s hard square edge (%f vs %f)"
				% [decor_tile, decor_border / decor_border_n,
				grass_mean])
	for bush_path: String in ["res://sprites/bush.png",
			"res://sprites/winter/bush.png"]:
		var bush_img: Image = (load(bush_path) as Texture2D).get_image()
		if bush_img.is_compressed():
			bush_img.decompress()
		var purple := 0
		for y in bush_img.get_height():
			for x in bush_img.get_width():
				var c := bush_img.get_pixel(x, y)
				if c.a > 0.04 and c.r > c.g + 0.10 \
						and c.b > c.g + 0.06:
					purple += 1
		_check(purple < 150,
				"%s magenta fringe is back (%d px)"
				% [bush_path, purple])
		var used := bush_img.get_used_rect()
		_check(absf(used.get_center().x
				- bush_img.get_width() / 2.0) < 12.0,
				"%s canopy off-centre (%s)" % [bush_path, used])

	# Visual debts v5 2026-12-26: iso obstacle atlases carried
	# a semi-transparent magenta chroma fringe along every
	# sprite edge (thousands of purple px, mean alpha ~0.2);
	# interior magenta is real art (pink goal, flowers, red
	# cars) and must stay.  No semi-transparent purple px may
	# sit within 2 px of transparency.
	for iso_path: String in ["res://sprites/iso/island.png",
			"res://sprites/iso/city.png",
			"res://sprites/iso/desert.png",
			"res://sprites/winter/iso/island.png",
			"res://sprites/winter/iso/city.png"]:
		var iso_img: Image = (load(iso_path) as Texture2D) \
				.get_image()
		if iso_img.is_compressed():
			iso_img.decompress()
		var edge_fringe := 0
		var opaque_purple := 0
		for y in iso_img.get_height():
			for x in iso_img.get_width():
				var c := iso_img.get_pixel(x, y)
				if c.a <= 0.04 or c.r <= c.g + 0.10 \
						or c.b <= c.g + 0.06:
					continue
				if c.a >= 0.86:
					opaque_purple += 1
					continue
				var near_clear := false
				for dy in range(-2, 3):
					for dx in range(-2, 3):
						var nx := x + dx
						var ny := y + dy
						if nx < 0 or ny < 0 \
								or nx >= iso_img.get_width() \
								or ny >= iso_img.get_height() \
								or iso_img.get_pixel(nx, ny).a \
										<= 0.04:
							near_clear = true
				if near_clear:
					edge_fringe += 1
		_check(edge_fringe < 60,
				"%s magenta edge fringe is back (%d px)"
				% [iso_path, edge_fringe])
		if iso_path.ends_with("iso/city.png"):
			_check(opaque_purple > 1500,
					"%s interior magenta art lost (%d px)"
					% [iso_path, opaque_purple])

	# --- 2. Weapon in front of armor. ---
	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await process_frame
	var weapon_pivot := player.get_node("WeaponPivot") as Node2D
	var melee_pivot := player.get_node("MeleePivot") as Node2D
	var chest := player.get_node_or_null("ArmorSprite_chest") as Sprite2D
	var head := player.get_node_or_null("ArmorSprite_head") as Sprite2D
	_check(chest != null and head != null, "armor overlays missing")
	if chest != null and head != null:
		_check(weapon_pivot.z_index > chest.z_index,
				"weapon z %d hides behind chest armor z %d"
				% [weapon_pivot.z_index, chest.z_index])
		_check(weapon_pivot.z_index > head.z_index,
				"weapon z %d hides behind head armor z %d"
				% [weapon_pivot.z_index, head.z_index])
	_check(melee_pivot.z_index > weapon_pivot.z_index,
			"melee slash z %d is not above the weapon z %d"
			% [melee_pivot.z_index, weapon_pivot.z_index])
	player.queue_free()

	# --- 3. Chunky weapon art, whole set in one style. ---
	# item_id -> [min used width, min used height, min opaque px]
	var gun_minimums := {
		"pistol": [26, 13, 250],
		"smg": [46, 20, 500],
		"shotgun": [36, 13, 200],
		"rifle": [36, 13, 200],
	}
	for item_id: String in gun_minimums:
		var texture := load("res://sprites/weapons/%s.png" % item_id) \
				as Texture2D
		_check(texture != null, "%s sprite missing" % item_id)
		if texture == null:
			continue
		var image := texture.get_image()
		var used := image.get_used_rect()
		_check(used.size.x >= int(gun_minimums[item_id][0]),
				"%s is only %d px wide" % [item_id, used.size.x])
		_check(used.size.y >= int(gun_minimums[item_id][1]),
				"%s is only %d px tall, still a stick"
				% [item_id, used.size.y])
		var opaque := 0
		var cyan := 0
		var wood := 0
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.5:
					continue
				opaque += 1
				# ROOTRING rifle scope is an amber resin lens, not cyan glass.
				if pixel.r > 0.85 and pixel.g > 0.45 and pixel.g < 0.85 \
						and pixel.b < 0.35:
					cyan += 1
				if pixel.r > 0.45 and pixel.g > 0.25 and pixel.b < 0.3:
					wood += 1
		_check(opaque >= int(gun_minimums[item_id][2]),
				"%s has only %d opaque px, still a stick"
				% [item_id, opaque])
		_check(wood >= 20,
				"%s lost its wooden furniture (%d wood px)"
				% [item_id, wood])
		if item_id == "rifle":
			_check(cyan >= 4,
					"rifle amber scope lens is missing (%d amber px)" % cyan)

	print("Solid outline + weapon readability failures: %d" % failures)
	quit(1 if failures > 0 else 0)


## True when the point itself lies inside a collision polygon (not
## merely in a cell whose tile has one somewhere — a tree's contour
## sits inside its own grass cell, which is exactly right).
func _is_solid(layer: TileMapLayer, world_position: Vector2) -> bool:
	var local := layer.to_local(world_position)
	var cell := layer.local_to_map(local)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var neighbour := cell + Vector2i(dx, dy)
			var data := layer.get_cell_tile_data(neighbour)
			if data == null:
				continue
			var offset := local - layer.map_to_local(neighbour)
			for polygon_index in data.get_collision_polygons_count(0):
				var points := data.get_collision_polygon_points(
						0, polygon_index)
				if Geometry2D.is_point_in_polygon(offset, points):
					return true
	return false
