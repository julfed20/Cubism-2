extends SceneTree
# Regression: elite vortex (roadmap layer 2). Channels a
# whirlpool ring around itself, then spins: hero and its own
# pack inside are dragged to the centre, pack in the core is
# crushed, and five pack kills from one vortex earn Whirlpool.
# Echo interrupts the channel; leaving the ring dodges it.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, vortex: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			false, false, false, false, vortex) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_vortex(19, 37, 0, false),
			"vortex must not appear before wave 20")
	_check(game_script.wave_zombie_is_vortex(20, 37, 0, false),
			"wave 20 slot 37 should be a vortex")
	_check(not game_script.wave_zombie_is_vortex(20, 38, 0, false),
			"non-slot spawn became a vortex")
	_check(not game_script.wave_zombie_is_vortex(20, 90, 1, false),
			"wave 20 must cap vortexes at one")
	_check(game_script.wave_zombie_is_vortex(40, 37, 1, false),
			"wave 40 should allow a second vortex")
	_check(game_script.wave_zombie_is_vortex(2, 37, 0, true),
			"BR wave 2 should field one vortex")
	_check(not game_script.wave_zombie_is_vortex(3, 37, 0, true),
			"BR vortex only in wave 2")
	_check(is_equal_approx(game_script.vortex_hp(100.0), 115.0),
			"vortex hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-вихрь"),
			"Russian vortex text missing")
	_check(ResourceLoader.exists("res://sounds/vortex_channel.wav"),
			"vortex channel sound missing")
	_check(ResourceLoader.exists("res://sounds/vortex_spin.wav"),
			"vortex spin sound missing")
	_check("whirlpool" in GameState.SECRET_IDS,
			"whirlpool missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 20)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the vortex scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_vortex_test failures: ", failures)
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

	# Spin: channel telegraphs, core crushes the hero inside and
	# the five pack zombies in the core, a tough pack zombie at
	# the rim is dragged closer, pack outside is untouched, five
	# kills earn Whirlpool.
	var vortex: GameZombie = _stage(game, entities,
			"vortex_test_one", base + Vector2(-90.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 5:
		pack.append(_stage(game, entities, "vortex_pack_%d" % i,
				base + Vector2(-90.0 + 80.0 * cos(TAU * float(i) / 5.0),
						80.0 * sin(TAU * float(i) / 5.0)), 60.0))
	var tough: GameZombie = _stage(game, entities, "vortex_tough",
			base + Vector2(-90.0, 260.0), 900.0)
	var far: GameZombie = _stage(game, entities, "vortex_far",
			base + Vector2(700.0, 0.0), 400.0)
	var tough_dist_before: float = tough.global_position \
			.distance_to(vortex.global_position)
	var hero_hp_before: float = player.hp
	vortex.set("_vortex_cooldown", 0.0)
	vortex.call("_vortex_spin_attack", player)
	await create_timer(0.4).timeout
	_check(vortex.special_action_code
			== GameZombie.SPECIAL_VORTEX_CHANNEL,
			"vortex not channeling the ring")
	await create_timer(2.4).timeout
	_check(vortex.special_action_code == GameZombie.SPECIAL_NONE,
			"vortex still spinning after the whirlpool")
	_check(player.hp < hero_hp_before,
			"hero in the core must take crush damage")
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if not is_instance_valid(zombie) or zombie.dead:
			pack_dead += 1
	_check(pack_dead == 5,
			"vortex core must crush the five pack zombies, got %d"
			% pack_dead)
	_check(tough.global_position.distance_to(vortex.global_position)
			< tough_dist_before - 40.0,
			"pack at the rim must be dragged toward the centre")
	_check(is_equal_approx(far.hp, 400.0),
			"pack outside the ring must not be crushed")
	_check(GameState.secret_found("whirlpool"),
			"five vortex kills must earn Whirlpool")

	# Interrupt: echo during the channel spins nothing.
	player.global_position = base + Vector2(1600.0, 0.0)
	player.set("_invuln_timer", 0.0)
	var vortex2: GameZombie = _stage(game, entities,
			"vortex_test_two", base + Vector2(1510.0, 0.0), 600.0, true)
	var hp_interrupt_before: float = player.hp
	vortex2.set("_vortex_cooldown", 0.0)
	vortex2.call("_vortex_spin_attack", player)
	await create_timer(0.2).timeout
	_check(vortex2.apply_echo_stun(1.5),
			"echo refused on channeling vortex")
	await create_timer(1.4).timeout
	_check(is_equal_approx(player.hp, hp_interrupt_before),
			"interrupted channel must not crush the hero")
	_check(vortex2.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted vortex stuck channeling")

	# Dodged: hero leaves the ring before the spin starts.
	player.global_position = base + Vector2(1600.0, 700.0)
	player.set("_invuln_timer", 0.0)
	var vortex3: GameZombie = _stage(game, entities,
			"vortex_test_three", base + Vector2(1510.0, 700.0),
			600.0, true)
	vortex3.set("_vortex_cooldown", 0.0)
	vortex3.call("_vortex_spin_attack", player)
	await create_timer(0.3).timeout
	player.global_position = base + Vector2(2500.0, 700.0)
	var hp_dodge_before: float = player.hp
	await create_timer(2.2).timeout
	_check(is_equal_approx(player.hp, hp_dodge_before),
			"hero outside the ring must not take crush damage")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_vortex_test failures: ", failures)
	quit(1 if failures > 0 else 0)
