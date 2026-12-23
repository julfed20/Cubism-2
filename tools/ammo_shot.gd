extends Node
## Play-test harness: classic match, chest loot on the ground (loaded
## shotgun + ammo bundle) and the "+30" pickup label mid-float.
## Usage: godot --resolution 2400x1080 res://tools/ammo_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	# Loot ring like a chest burst: weapon + bundles around the hero.
	game.call("spawn_pickup", "shotgun", 1, player.global_position + Vector2(-150, -70))
	game.call("spawn_pickup", "ammo_smg", GameChest.loot_amount("ammo_smg", 1),
			player.global_position + Vector2(150, -80))
	game.call("spawn_pickup", "ammo_shotgun", GameChest.loot_amount("ammo_shotgun", 1),
			player.global_position + Vector2(170, 60))
	await get_tree().create_timer(0.4).timeout
	# Collect one bundle at the hero's feet so the label is mid-float.
	var bundle: GamePickup = game.call("spawn_pickup", "ammo_pistol",
			GameChest.loot_amount("ammo_pistol", 1), player.global_position + Vector2(0, 30))
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	print("SHOT bundle_collected=", bundle == null or not is_instance_valid(bundle),
			" pistol_reserve=", player.ammo_reserve.get("pistol", 0))
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/ammo.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
