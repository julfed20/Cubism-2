class_name WinterMapDecor
extends Node2D
## Festive set dressing scattered over a winter map: Christmas trees
## with twinkling lights, snowmen, gift boxes and soft snow drifts.
## Placement is deterministic (seeded by map name) on walkable ground
## cells only, spaced out and kept away from spawns/chests/portals, so
## it never blocks a route or hides loot: pure decoration, no collision.
## Rendering is draw-call cheap: drifts/shadows/tree lights are three
## MultiMeshes (one draw call each, whole map), trees/snowmen/gifts are
## plain sprites the renderer culls off-screen. Under the characters
## (z -1); only light colours update, a few times a second.

const LIGHT_COLORS: Array[Color] = [
	Color("da7162"), Color("e2b773"), Color("83c1d5"),
	Color("e59e87"), Color("95cb7d"),
]

var _items: Array[Dictionary] = []  # {pos: Vector2, kind: String, phase}
var _drifts: Array[Vector2] = []
var _time: float = 0.0
var _redraw_timer: float = 0.0
var _light_mesh: MultiMesh
var _light_phases: Array[float] = []


## Build decor for a loaded map instance. Returns the item count.
func setup(map_instance: Node, map_name: String) -> int:
	z_index = -1
	var ground: TileMapLayer = null
	for node: Node in map_instance.find_children(
			"*", "TileMapLayer", true, false):
		if node.is_in_group("ground_tiles"):
			ground = node as TileMapLayer
			break
	if ground == null:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("winter-" + map_name)
	var avoid: Array[Vector2] = []
	for group_name: String in ["player_spawn", "chest_spawn"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if node is Node2D:
				avoid.append((node as Node2D).global_position)
	var cells: Array[Vector2i] = ground.get_used_cells()
	# Sort on a seeded hash so every peer sees the same decor.
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return hash(Vector3i(a.x, a.y, rng.seed)) \
			< hash(Vector3i(b.x, b.y, rng.seed)))
	var kinds: Array[String] = ["tree", "snowman", "tree", "gift", "tree"]
	var placed: Array[Vector2] = []
	var max_items: int = 18 if map_name == "City" else 14
	for cell: Vector2i in cells:
		if _items.size() >= max_items and _drifts.size() >= 130:
			break
		var tile_data: TileData = ground.get_cell_tile_data(cell)
		if tile_data == null or tile_data.get_collision_polygons_count(0) > 0:
			continue
		if ground.tile_set.get_custom_data_layer_by_name("surface") >= 0:
			var surface: String = str(tile_data.get_custom_data("surface"))
			if surface not in ["grass", "stone", "wood"]:
				continue
		var pos: Vector2 = ground.to_global(ground.map_to_local(cell))
		var too_close: bool = false
		for other: Vector2 in avoid:
			if pos.distance_to(other) < 190.0:
				too_close = true
				break
		if too_close:
			continue
		if _drifts.size() < 130 and rng.randf() < 0.05:
			_drifts.append(pos + Vector2(
				rng.randf_range(-14.0, 14.0), rng.randf_range(-10.0, 10.0)))
		if _items.size() >= max_items:
			continue
		var spaced: bool = true
		for other: Vector2 in placed:
			if pos.distance_to(other) < 430.0:
				spaced = false
				break
		if not spaced:
			continue
		placed.append(pos)
		_items.append({
			"pos": pos,
			"kind": kinds[_items.size() % kinds.size()],
			"phase": rng.randf_range(0.0, TAU),
		})
	_build_visuals()
	return _items.size()


func _process(delta: float) -> void:
	_time += delta
	_redraw_timer -= delta
	if _redraw_timer <= 0.0 and _light_mesh != null:
		_redraw_timer = 0.35
		for i in range(_light_phases.size()):
			var twinkle: float = 0.5 + 0.5 * sin(
				_time * 4.0 + _light_phases[i])
			var color: Color = LIGHT_COLORS[i % LIGHT_COLORS.size()]
			_light_mesh.set_instance_color(i,
				Color(color, 0.55 + 0.45 * twinkle))


func _dot_texture() -> ImageTexture:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
			image.set_pixel(x, y,
				Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)


func _make_multimesh(count: int, texture: Texture2D) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.mesh = quad
	mesh.instance_count = count
	var instance := MultiMeshInstance2D.new()
	instance.multimesh = mesh
	instance.texture = texture
	add_child(instance)
	return mesh


func _build_visuals() -> void:
	var dot := _dot_texture()
	# Snow drifts: soft white mounds over the ground tiles.
	if not _drifts.is_empty():
		var drift_mesh := _make_multimesh(_drifts.size(), dot)
		for i in range(_drifts.size()):
			drift_mesh.set_instance_transform_2d(i, Transform2D(
				0.0, Vector2(36, 15), 0.0, to_local(_drifts[i])))
			drift_mesh.set_instance_color(i, Color(1, 1, 1, 0.38))
	# Item shadows in one multimesh.
	if not _items.is_empty():
		var shadow_mesh := _make_multimesh(_items.size(), dot)
		for i in range(_items.size()):
			var radius: float = 34.0 if _items[i]["kind"] == "tree" \
				else (26.0 if _items[i]["kind"] == "snowman" else 20.0)
			shadow_mesh.set_instance_transform_2d(i, Transform2D(
				0.0, Vector2(radius, radius * 0.30), 0.0,
				to_local(_items[i]["pos"]) + Vector2(0, 2)))
			shadow_mesh.set_instance_color(i,
				Color(0.114, 0.251, 0.369, 0.28))
	# Trees / snowmen / gifts as cullable sprites; collect tree lights.
	var light_positions: Array[Vector2] = []
	for item: Dictionary in _items:
		var pos: Vector2 = to_local(item["pos"])
		match str(item["kind"]):
			"tree":
				_add_sprite(WinterTheme.CHRISTMAS_TREE,
					pos + Vector2(0, -59), 0.836)
				for i in range(9):
					var t: float = float(i) / 8.0
					var angle: float = float(item["phase"]) + t * TAU * 2.2
					light_positions.append(pos + Vector2(
						cos(angle) * lerpf(8.0, 34.0, t),
						-104.0 + t * 82.0))
					_light_phases.append(float(item["phase"]) + i * 1.9)
			"snowman":
				_add_sprite(WinterTheme.SNOWMAN,
					pos + Vector2(0, -38), 0.833)
			"gift":
				_add_sprite(WinterTheme.GIFT, pos + Vector2(0, -21), 0.875)
				var second := _add_sprite(WinterTheme.GIFT,
					pos + Vector2(23, -13), 0.625)
				second.modulate = Color(0.788, 0.918, 0.961)
	if not light_positions.is_empty():
		_light_mesh = _make_multimesh(light_positions.size(), dot)
		for i in range(light_positions.size()):
			_light_mesh.set_instance_transform_2d(i, Transform2D(
				0.0, Vector2(6, 6), 0.0, light_positions[i]))
			_light_mesh.set_instance_color(i,
				Color(LIGHT_COLORS[i % LIGHT_COLORS.size()], 0.9))


func _add_sprite(texture: Texture2D, pos: Vector2,
		scale_factor: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = pos
	sprite.scale = Vector2.ONE * scale_factor
	add_child(sprite)
	return sprite
