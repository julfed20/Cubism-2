extends SceneTree
# Regression: elite planter (roadmap layer 2). Channels a blast
# ring on the predicted hero spot and plants a ticking bomb;
# the blast hurts the hero and its own pack, and five pack
# kills from one bomb earn Friendly Fire. Echo interrupts the
# channel; leaving the ring dodges the blast.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, planter: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			planter) as GameZombie
	entities.add_child(zombie)
	return zombie


func _bomb_count(entities: Node) -> int:
	var count: int = 0
	for node: Node in entities.get_children():
		if node.name.begins_with("PlanterBomb"):
			count += 1
	return count


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_planter(15, 19, 0, false),
			"planter must not appear before wave 16")
	_check(game_script.wave_zombie_is_planter(16, 19, 0, false),
			"wave 16 slot 19 should be a planter")
	_check(not game_script.wave_zombie_is_planter(16, 20, 0, false),
			"non-slot spawn became a planter")
	_check(not game_script.wave_zombie_is_planter(16, 56, 1, false),
			"wave 16 must cap planters at one")
	_check(game_script.wave_zombie_is_planter(30, 19, 1, false),
			"wave 30 should allow a second planter")
	_check(game_script.wave_zombie_is_planter(2, 19, 0, true),
			"BR wave 2 should field one planter")
	_check(not game_script.wave_zombie_is_planter(3, 19, 0, true),
			"BR planter only in wave 2")
	_check(is_equal_approx(game_script.planter_hp(100.0), 120.0),
			"planter hp must be x1.20")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-минёр"),
			"Russian planter text missing")
	_check(ResourceLoader.exists("res://sounds/planter_plant.wav"),
			"planter plant sound missing")
	_check(ResourceLoader.exists("res://sounds/planter_fuse.wav"),
			"planter fuse sound missing")
	_check(ResourceLoader.exists("res://sounds/planter_boom.wav"),
			"planter boom sound missing")
	_check("friendly_fire" in GameState.SECRET_IDS,
			"friendly_fire missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 16)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the planter scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_planter_test failures: ", failures)
		quit(1)
		return
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
		elif node is GamePlayer and node != player:
			node.queue_free()
	for node: Node in get_nodes_in_group("player"):
		if node != player and is_instance_valid(node):
			node.queue_free()
	await process_frame
	await process_frame
	player.replace_shield(0.0)
	player.set("_invuln_timer", 0.0)
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var base: Vector2 = Vector2(28000.0, 28000.0)
	player.global_position = base
	var hp_before: float = player.hp

	# Plant + blast: hero standing in the ring takes the hit.
	var planter: GameZombie = _stage(game, entities,
			"planter_test_one", base + Vector2(-420.0, 0.0), 600.0, true)
	planter.set("_plant_cooldown", 0.0)
	planter.call("_planter_plant_attack", player)
	await create_timer(0.45).timeout
	_check(planter.special_action_code
			== GameZombie.SPECIAL_PLANT_CHANNEL,
			"planter not channeling the ring")
	await create_timer(0.55).timeout
	_check(_bomb_count(entities) == 1,
			"channel must plant exactly one bomb")
	_check(planter.special_action_code == GameZombie.SPECIAL_NONE,
			"planter still channeling after the plant")
	await create_timer(1.7).timeout
	_check(player.hp < hp_before,
			"hero in the ring must take blast damage")
	_check(_bomb_count(entities) == 0,
			"bomb must be gone after the blast")

	# Friendly fire: five pack zombies in the ring, hero steps
	# out after the plant -- one bomb, five kills, secret.
	player.global_position = base + Vector2(2000.0, 0.0)
	player.set("_invuln_timer", 0.0)
	var planter2: GameZombie = _stage(game, entities,
			"planter_test_two", base + Vector2(1580.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 5:
		pack.append(_stage(game, entities, "planter_pack_%d" % i,
				base + Vector2(2000.0 + 60.0 * cos(TAU * float(i) / 5.0),
						60.0 * sin(TAU * float(i) / 5.0)), 50.0))
	planter2.set("_plant_cooldown", 0.0)
	planter2.call("_planter_plant_attack", player)
	await create_timer(1.0).timeout
	_check(_bomb_count(entities) == 1, "second bomb not planted")
	player.global_position = base + Vector2(2900.0, 0.0)
	await create_timer(1.7).timeout
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if zombie.dead:
			pack_dead += 1
	_check(pack_dead == 5,
			"one bomb must kill the five pack zombies, got %d"
			% pack_dead)
	_check(GameState.secret_found("friendly_fire"),
			"five pack kills must earn Friendly Fire")

	# Interrupt: echo during the channel plants nothing.
	var planter3: GameZombie = _stage(game, entities,
			"planter_test_three", base + Vector2(2480.0, 400.0),
			600.0, true)
	player.global_position = base + Vector2(2900.0, 400.0)
	planter3.set("_plant_cooldown", 0.0)
	planter3.call("_planter_plant_attack", player)
	await create_timer(0.2).timeout
	_check(planter3.apply_echo_stun(1.5),
			"echo refused on channeling planter")
	await create_timer(1.0).timeout
	_check(_bomb_count(entities) == 0,
			"interrupted channel must not plant a bomb")
	_check(planter3.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted planter stuck channeling")

	# Dodged: hero leaves the ring before the fuse ends.
	player.global_position = base + Vector2(2900.0, 900.0)
	player.set("_invuln_timer", 0.0)
	var hp_dodge: float = player.hp
	var planter4: GameZombie = _stage(game, entities,
			"planter_test_four", base + Vector2(2480.0, 900.0),
			600.0, true)
	planter4.set("_plant_cooldown", 0.0)
	planter4.call("_planter_plant_attack", player)
	await create_timer(1.0).timeout
	_check(_bomb_count(entities) == 1, "dodge bomb not planted")
	player.global_position = base + Vector2(3600.0, 900.0)
	await create_timer(1.7).timeout
	_check(is_equal_approx(player.hp, hp_dodge),
			"hero outside the ring must not take blast damage")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_planter_test failures: ", failures)
	quit(1 if failures > 0 else 0)
