extends Node
## Play-test harness: elite screamer -- violet mark at rest with its
## pack, the inhale ring, and the scream wave waking the pack.
## Usage: godot --resolution 2400x1080 res://tools/elite_screamer_shot.tscn -- out=/abs/screamer


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String,
		screamer: bool) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.is_screamer = screamer
	zombie.hunts_always = true
	zombie.attack_damage = 10.0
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
	var prefix := str(args.get("out", "/tmp/elite-screamer"))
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

	# Screamer with its pack, hero in trigger range: inhale ring up.
	var screamer: GameZombie = _zombie(entities, centre + Vector2(-230, 95),
			"ScreamerShot", true)
	_zombie(entities, centre + Vector2(-350, 165), "ScreamerPackA", false)
	_zombie(entities, centre + Vector2(-330, 15), "ScreamerPackB", false)
	_zombie(entities, centre + Vector2(-430, 85), "ScreamerPackC", false)
	var guard: int = 0
	while screamer.special_action_code != GameZombie.SPECIAL_SCREAM \
			and guard < 360:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.45).timeout
	await _save(prefix + "-inhale-ring.png")
	print("SHOT inhale code=", screamer.special_action_code)

	# Scream lands: wave out, pack frenzied violet.
	await get_tree().create_timer(GameZombie.SCREAM_WINDUP - 0.35).timeout
	await _save(prefix + "-scream.png")
	var frenzied: int = 0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and (node as GameZombie).is_frenzied:
			frenzied += 1
	print("SHOT frenzied=", frenzied, " mode=", NetworkManager.mode)
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-frenzied-pack.png")
	get_tree().quit()
