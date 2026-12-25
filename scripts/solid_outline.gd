class_name SolidOutline
extends Node2D

## Volume shading around everything the hero cannot walk through.
##
## Play-test feedback (2026-12-23): it was impossible to tell which
## objects have collision and which are walk-through decoration, so
## every impassable thing now wears the same black outline and
## pass-through things (bushes, chests, pickups, ground decor) do not.
##
## The solid world is the playable TileMapLayer's physics polygons
## (buildings, walls, fences, trees, rocks, crates, water...). For
## full-tile solids the outline is the polygons' outer perimeter:
## every edge is collected, edges shared by two neighbouring solid
## tiles cancel out, and what remains is one contour around the
## whole building, not a grid over every tile.
##
## Obstacle objects that stand on a ground background (trees, rocks,
## cars, fences, crates...) do NOT get a runtime contour: their black
## outline is baked into the atlas PNGs, drawn around the object's
## own silhouette (tools/bake_obstacle_outlines.py; owner playtests
## 2026-12-23: hitbox squares inside tree canopies, then a runtime
## octagon around the texture bounds, were both "not by the
## texture"). BAKED_OUTLINE_TILES lists those tiles so this layer
## never draws a second rectangle around them. Full-surface solids
## (buildings, walls, water, shores) keep the runtime perimeter:
## a baked per-tile border would grid a whole building.
## Collinear runs are merged and the result is split into spatial
## chunks with custom canvas rects, so the renderer only submits the
## chunks on screen (the City perimeter is thousands of raw edges).

## Owner 2026-12-25: NO black contour anywhere. Collision reads
## from volume instead: contact shadow, warm side face (height),
## light top rim. OUTLINE_COLOR kept as the warm side-face colour
## for API/test compatibility; it is not black and not an outline.
##
## Owner later the same day: "Давай еще объемнее" -- a gradient and
## a 7 px warm line still read flat, so full-solid blocks now get a
## REAL extruded face: along every south/east perimeter run of a
## building/wall block this layer draws a textured frontal/side
## face FACE_HEIGHT px tall (bark/root/stone strata, lit ledge on
## top, shaded base; snow ledge in winter) hanging over the ground
## in front of the block, with the contact shadow under it.  The
## block's own tiles stay the lit top surface.  Obstacle-object
## tiles (trees/cars/rocks) carry the same extrusion baked into
## their atlas art (tools/rootring_extrude_obstacles.py) and are
## excluded here, so nothing gets a double face.  Water/shore
## perimeters get no face: a lake is not a raised block.
const OUTLINE_COLOR := Color(0.36, 0.24, 0.14, 0.55)
const SHADOW_COLOR := Color(0.18, 0.14, 0.09, 0.32)
const RIM_COLOR := Color(1.0, 0.93, 0.78, 0.38)
const OUTLINE_WIDTH := 7.0
const CHUNK_SIZE := 800.0
## Frontal face height in world px (a tile is 50): tall enough to
## read as a wall at phone zoom, short enough to never hide the
## hero standing in front of the block (faces draw at z -1, hero 0).
const FACE_HEIGHT := 16.0
const FACE_TEXTURE: Texture2D = preload("res://sprites/obstacle_face.png")
const FACE_TEXTURE_WINTER: Texture2D = \
		preload("res://sprites/winter/obstacle_face.png")

## Atlas tiles whose obstacle outline is baked into the texture
## (source id -> atlas coords). Keep in sync with
## tools/bake_obstacle_outlines.py ATLASES.
const BAKED_OUTLINE_TILES := {
	2: [Vector2i(0, 5), Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
			Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5),
			Vector2i(7, 5), Vector2i(8, 5), Vector2i(4, 8),
			Vector2i(7, 8), Vector2i(0, 10), Vector2i(2, 10),
			Vector2i(6, 10), Vector2i(7, 10), Vector2i(8, 10),
			Vector2i(0, 11), Vector2i(1, 11), Vector2i(2, 11),
			Vector2i(3, 11), Vector2i(4, 11), Vector2i(5, 11),
			Vector2i(6, 11), Vector2i(7, 11), Vector2i(8, 11),
			Vector2i(0, 12), Vector2i(1, 12), Vector2i(2, 12),
			Vector2i(3, 12), Vector2i(4, 12), Vector2i(5, 12),
			Vector2i(7, 12), Vector2i(8, 12)],
	3: [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
			Vector2i(4, 2), Vector2i(5, 2), Vector2i(6, 2),
			Vector2i(7, 2), Vector2i(8, 2), Vector2i(7, 3),
			Vector2i(8, 3), Vector2i(8, 4), Vector2i(0, 5),
			Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5),
			Vector2i(4, 5), Vector2i(5, 5), Vector2i(6, 5),
			Vector2i(7, 5),
			Vector2i(8, 5), Vector2i(5, 6), Vector2i(6, 6),
			Vector2i(8, 6)],
	4: [Vector2i(3, 1), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1),
			Vector2i(7, 1), Vector2i(8, 1), Vector2i(1, 2),
			Vector2i(3, 2), Vector2i(4, 2), Vector2i(5, 2),
			Vector2i(6, 2), Vector2i(8, 3)],
}


static func is_baked_outline_tile(source_id: int,
		atlas_coords: Vector2i) -> bool:
	return atlas_coords in BAKED_OUTLINE_TILES.get(source_id, [])

## Segments this node draws itself (chunk children only; the root
## built by build_for_map() just holds the chunks).
var segments: Array[Vector4] = []
## Extruded faces this chunk draws: {a, b, offset} dictionaries,
## the face quad is a -> b -> b + offset -> a + offset.
var faces: Array[Dictionary] = []
## Total merged perimeter segments across all chunks (tests/QA).
var segment_count: int = 0
## Total extruded faces across all chunks (tests/QA).
var face_count: int = 0


## Build the outline for a loaded map instance and return the root
## node to add under it. Only the playable layer (group
## "ground_tiles") counts: the Backdrop layer is scenery behind it
## (open sea / surrounding ground) and the invisible BoundaryWalls
## sit outside the tile rect, so neither gets a contour.
static func build_for_map(map_instance: Node) -> SolidOutline:
	var root := SolidOutline.new()
	root.name = "SolidOutline"
	# Above the tiles (-3) and ground scorch (-2), level with resin /
	# shadows (-1, drawn later from Entities) and below every
	# character (0): the contour hugs the object without ever
	# covering the hero.
	root.z_index = -1
	var layers: Array[TileMapLayer] = []
	for node: Node in map_instance.find_children("*", "TileMapLayer", true, false):
		var layer := node as TileMapLayer
		if layer.is_in_group("ground_tiles"):
			layers.append(layer)
	var merged := merge_collinear(perimeter_segments(layers, map_instance))
	root.segment_count = merged.size()
	var all_faces := _extruded_faces(merged, layers, map_instance)
	root.face_count = all_faces.size()
	var chunks: Dictionary = {}
	for segment: Vector4 in merged:
		var mid := Vector2((segment.x + segment.z) * 0.5,
				(segment.y + segment.w) * 0.5)
		var key := Vector2i(floori(mid.x / CHUNK_SIZE),
				floori(mid.y / CHUNK_SIZE))
		if not chunks.has(key):
			chunks[key] = {"segments": [] as Array[Vector4],
					"faces": [] as Array[Dictionary]}
		(chunks[key]["segments"] as Array[Vector4]).append(segment)
	for face: Dictionary in all_faces:
		var mid: Vector2 = ((face["a"] as Vector2)
				+ (face["b"] as Vector2)) * 0.5
		var key := Vector2i(floori(mid.x / CHUNK_SIZE),
				floori(mid.y / CHUNK_SIZE))
		if not chunks.has(key):
			chunks[key] = {"segments": [] as Array[Vector4],
					"faces": [] as Array[Dictionary]}
		(chunks[key]["faces"] as Array[Dictionary]).append(face)
	for key: Vector2i in chunks:
		var chunk := SolidOutline.new()
		chunk.name = "Chunk_%d_%d" % [key.x, key.y]
		chunk.segments = chunks[key]["segments"]
		chunk.faces = chunks[key]["faces"]
		chunk.segment_count = chunk.segments.size()
		chunk.face_count = chunk.faces.size()
		# Face UVs run past the strip width on long walls.
		chunk.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		root.add_child(chunk)
		# Let the renderer cull off-screen chunks instead of
		# submitting the whole map perimeter every frame.
		var rect := Rect2(Vector2(key) * CHUNK_SIZE,
				Vector2(CHUNK_SIZE, CHUNK_SIZE)).grow(FACE_HEIGHT + 8.0)
		RenderingServer.canvas_item_set_custom_rect(
				chunk.get_canvas_item(), true, rect)
	return root


## Outer-perimeter edges of every collision polygon on the layers,
## in map_instance local coordinates. Only the boundary between
## solid and walkable space survives: edges are grouped by the line
## they lie on and split at every endpoint on that line, then a
## sub-segment covered by an even number of polygon edges (a wall
## shared by two solid tiles — including partial overlaps, like a
## half-solid shore tile against a full building tile) cancels out,
## while odd coverage is real perimeter.
static func perimeter_segments(layers: Array[TileMapLayer],
		map_instance: Node) -> Array[Vector4]:
	# line key -> {dir, offset, intervals: Array[Vector2] of t-range}
	var lines: Dictionary = {}
	var to_map := Transform2D.IDENTITY
	if map_instance is Node2D:
		to_map = (map_instance as Node2D).get_global_transform().affine_inverse()
	for layer: TileMapLayer in layers:
		if layer.tile_set == null:
			continue
		var layer_to_map := to_map * layer.get_global_transform()
		for cell: Vector2i in layer.get_used_cells():
			var data: TileData = layer.get_cell_tile_data(cell)
			if data == null:
				continue
			var polygon_count := data.get_collision_polygons_count(0)
			if polygon_count == 0:
				continue
			if is_baked_outline_tile(layer.get_cell_source_id(cell),
					layer.get_cell_atlas_coords(cell)):
				continue  # outline already drawn in the atlas texture
			if is_water_tile(layer.get_cell_source_id(cell),
					layer.get_cell_atlas_coords(cell)):
				# A shoreline is not a raised block: no rim, no
				# shadow, no face -- the shore/foam art carries it.
				# (Foam and the row-8 water variants used to get a
				# crisp platform rectangle around the water.)
				continue
			var center := layer.map_to_local(cell)
			var alternative := layer.get_cell_alternative_tile(cell)
			for polygon_index in polygon_count:
				var points := data.get_collision_polygon_points(0, polygon_index)
				for i in points.size():
					var a := layer_to_map * (center
							+ _transform_point(points[i], alternative))
					var b := layer_to_map * (center + _transform_point(
							points[(i + 1) % points.size()], alternative))
					if a.is_equal_approx(b):
						continue
					var dir := (b - a).normalized()
					if dir.x < 0.0 or (is_zero_approx(dir.x) and dir.y < 0.0):
						dir = -dir
					# Canonicalise -0.0, or the same line keys differently
					# depending on which way its edge was wound and the
					# shared wall never cancels.
					if dir.x == 0.0:
						dir.x = 0.0
					if dir.y == 0.0:
						dir.y = 0.0
					var offset := dir.cross(a)
					if offset == 0.0:
						offset = 0.0
					var key := "%.3f,%.3f,%.1f" % [dir.x, dir.y, offset]
					if not lines.has(key):
						lines[key] = {"dir": dir, "offset": offset,
								"intervals": [] as Array[Vector2]}
					var t_a := dir.dot(a)
					var t_b := dir.dot(b)
					(lines[key]["intervals"] as Array[Vector2]).append(
							Vector2(minf(t_a, t_b), maxf(t_a, t_b)))
	var result: Array[Vector4] = []
	for key: String in lines:
		var line: Dictionary = lines[key]
		var dir: Vector2 = line["dir"]
		var offset: float = line["offset"]
		var intervals: Array[Vector2] = line["intervals"]
		var endpoints: Array[float] = []
		for interval: Vector2 in intervals:
			endpoints.append(interval.x)
			endpoints.append(interval.y)
		endpoints.sort()
		var unique: Array[float] = []
		var index_of: Dictionary = {}
		for t: float in endpoints:
			var snapped := roundi(t * 100.0)
			if not index_of.has(snapped):
				index_of[snapped] = unique.size()
				unique.append(t)
		var coverage: Array[int] = []
		coverage.resize(unique.size())
		for interval: Vector2 in intervals:
			coverage[index_of[roundi(interval.x * 100.0)]] += 1
			coverage[index_of[roundi(interval.y * 100.0)]] -= 1
		var perp := Vector2(-dir.y, dir.x)
		var running := 0
		for i in unique.size() - 1:
			running += coverage[i]
			if running % 2 == 1:
				var a := dir * unique[i] + perp * offset
				var b := dir * unique[i + 1] + perp * offset
				result.append(Vector4(a.x, a.y, b.x, b.y))
	return _drop_buried(result, layers, map_instance)


## Some solid polygons overlap their neighbours (a planter pushed
## into a building wall, a car against a facade): the overlapped
## part of their edge is inside the combined solid shape and would
## draw a stray line through it. Drop segments that have solid
## ground on both sides along their whole length; a real perimeter
## always has walkable space on one side.
static func _drop_buried(segments: Array[Vector4],
		layers: Array[TileMapLayer],
		map_instance: Node) -> Array[Vector4]:
	var transforms: Array[Transform2D] = []
	var from_map := Transform2D.IDENTITY
	if map_instance is Node2D:
		from_map = (map_instance as Node2D).get_global_transform()
	for layer: TileMapLayer in layers:
		transforms.append(layer.get_global_transform().affine_inverse()
				* from_map)
	var kept: Array[Vector4] = []
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		var normal := (b - a).normalized().orthogonal()
		var buried := true
		for t: float in [0.25, 0.5, 0.75]:
			var point := a.lerp(b, t)
			if not (_is_solid_point(layers, transforms, point + normal * 2.0)
					and _is_solid_point(layers, transforms,
							point - normal * 2.0)):
				buried = false
				break
		if not buried:
			kept.append(segment)
	return kept


static func _is_solid_point(layers: Array[TileMapLayer],
		transforms: Array[Transform2D], map_point: Vector2) -> bool:
	for index in layers.size():
		var layer := layers[index]
		var local := transforms[index] * map_point
		var cell := layer.local_to_map(local)
		# Neighbouring cells too: an overlapping polygon can reach
		# across its cell boundary into the sampled point.
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var neighbour := cell + Vector2i(dx, dy)
				var data := layer.get_cell_tile_data(neighbour)
				if data == null:
					continue
				var offset := local - layer.map_to_local(neighbour)
				var alternative := layer.get_cell_alternative_tile(neighbour)
				for polygon_index in data.get_collision_polygons_count(0):
					var points := data.get_collision_polygon_points(
							0, polygon_index)
					var transformed := PackedVector2Array()
					for point: Vector2 in points:
						transformed.append(
								_transform_point(point, alternative))
					if Geometry2D.is_point_in_polygon(offset, transformed):
						return true
	return false


## Tile alternative transform flags (flip/transpose) applied to a
## collision-polygon point, mirroring how the tile itself is drawn.
static func _transform_point(point: Vector2, alternative: int) -> Vector2:
	var result := point
	if alternative & TileSetAtlasSource.TRANSFORM_TRANSPOSE:
		result = Vector2(result.y, result.x)
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_H:
		result.x = -result.x
	if alternative & TileSetAtlasSource.TRANSFORM_FLIP_V:
		result.y = -result.y
	return result



## Join touching collinear horizontal/vertical runs (a building wall
## is dozens of 50 px tile edges) into single segments. Diagonal
## edges (octagonal tree/rock shapes) pass through unchanged.
static func merge_collinear(source: Array[Vector4]) -> Array[Vector4]:
	var horizontal: Dictionary = {}
	var vertical: Dictionary = {}
	var result: Array[Vector4] = []
	for segment: Vector4 in source:
		if is_equal_approx(segment.y, segment.w) \
				and not is_equal_approx(segment.x, segment.z):
			var key := roundi(segment.y * 10.0)
			if not horizontal.has(key):
				horizontal[key] = []
			(horizontal[key] as Array).append(
					Vector2(minf(segment.x, segment.z),
							maxf(segment.x, segment.z)))
		elif is_equal_approx(segment.x, segment.z) \
				and not is_equal_approx(segment.y, segment.w):
			var key := roundi(segment.x * 10.0)
			if not vertical.has(key):
				vertical[key] = []
			(vertical[key] as Array).append(
					Vector2(minf(segment.y, segment.w),
							maxf(segment.y, segment.w)))
		else:
			result.append(segment)
	for key: int in horizontal:
		for span: Vector2 in _merge_spans(horizontal[key]):
			result.append(Vector4(span.x, key / 10.0, span.y, key / 10.0))
	for key: int in vertical:
		for span: Vector2 in _merge_spans(vertical[key]):
			result.append(Vector4(key / 10.0, span.x, key / 10.0, span.y))
	return result


static func _merge_spans(spans: Array) -> Array[Vector2]:
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var merged: Array[Vector2] = []
	for span: Vector2 in spans:
		if not merged.is_empty() and span.x <= merged[-1].y + 0.01:
			merged[-1].y = maxf(merged[-1].y, span.y)
		else:
			merged.append(span)
	return merged


## Water/shore atlas tiles: their perimeter is a shoreline, not
## a raised block, so no rim/shadow/face is drawn around them at
## all.  Island source 3 rows 0-1 are sea/shore, (3,6) is foam,
## row 8 x>=4 the deep-water variants; city source 2 row 3 is
## the canal/pool water; desert (7,0) is oasis water.
static func is_water_tile(source_id: int, atlas_coords: Vector2i) -> bool:
	if source_id == 3:
		# Sea/shore rows, foam (3,6), row-8 deep variants.
		return atlas_coords.y <= 1 or atlas_coords == Vector2i(3, 6) \
				or (atlas_coords.y == 8 and atlas_coords.x >= 4)
	if source_id == 2:
		return atlas_coords.y == 3
	if source_id == 4:
		return atlas_coords == Vector2i(7, 0)  # oasis water
	return false


## For every merged perimeter run, decide which side is solid and
## extrude a face on the sides a top-down camera can see: south
## (frontal, full height) and east (side, shorter and diagonal).
## North/west runs are the block's top edge -- rim light only.
static func _extruded_faces(merged: Array[Vector4],
		layers: Array[TileMapLayer], map_instance: Node) \
		-> Array[Dictionary]:
	var transforms: Array[Transform2D] = []
	var from_map := Transform2D.IDENTITY
	if map_instance is Node2D:
		from_map = (map_instance as Node2D).get_global_transform()
	for layer: TileMapLayer in layers:
		transforms.append(layer.get_global_transform().affine_inverse()
				* from_map)
	var result: Array[Dictionary] = []
	for segment: Vector4 in merged:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		if a.distance_to(b) < 6.0:
			continue
		var normal := (b - a).normalized().orthogonal()
		# Vote along the run: a merged wall can pass a junction.
		var solid_plus := 0
		var solid_minus := 0
		for t: float in [0.2, 0.5, 0.8]:
			var point := a.lerp(b, t)
			if _is_solid_point(layers, transforms, point + normal * 3.0):
				solid_plus += 1
			if _is_solid_point(layers, transforms, point - normal * 3.0):
				solid_minus += 1
		if solid_plus == solid_minus:
			continue  # buried or free-standing sliver: no clear side
		var outward := -normal if solid_plus > solid_minus else normal
		var offset := Vector2.ZERO
		if outward.y > 0.55:
			offset = Vector2(4.0, FACE_HEIGHT)       # frontal face
		elif outward.x > 0.55 and outward.y > -0.55:
			offset = Vector2(11.0, 8.0)              # east side face
		elif outward.y > 0.25 and outward.x > 0.25:
			offset = Vector2(8.0, FACE_HEIGHT - 2.0)  # diagonal corner
		else:
			continue  # north/west top edge
		# Shoreline check: sample the solid tile behind the run.
		var inside := a.lerp(b, 0.5) - outward * 14.0
		if _solid_tile_is_water(layers, transforms, inside):
			continue
		result.append({"a": a, "b": b, "offset": offset})
	return result


static func _solid_tile_is_water(layers: Array[TileMapLayer],
		transforms: Array[Transform2D], map_point: Vector2) -> bool:
	for index in layers.size():
		var layer := layers[index]
		var local := transforms[index] * map_point
		var cell := layer.local_to_map(local)
		var source_id := layer.get_cell_source_id(cell)
		if source_id < 0:
			continue
		var data := layer.get_cell_tile_data(cell)
		if data == null or data.get_collision_polygons_count(0) == 0:
			continue
		return is_water_tile(source_id, layer.get_cell_atlas_coords(cell))
	return false


func _draw() -> void:
	# Real height, not contour (owner 2026-12-25, "еще объемнее"):
	# a soft contact shadow cast down-right under the block, the
	# textured frontal/side face extruded along its south/east
	# perimeter, and a light rim on the top edge.  The block's own
	# tiles are the lit top surface; the face hangs over the ground
	# in front of it, so the building/wall stands on the floor.
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a + Vector2(6, FACE_HEIGHT + 3),
				b + Vector2(6, FACE_HEIGHT + 3),
				Color(SHADOW_COLOR, 0.20), 9.0, true)
	var face_texture: Texture2D = FACE_TEXTURE_WINTER \
			if WinterTheme.is_active() else FACE_TEXTURE
	for face: Dictionary in faces:
		var a: Vector2 = face["a"]
		var b: Vector2 = face["b"]
		var offset: Vector2 = face["offset"]
		# UVs are normalized (0..1 across the strip; pixel-space
		# UVs wrapped the snow ledge into venetian blinds, seen in
		# game).  u repeats along the wall, offset by position so
		# neighbouring walls do not share one motif; v maps the
		# strip's top half (ledge -> shaded base) onto the face.
		var u0 := fposmod(a.x * 0.37 + a.y * 0.91, 256.0) / 256.0
		var u1 := u0 + a.distance_to(b) * 0.55 / 256.0
		var points := PackedVector2Array([a, b, b + offset, a + offset])
		var uvs := PackedVector2Array([Vector2(u0, 0), Vector2(u1, 0),
				Vector2(u1, 0.47), Vector2(u0, 0.47)])
		draw_polygon(points, PackedColorArray([Color.WHITE]), uvs,
				face_texture)
		# Shaded base line where the face meets the ground.
		draw_line(a + offset, b + offset,
				Color(0.16, 0.11, 0.07, 0.35), 3.0, true)
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a + Vector2(-1, -2), b + Vector2(-1, -2),
				RIM_COLOR, 3.0, true)
