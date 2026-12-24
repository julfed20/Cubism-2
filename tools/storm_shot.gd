extends Node
## Play-test harness: storm event -- rain + telegraph ring over a
## zombie pack, then the bolt landing in it.
## Usage: godot --resolution 2400x1080 res://tools/storm_shot.tscn -- out=/abs/storm


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.hunts_always = true
	zombie.speed = 0.0
	entities.add_child(zombie)
	zombie.global_position = at
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/storm"))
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
	var entities: Node = game.get_node("MapContainer/Entities")
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	var centre: Vector2 = player.global_position
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 14)
	game.call("_start_storm")
	# Keep the auto-strikes out of the frame; we stage our own.
	game.set("_storm_strike_timer", 60.0)

	# Pack baited into where the ring will land, hero watching.
	var ring_at: Vector2 = centre + Vector2(330, -30)
	_zombie(entities, ring_at + Vector2(-60, 20), "StormShotA")
	_zombie(entities, ring_at + Vector2(45, -35), "StormShotB")
	_zombie(entities, ring_at + Vector2(10, 70), "StormShotC")
	_zombie(entities, centre + Vector2(-360, 60), "StormShotD")
	await get_tree().create_timer(0.4).timeout
	game.call("_spawn_storm_telegraph", ring_at)
	await get_tree().create_timer(0.55).timeout
	await _save(prefix + "-telegraph.png")

	# Bolt lands: a second strike with a blink telegraph so the
	# flash frame is caught at full brightness.
	await get_tree().create_timer(0.5).timeout
	_zombie(entities, ring_at + Vector2(-30, 40), "StormShotE")
	var strike: Node = game.call("_spawn_storm_telegraph", ring_at)
	strike.set("telegraph_seconds", 0.12)
	await get_tree().create_timer(0.2).timeout
	await _save(prefix + "-bolt.png")
	print("SHOT storm_left=", game.get("storm_time_left"),
			" kills=", game.get("_storm_kills"))
	get_tree().quit()
