extends Node
## Play-test harness: the two dash-demanding threats -- runner lunge
## lane telegraph, spitter acid aim line, glob in flight, puddle.
## Usage: godot --resolution 2400x1080 res://tools/dash_threats_shot.tscn -- out=/abs/dash

func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String,
		runner: bool, spitter: bool) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.is_runner = runner
	zombie.is_spitter = spitter
	zombie.hunts_always = true
	entities.add_child(zombie)
	zombie.global_position = at
	zombie.set("_lunge_cooldown", 0.0)
	zombie.set("_spit_cooldown", 0.0)
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/dash-threats"))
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

	# Runner lunge telegraph: orange lane locked onto the hero.
	var runner: GameZombie = _zombie(entities, centre + Vector2(-175, 0),
			"DashShotRunner", true, false)
	var guard: int = 0
	while runner.special_action_code != GameZombie.SPECIAL_LUNGE_WINDUP \
			and guard < 240:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.28).timeout
	await _save(prefix + "-lunge-telegraph.png")
	print("SHOT runner code=", runner.special_action_code)
	await get_tree().create_timer(1.4).timeout
	runner.queue_free()
	await get_tree().create_timer(0.3).timeout

	# Spitter telegraph, glob flight and acid puddle.
	player.global_position = centre
	player.velocity = Vector2.ZERO
	var spitter: GameZombie = _zombie(entities, centre + Vector2(390, -30),
			"DashShotSpitter", false, true)
	guard = 0
	while spitter.special_action_code != GameZombie.SPECIAL_SPIT_WINDUP \
			and guard < 240:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.35).timeout
	await _save(prefix + "-spit-telegraph.png")
	print("SHOT spitter code=", spitter.special_action_code)
	await get_tree().create_timer(0.62).timeout
	await _save(prefix + "-acid-glob.png")
	await get_tree().create_timer(0.55).timeout
	await _save(prefix + "-acid-puddle.png")
	print("SHOT puddles=", get_tree().get_nodes_in_group("acid_puddle").size())
	get_tree().quit()
