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
const OUTLINE_COLOR := Color(0.36, 0.24, 0.14, 0.55)
const SHADOW_COLOR := Color(0.18, 0.14, 0.09, 0.32)
const RIM_COLOR := Color(1.0, 0.93, 0.78, 0.55)
const OUTLINE_WIDTH := 7.0
const CHUNK_SIZE := 800.0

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
			Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5),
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
## Total merged perimeter segments across all chunks (tests/QA).
var segment_count: int = 0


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
	var chunks: Dictionary = {}
	for segment: Vector4 in merged:
		var mid := Vector2((segment.x + segment.z) * 0.5,
				(segment.y + segment.w) * 0.5)
		var key := Vector2i(floori(mid.x / CHUNK_SIZE),
				floori(mid.y / CHUNK_SIZE))
		if not chunks.has(key):
			chunks[key] = [] as Array[Vector4]
		(chunks[key] as Array[Vector4]).append(segment)
	for key: Vector2i in chunks:
		var chunk := SolidOutline.new()
		chunk.name = "Chunk_%d_%d" % [key.x, key.y]
		chunk.segments = chunks[key]
		chunk.segment_count = chunk.segments.size()
		root.add_child(chunk)
		# Let the renderer cull off-screen chunks instead of
		# submitting the whole map perimeter every frame.
		var rect := Rect2(Vector2(key) * CHUNK_SIZE,
				Vector2(CHUNK_SIZE, CHUNK_SIZE)).grow(OUTLINE_WIDTH)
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


func _draw() -> void:
	# Volume, not contour (owner 2026-12-25): a soft contact shadow
	# cast down-right, a warm side face below the perimeter (the
	# wall's height), and a light rim on the top edge. Obstacles
	# read as raised 3D objects standing on the floor.
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a + Vector2(5, 10), b + Vector2(5, 10),
			SHADOW_COLOR, 10.0, true)
		draw_circle(a + Vector2(5, 10), 5.0, SHADOW_COLOR)
		draw_circle(b + Vector2(5, 10), 5.0, SHADOW_COLOR)
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a + Vector2(2, 6), b + Vector2(2, 6),
			OUTLINE_COLOR, OUTLINE_WIDTH, true)
		draw_circle(a + Vector2(2, 6), OUTLINE_WIDTH * 0.5, OUTLINE_COLOR)
		draw_circle(b + Vector2(2, 6), OUTLINE_WIDTH * 0.5, OUTLINE_COLOR)
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a + Vector2(-1, -2), b + Vector2(-1, -2),
			RIM_COLOR, 3.0, true)
