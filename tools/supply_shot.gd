extends Node
## Play-test harness: wave 9 with a nearly dry pistol, supply drops on
## the ground and the urgent SHOP button, then the field-shop overlay.
## Usage: godot --resolution 2400x1080 res://tools/supply_shot.tscn -- out=/abs/prefix

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", img.save_png(path),
			" size=", img.get_size())


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	GameState.current_level = 1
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
	# Wave 9, the owner's starvation point: 3 pistol rounds left,
	# 286 match coins earned, supply drops beside the hero.
	game.set("wave_number", 9)
	game.set("zombies_defeated", 104)
	game.set("match_elapsed", 512.0)
	game.set("match_status", "Wave 9!")
	game.set("_wave_kills_baseline", 104)
	game.set("_wave_kill_quota", 22)
	game.set("_progress_saved", true)
	player.collect_item("shotgun", 1)
	player.collect_item("medkit", 1)
	player.select_inventory_slot(0)
	player.magazine["pistol"] = 3
	player.inventory.remove_item("ammo_pistol", 12)
	player.coins = 286
	game.call("spawn_pickup", "ammo_pistol", 12,
			player.global_position + Vector2(150, 46),
			Vector2.ZERO, "", 45.0)
	game.call("spawn_pickup", "medkit", 1,
			player.global_position + Vector2(-160, 56),
			Vector2.ZERO, "", 45.0)
	game.call("spawn_pickup", "coin", 7,
			player.global_position + Vector2(90, -110),
			Vector2.ZERO, "", 45.0)
	for i in 5:
		game.call("_spawn_wave_zombie")
	await get_tree().create_timer(0.3).timeout
	var placed := 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and placed < 6:
			var angle: float = TAU * float(placed) / 6.0 + 0.35
			(node as GameZombie).global_position = player.global_position \
					+ Vector2.RIGHT.rotated(angle) * 420.0
			placed += 1
	await get_tree().create_timer(0.5).timeout
	var prefix := str(args.get("out", "/tmp/supply"))
	await _shot(prefix + "-hud-2400x1080.png")
	var hud: Node = game.get_node_or_null("HUD")
	if hud != null:
		hud.call("open_shop")
	await get_tree().create_timer(0.5).timeout
	await _shot(prefix + "-shop-2400x1080.png")
	if hud != null:
		hud.call("close_shop")
	get_tree().quit()
