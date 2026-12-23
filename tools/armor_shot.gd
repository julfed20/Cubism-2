extends Node
## Armor play-test harness: loads the real Game scene (classic, mobile
## controls), loots armor pieces, and captures the hero wearing
## miner+vest idle and combat+steel while walking, with the HUD armor
## plate, star badges and a ground armor pickup in frame.
## Usage: godot --resolution 2400x1080 res://tools/armor_shot.tscn -- \
##   out_dir=/abs/dir

var _out_dir: String = "/tmp/armor_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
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
		push_error("armor_shot: local player not found")
		get_tree().quit(1)
		return
	get_viewport().warp_mouse(Vector2(1900, 540))
	# First set: miner helmet + bulletproof vest (auto-equipped).
	player.collect_item("miner_helmet")
	player.collect_item("bulletproof_vest")
	# A spare piece on the ground, like chest loot.
	if inst.has_method("spawn_pickup"):
		inst.spawn_pickup("steel_chestplate", 1,
				player.global_position + Vector2(150, 70))
		inst.spawn_pickup("combat_helmet", 1,
				player.global_position + Vector2(-150, 80))
	await get_tree().create_timer(0.4).timeout
	await _shot("armor-miner-vest-2400x1080.png")
	# Second set: combat helmet + steel chestplate, walking so the
	# overlay tracking the walk cycle is visible.
	player.collect_item("combat_helmet")
	player.collect_item("steel_chestplate")
	for index in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) \
				== "steel_chestplate":
			player.select_inventory_slot(index)
	Input.action_press("ui_right")
	await get_tree().create_timer(0.55).timeout
	await _shot("armor-combat-steel-walk-2400x1080.png")
	Input.action_release("ui_right")
	print("armor_shot reduction=", player.get_armor_reduction(),
			" equipped=", player.equipped_armor)
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("armor_shot saved ", path, " size=", img.get_size())
