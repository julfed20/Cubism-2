extends SceneTree
# Regression: elite shocker (roadmap layer 2). Channels a storm
# ring around itself and novas: hero inside is zapped and slowed,
# its own pack inside takes chain damage and stands stunned, and
# five pack kills from one nova earn Chain Reaction. Echo
# interrupts the channel; leaving the ring dodges it.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, shocker: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			false, false, false, shocker) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_shocker(18, 31, 0, false),
			"shocker must not appear before wave 19")
	_check(game_script.wave_zombie_is_shocker(19, 31, 0, false),
			"wave 19 slot 31 should be a shocker")
	_check(not game_script.wave_zombie_is_shocker(19, 32, 0, false),
			"non-slot spawn became a shocker")
	_check(not game_script.wave_zombie_is_shocker(19, 78, 1, false),
			"wave 19 must cap shockers at one")
	_check(game_script.wave_zombie_is_shocker(38, 31, 1, false),
			"wave 38 should allow a second shocker")
	_check(game_script.wave_zombie_is_shocker(2, 31, 0, true),
			"BR wave 2 should field one shocker")
	_check(not game_script.wave_zombie_is_shocker(3, 31, 0, true),
			"BR shocker only in wave 2")
	_check(is_equal_approx(game_script.shocker_hp(100.0), 115.0),
			"shocker hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-электрик"),
			"Russian shocker text missing")
	_check(ResourceLoader.exists("res://sounds/shocker_channel.wav"),
			"shocker channel sound missing")
	_check(ResourceLoader.exists("res://sounds/shocker_nova.wav"),
			"shocker nova sound missing")
	_check("chain_reaction" in GameState.SECRET_IDS,
			"chain_reaction missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 19)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the shocker scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_shocker_test failures: ", failures)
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

	# Nova: channel telegraphs, zap hurts the hero inside, chain
	# kills the five pack zombies inside, stuns a survivor, pack
	# outside is untouched, five kills earn Chain Reaction.
	var shocker: GameZombie = _stage(game, entities,
			"shocker_test_one", base + Vector2(-200.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 5:
		pack.append(_stage(game, entities, "shocker_pack_%d" % i,
				base + Vector2(-200.0 + 110.0 * cos(TAU * float(i) / 5.0),
						110.0 * sin(TAU * float(i) / 5.0)), 60.0))
	var tough: GameZombie = _stage(game, entities, "shocker_tough",
			base + Vector2(-200.0, 170.0), 900.0)
	var far: GameZombie = _stage(game, entities, "shocker_far",
			base + Vector2(700.0, 0.0), 400.0)
	var hero_hp_before: float = player.hp
	shocker.set("_shock_cooldown", 0.0)
	shocker.call("_shocker_shock_attack", player)
	await create_timer(0.4).timeout
	_check(shocker.special_action_code
			== GameZombie.SPECIAL_SHOCK_CHANNEL,
			"shocker not channeling the ring")
	await create_timer(0.9).timeout
	_check(shocker.special_action_code == GameZombie.SPECIAL_NONE,
			"shocker still channeling after the nova")
	_check(player.hp < hero_hp_before,
			"hero inside the ring must take the zap")
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if zombie.dead:
			pack_dead += 1
	_check(pack_dead == 5,
			"nova must zap the five pack zombies, got %d"
			% pack_dead)
	_check(tough.is_echo_stunned(),
			"surviving pack inside the ring must stand stunned")
	_check(is_equal_approx(far.hp, 400.0),
			"pack outside the ring must not be zapped")
	_check(GameState.secret_found("chain_reaction"),
			"five nova kills must earn Chain Reaction")

	# Interrupt: echo during the channel novas nothing.
	player.global_position = base + Vector2(1600.0, 0.0)
	player.set("_invuln_timer", 0.0)
	var shocker2: GameZombie = _stage(game, entities,
			"shocker_test_two", base + Vector2(1400.0, 0.0), 600.0, true)
	var hp_interrupt_before: float = player.hp
	shocker2.set("_shock_cooldown", 0.0)
	shocker2.call("_shocker_shock_attack", player)
	await create_timer(0.2).timeout
	_check(shocker2.apply_echo_stun(1.5),
			"echo refused on channeling shocker")
	await create_timer(1.2).timeout
	_check(is_equal_approx(player.hp, hp_interrupt_before),
			"interrupted channel must not zap the hero")
	_check(shocker2.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted shocker stuck channeling")

	# Dodged: hero leaves the ring before the nova lands.
	player.global_position = base + Vector2(1600.0, 700.0)
	player.set("_invuln_timer", 0.0)
	var shocker3: GameZombie = _stage(game, entities,
			"shocker_test_three", base + Vector2(1400.0, 700.0),
			600.0, true)
	shocker3.set("_shock_cooldown", 0.0)
	shocker3.call("_shocker_shock_attack", player)
	await create_timer(0.3).timeout
	player.global_position = base + Vector2(2500.0, 700.0)
	var hp_dodge_before: float = player.hp
	await create_timer(1.2).timeout
	_check(is_equal_approx(player.hp, hp_dodge_before),
			"hero outside the ring must not take zap damage")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_shocker_test failures: ", failures)
	quit(1 if failures > 0 else 0)
