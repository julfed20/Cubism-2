extends Node
## Weapon-set readability harness: armored hero holding the pistol,
## then the SMG, with all four guns lying on the ground in a row so
## the shared chunky style and ground sizes can be checked by eye.
## Usage: godot --resolution 2400x1080 res://tools/weapon_sprites_shot.tscn -- \
##   out_dir=/abs/dir

var _out_dir: String = "/tmp/weapon_sprites_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	GameState.current_level = 1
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
		push_error("weapon_sprites_shot: local player not found")
		get_tree().quit(1)
		return
	player.global_position = Vector2(-520, -180)
	player.hp = 100000.0
	player.collect_item("combat_helmet")
	player.collect_item("steel_chestplate")
	player.collect_item("smg")
	player.collect_item("shotgun")
	player.collect_item("rifle")
	if inst.has_method("spawn_pickup"):
		var ids := ["pistol", "smg", "shotgun", "rifle"]
		for index in ids.size():
			inst.spawn_pickup(ids[index], 1, player.global_position
					+ Vector2(-270 + index * 180, 150))
	_select(player, "pistol")
	get_viewport().warp_mouse(Vector2(1900, 540))
	await get_tree().create_timer(0.5).timeout
	await _shot("weapons-pistol-held.png")
	_select(player, "smg")
	await get_tree().create_timer(0.5).timeout
	await _shot("weapons-smg-held.png")
	print("weapon_sprites_shot done")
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
	print("weapon_sprites_shot saved ", path, " size=", img.get_size())
