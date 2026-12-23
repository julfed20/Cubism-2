extends Node
## Play-test harness: elite exploder -- ember mark at rest, fuse ring
## lit with the hero inside it, and the detonation.
## Usage: godot --resolution 2400x1080 res://tools/elite_exploder_shot.tscn -- out=/abs/elite


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _exploder(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.is_exploder = true
	zombie.hunts_always = true
	zombie.attack_damage = 15.0
	zombie.speed = 90.0
	entities.add_child(zombie)
	zombie.global_position = at
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/elite-exploder"))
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

	# Idle exploder approaching: red tint, ember ring, bigger body.
	var idle: GameZombie = _exploder(entities, centre + Vector2(-330, -40),
			"EliteShotIdle")
	idle.speed = 0.0
	var pack: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	pack.name = "EliteShotPack"
	pack.hunts_always = true
	entities.add_child(pack)
	pack.global_position = centre + Vector2(-430, 60)
	pack.speed = 0.0
	await get_tree().create_timer(0.5).timeout
	await _save(prefix + "-idle.png")

	# Fuse lit, hero inside the exact blast ring.
	var lit: GameZombie = _exploder(entities, centre + Vector2(120, 30),
			"EliteShotLit")
	var guard: int = 0
	while lit.special_action_code != GameZombie.SPECIAL_FUSE and guard < 240:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.45).timeout
	await _save(prefix + "-fuse-ring.png")
	print("SHOT lit code=", lit.special_action_code)

	# Detonation frame.
	await get_tree().create_timer(GameZombie.FUSE_SECONDS - 0.30).timeout
	await _save(prefix + "-detonation.png")
	print("SHOT lit dead=", lit.dead, " explosions=", get_tree().get_nodes_in_group("bomb_explosion").size(), " mode=", NetworkManager.mode)
	get_tree().quit()
