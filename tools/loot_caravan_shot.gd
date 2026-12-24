extends Node
## Play-test harness: loot caravan fleeing the hero with its coin
## trail, then the catch burst.
## Usage: godot --resolution 2400x1080 res://tools/loot_caravan_shot.tscn -- out=/abs/caravan


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/loot-caravan"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	for tip_id: String in ["chest_move", "zone_move", "low_hp",
			"reload_empty", "dash_runner", "dash_spitter"]:
		GameState.mark_context_tip_done(tip_id)
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	var entities: Node = game.get_node("MapContainer/Entities")
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	var centre: Vector2 = player.global_position
	player.set("_invuln_timer", 60.0)

	# Caravan spawns beside the hero and flees, dropping trail coins.
	game.set("wave_number", 4)
	var caravan: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	caravan.name = "CaravanShot"
	caravan.zombie_id = "caravan_wave4"
	caravan.is_caravan = true
	caravan.hunts_always = true
	caravan.attack_damage = 0.0
	caravan.speed = 70.0
	caravan.get_node("Health").set("max_health", 400.0)
	caravan.get_node("Health").set("current_health", 400.0)
	entities.add_child(caravan)
	caravan.global_position = centre + Vector2(240, 40)
	game.set("match_status", "Loot caravan — catch it!")
	await get_tree().create_timer(2.6).timeout
	await _save(prefix + "-chase.png")
	print("SHOT caravan at ", caravan.global_position,
			" hero at ", centre)

	# Catch it: coin burst + medkit + status.
	caravan.set("_invuln_timer", 0.0)
	caravan.take_damage(999.0, centre, 100.0)
	await get_tree().create_timer(0.7).timeout
	await _save(prefix + "-caught.png")
	print("SHOT status=", game.get("match_status"))
	get_tree().quit()
