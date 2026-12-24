extends Node
## Play-test harness: elite shieldbearer -- shield cone facing the
## hero with the pack sheltered behind it, cracked shield after
## frontal fire, and the break.
## Usage: godot --resolution 2400x1080 res://tools/elite_shieldbearer_shot.tscn -- out=/abs/shield


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String,
		shieldbearer: bool) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.is_shieldbearer = shieldbearer
	zombie.hunts_always = true
	zombie.attack_damage = 10.0
	zombie.speed = 0.0
	zombie.get_node("Health").set("max_health", 500.0)
	zombie.get_node("Health").set("current_health", 500.0)
	entities.add_child(zombie)
	zombie.global_position = at
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/elite-shieldbearer"))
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

	# Shieldbearer facing the hero, pack sheltered behind the shield.
	var bearer: GameZombie = _zombie(entities, centre + Vector2(-260, 60),
			"ShieldShot", true)
	_zombie(entities, centre + Vector2(-380, 130), "ShieldPackA", false)
	_zombie(entities, centre + Vector2(-370, -10), "ShieldPackB", false)
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-cone.png")
	print("SHOT facing=", bearer.shield_facing, " ratio=", bearer.shield_ratio)

	# Frontal fire cracks the shield, zombie unhurt.
	for i: int in 3:
		bearer.set("_invuln_timer", 0.0)
		bearer.take_damage(20.0, centre, 100.0)
		await get_tree().create_timer(0.12).timeout
	await _save(prefix + "-cracked.png")
	print("SHOT cracked ratio=", bearer.shield_ratio, " hp=", bearer.hp)

	# More frontal fire shatters it.
	for i: int in 3:
		bearer.set("_invuln_timer", 0.0)
		bearer.take_damage(20.0, centre, 100.0)
		await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(0.25).timeout
	await _save(prefix + "-broken.png")
	print("SHOT broken ratio=", bearer.shield_ratio, " hp=", bearer.hp)
	get_tree().quit()
