extends Node2D
## Zombie pathfinding harness: City building between a zombie crowd
## and the hero, grid route drawn, captures the crowd rounding the
## building corner they used to wedge on forever.
## Usage: godot --resolution 1600x900 res://tools/zombie_path_shot.tscn -- \
##   out_dir=/abs/dir

var _out_dir: String = "/tmp/zombie_path_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run.call_deferred()


func _is_solid(tm: TileMapLayer, cell: Vector2i) -> bool:
	var data := tm.get_cell_tile_data(cell)
	return data != null and data.get_collision_polygons_count(0) > 0


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var region := NavigationRegion2D.new()
	add_child(region)
	var map_root := Node2D.new()
	region.add_child(map_root)
	var city: Node = load("res://scenes/maps/City.tscn").instantiate()
	map_root.add_child(city)
	for node: Node in city.find_children("*", "CharacterBody2D", true, false):
		node.queue_free()
	for node: Node in city.find_children("*", "Area2D", true, false):
		node.queue_free()
	await get_tree().process_frame
	var tm := city.get_node("TileMapLayer") as TileMapLayer
	var poly := NavigationPolygon.new()
	poly.agent_radius = 20.0
	poly.parsed_geometry_type = 2
	poly.parsed_collision_mask = 1
	poly.add_outline(PackedVector2Array([
		Vector2(-5000.0, -5000.0), Vector2(5000.0, -5000.0),
		Vector2(5000.0, 5000.0), Vector2(-5000.0, 5000.0)]))
	region.navigation_polygon = poly
	region.bake_navigation_polygon()
	var spot := Vector2i(-42, -24)
	var west: Vector2 = tm.to_global(tm.map_to_local(spot + Vector2i(-5, 0)))
	var east: Vector2 = tm.to_global(tm.map_to_local(spot + Vector2i(5, 0)))
	# Draw the square/diagonal grid route.
	var line := Line2D.new()
	line.width = 7.0
	line.default_color = Color(1.0, 0.85, 0.2, 0.9)
	line.z_index = 5
	for cell: Vector2i in GameZombie.grid_path_cells(
			tm, spot + Vector2i(-5, 0), spot + Vector2i(5, 0)):
		line.add_point(tm.to_global(tm.map_to_local(cell)))
	add_child(line)
	var camera := Camera2D.new()
	camera.position = (west + east) * 0.5 + Vector2(0, -40)
	camera.zoom = Vector2(1.35, 1.35)
	add_child(camera)
	camera.make_current()
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate()
	add_child(player)
	player.global_position = east
	player.hp = 100000.0
	for i: int in range(6):
		var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate()
		zombie.hunts_always = true
		add_child(zombie)
		zombie.global_position = west + Vector2(float(i % 3) * 55.0 - 55.0,
			float(i / 3) * 70.0 - 35.0)
	await get_tree().create_timer(0.4).timeout
	await _shot("zombie-path-start-1600x900.png")
	await get_tree().create_timer(3.2).timeout
	player.global_position = east
	player.hp = 100000.0
	await _shot("zombie-path-corner-1600x900.png")
	await get_tree().create_timer(3.4).timeout
	player.global_position = east
	await _shot("zombie-path-arrived-1600x900.png")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("zombie_path_shot saved ", path, " size=", img.get_size())
