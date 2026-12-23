class_name SolidOutline
extends Node2D

## Black contour around everything the hero cannot walk through.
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
## For objects whose collision polygon is inset inside the tile
## (a tree trunk, a rock, a car), the contour must hug the visible
## TEXTURE, not the hitbox (owner playtest 2026-12-23, 1:06: small
## black hitbox squares floated in the middle of trees whose canopy
## borders had no contour at all). Those tiles get an outline around
## the object as painted in the atlas (see _texture_outline_points).
## Collinear runs are merged and the result is split into spatial
## chunks with custom canvas rects, so the renderer only submits the
## chunks on screen (the City perimeter is thousands of raw edges).

const OUTLINE_COLOR := Color(0.01, 0.01, 0.02, 0.95)
const OUTLINE_WIDTH := 5.0
const CHUNK_SIZE := 800.0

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
			var center := layer.map_to_local(cell)
			var alternative := layer.get_cell_alternative_tile(cell)
			for polygon_index in polygon_count:
				var points := data.get_collision_polygon_points(0, polygon_index)
				if _is_inset_polygon(points, layer.tile_set.tile_size):
					points = _texture_outline_points(layer, cell)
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


## True when the collision polygon floats inside its tile without
## touching any tile edge (tree trunk, rock, mushroom, car...).
## Full-tile and edge-to-edge polygons (buildings, water, fences,
## shores) already outline the texture boundary via the perimeter.
static func _is_inset_polygon(points: PackedVector2Array,
		tile_size: Vector2i) -> bool:
	var half := Vector2(tile_size) * 0.5
	for point: Vector2 in points:
		if absf(point.x) >= half.x - 0.5 \
				or absf(point.y) >= half.y - 0.5:
			return false
	return points.size() >= 3


static var _texture_outline_cache: Dictionary = {}


## Outline points (tile-local) around the object as painted in the
## atlas tile, instead of around its smaller hitbox. The object's
## bounds are measured from the atlas image itself: background
## colours are the most common border colours (grass / snow /
## pavement / sand around the object), object pixels are the ones
## far from every background colour, and rows/columns need a few
## object pixels so ground speckles cannot stretch the bounds.
## Cached per atlas tile; only ~30 distinct inset tiles exist.
static func _texture_outline_points(layer: TileMapLayer,
		cell: Vector2i) -> PackedVector2Array:
	var tile_size := Vector2(layer.tile_set.tile_size)
	var half := tile_size * 0.5
	var source_id: int = layer.get_cell_source_id(cell)
	var atlas_coords: Vector2i = layer.get_cell_atlas_coords(cell)
	var source := layer.tile_set.get_source(source_id) \
			as TileSetAtlasSource
	if source == null or source.texture == null:
		return _rect_outline_points(Rect2(-half, tile_size))
	var cache_key := "%s|%d|%s" % [source.texture.resource_path,
			source_id, str(atlas_coords)]
	if _texture_outline_cache.has(cache_key):
		return _texture_outline_cache[cache_key]
	var points := _measure_texture_outline(source, atlas_coords,
			tile_size)
	_texture_outline_cache[cache_key] = points
	return points


static func _measure_texture_outline(source: TileSetAtlasSource,
		atlas_coords: Vector2i, tile_size: Vector2) -> PackedVector2Array:
	var half := tile_size * 0.5
	var region: Rect2i = source.get_tile_texture_region(atlas_coords)
	var image: Image = source.texture.get_image()
	if image == null or region.size.x <= 0 or region.size.y <= 0:
		return _rect_outline_points(Rect2(-half, tile_size))
	if image.is_compressed():
		image.decompress()
	# Background reference colours: the most common border colours.
	var border_counts: Dictionary = {}
	var border_colors: Dictionary = {}
	for i in region.size.x:
		for edge_y: int in [0, region.size.y - 1]:
			var c: Color = image.get_pixel(
					region.position.x + i, region.position.y + edge_y)
			var key := "%d,%d,%d" % [roundi(c.r * 255.0),
					roundi(c.g * 255.0), roundi(c.b * 255.0)]
			border_counts[key] = int(border_counts.get(key, 0)) + 1
			border_colors[key] = c
	for i in region.size.y:
		for edge_x: int in [0, region.size.x - 1]:
			var c: Color = image.get_pixel(
					region.position.x + edge_x, region.position.y + i)
			var key := "%d,%d,%d" % [roundi(c.r * 255.0),
					roundi(c.g * 255.0), roundi(c.b * 255.0)]
			border_counts[key] = int(border_counts.get(key, 0)) + 1
			border_colors[key] = c
	var sorted_keys: Array = border_counts.keys()
	sorted_keys.sort_custom(func(a: String, b: String) -> bool:
			return int(border_counts[a]) > int(border_counts[b]))
	var references: Array[Color] = []
	for key: String in sorted_keys.slice(0, 4):
		references.append(border_colors[key])
	# Object mask density per row/column.
	var row_counts: Array[int] = []
	row_counts.resize(region.size.y)
	var column_counts: Array[int] = []
	column_counts.resize(region.size.x)
	for y in region.size.y:
		for x in region.size.x:
			var c: Color = image.get_pixel(
					region.position.x + x, region.position.y + y)
			var nearest: float = INF
			for reference: Color in references:
				var d: float = Vector3(c.r - reference.r,
						c.g - reference.g, c.b - reference.b).length()
				nearest = minf(nearest, d)
			if nearest > 0.15:
				row_counts[y] += 1
				column_counts[x] += 1
	var min_density: int = maxi(3, region.size.x / 12)
	var bounds := Rect2i()
	var found := false
	for x in region.size.x:
		if column_counts[x] >= min_density:
			if not found:
				bounds.position.x = x
				found = true
			bounds.end.x = x + 1
	found = false
	for y in region.size.y:
		if row_counts[y] >= min_density:
			if not found:
				bounds.position.y = y
				found = true
			bounds.end.y = y + 1
	if bounds.size.x < 8 or bounds.size.y < 8:
		return _rect_outline_points(Rect2(-half, tile_size))
	# Pixel bounds -> tile-local, padded a little so the black line
	# sits on the texture border, not inside the object.
	var local := Rect2(
			-half + Vector2(bounds.position) / Vector2(region.size)
					* tile_size,
			Vector2(bounds.size) / Vector2(region.size) * tile_size)
	local = local.grow(2.0).intersection(Rect2(-half, tile_size))
	return _rect_outline_points(local)


## Rectangle with cut corners: hugs round canopies/rocks/cars
## without the empty square corners a plain rect would draw.
static func _rect_outline_points(rect: Rect2) -> PackedVector2Array:
	var cut: float = clampf(minf(rect.size.x, rect.size.y) * 0.28,
			4.0, 14.0)
	cut = minf(cut, minf(rect.size.x, rect.size.y) * 0.5 - 1.0)
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y),
		Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
		Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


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
	for segment: Vector4 in segments:
		var a := Vector2(segment.x, segment.y)
		var b := Vector2(segment.z, segment.w)
		draw_line(a, b, OUTLINE_COLOR, OUTLINE_WIDTH, true)
		# Round joints so corners and diagonal joins have no gaps.
		draw_circle(a, OUTLINE_WIDTH * 0.5, OUTLINE_COLOR)
		draw_circle(b, OUTLINE_WIDTH * 0.5, OUTLINE_COLOR)
