extends Node
## Play-test harness: earthquake event -- telegraph band across a
## zombie stream, then the rupture with lava fissure and rocks.
## Usage: godot --resolution 2400x1080 res://tools/quake_shot.tscn -- out=/abs/quake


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
	var prefix := str(args.get("out", "/tmp/quake"))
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
	game.set("wave_number", 21)
	game.call("_start_quake")
	# Band diagonally through the stream, hero beside it.
	var crack_at: Vector2 = centre + Vector2(120, -60)
	game.call("_spawn_quake_crack", crack_at, -0.42)
	_zombie(entities, crack_at + Vector2(-260, 118), "QuakeShotA")
	_zombie(entities, crack_at + Vector2(-60, 28), "QuakeShotB")
	_zombie(entities, crack_at + Vector2(180, -80), "QuakeShotC")
	_zombie(entities, centre + Vector2(-380, 160), "QuakeShotD")
	await get_tree().create_timer(0.55).timeout
	await _save(prefix + "-telegraph.png")
	# Rupture: wait past the telegraph, catch the fissure mid-fade.
	await get_tree().create_timer(0.75).timeout
	await _save(prefix + "-rupture.png")
	print("SHOT quake=", float(game.get("quake_time_left")) > 0.0)
	get_tree().quit()
