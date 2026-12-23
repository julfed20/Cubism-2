extends Node
## Solid-outline + weapon readability harness: real Game scene,
## armored hero holding the rifle (then shotgun) next to solid map
## objects, so the black contour on impassable things and the gun
## drawing in front of the armor can be checked by eye.
## Usage: godot --resolution 2400x1080 res://tools/solid_outline_shot.tscn -- \
##   out_dir=/abs/dir level=1|2

var _out_dir: String = "/tmp/solid_outline_frames"
var _level: int = 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() != 2:
			continue
		if parts[0] == "out_dir":
			_out_dir = parts[1]
		elif parts[0] == "level":
			_level = int(parts[1])
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	GameState.current_level = _level
	GameState.current_mode = "classic"
	var inst: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(inst)
	get_tree().current_scene = inst
	await get_tree().create_timer(1.6).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	if player == null:
		push_error("solid_outline_shot: local player not found")
		get_tree().quit(1)
		return
	# Stand where solid objects fill the frame: Island hut clearing /
	# City avenue between buildings.
	player.global_position = Vector2(-520, -180) if _level == 1 \
			else Vector2(-625, -125)
	player.hp = 100000.0
	player.collect_item("combat_helmet")
	player.collect_item("steel_chestplate")
	player.collect_item("rifle")
	player.collect_item("shotgun")
	_select(player, "rifle")
	get_viewport().warp_mouse(Vector2(1900, 540))
	await get_tree().create_timer(0.5).timeout
	await _shot("outline-rifle-armor-level%d.png" % _level)
	_select(player, "shotgun")
	await get_tree().create_timer(0.5).timeout
	await _shot("outline-shotgun-armor-level%d.png" % _level)
	print("solid_outline_shot done level=", _level)
	get_tree().quit()


func _select(player: GamePlayer, item_id: String) -> void:
	for index in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == item_id:
			player.select_inventory_slot(index)
			return


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("solid_outline_shot saved ", path, " size=", img.get_size())
