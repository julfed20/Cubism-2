extends SceneTree
# Regression: elite lobber (roadmap layer 2). Channels a
# landing ring on the predicted hero spot and lobs an acid
# mortar glob: the splash hurts, the pool it leaves melts its
# own pack, and five pack kills from one pool earn Acid Bath.
# Echo interrupts the channel; leaving the ring dodges it.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, lobber: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			false, false, lobber) as GameZombie
	entities.add_child(zombie)
	return zombie


func _mortars(entities: Node) -> int:
	var count: int = 0
	for node: Node in entities.get_children():
		if node.name == "AcidMortar":
			count += 1
	return count


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_lobber(17, 25, 0, false),
			"lobber must not appear before wave 18")
	_check(game_script.wave_zombie_is_lobber(18, 25, 0, false),
			"wave 18 slot 25 should be a lobber")
	_check(not game_script.wave_zombie_is_lobber(18, 26, 0, false),
			"non-slot spawn became a lobber")
	_check(not game_script.wave_zombie_is_lobber(18, 68, 1, false),
			"wave 18 must cap lobbers at one")
	_check(game_script.wave_zombie_is_lobber(34, 25, 1, false),
			"wave 34 should allow a second lobber")
	_check(game_script.wave_zombie_is_lobber(2, 25, 0, true),
			"BR wave 2 should field one lobber")
	_check(not game_script.wave_zombie_is_lobber(3, 25, 0, true),
			"BR lobber only in wave 2")
	_check(is_equal_approx(game_script.lobber_hp(100.0), 120.0),
			"lobber hp must be x1.20")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-плеватель"),
			"Russian lobber text missing")
	_check(ResourceLoader.exists("res://sounds/lobber_channel.wav"),
			"lobber channel sound missing")
	_check(ResourceLoader.exists("res://sounds/lobber_spit.wav"),
			"lobber spit sound missing")
	_check(ResourceLoader.exists("res://sounds/lobber_splash.wav"),
			"lobber splash sound missing")
	_check("acid_bath" in GameState.SECRET_IDS,
			"acid_bath missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 18)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the lobber scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_lobber_test failures: ", failures)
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

	# Mortar: channel telegraphs, glob lands on the ring, splash
	# hurts the hero, pool ticks melt the pack inside it, pack
	# outside is untouched, five melts earn Acid Bath.
	var lobber: GameZombie = _stage(game, entities,
			"lobber_test_one", base + Vector2(-420.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 5:
		pack.append(_stage(game, entities, "lobber_pack_%d" % i,
				base + Vector2(80.0 * cos(TAU * float(i) / 5.0),
						80.0 * sin(TAU * float(i) / 5.0)), 100.0))
	var far: GameZombie = _stage(game, entities, "lobber_far",
			base + Vector2(700.0, 0.0), 400.0)
	var hero_hp_before: float = player.hp
	lobber.set("_lob_cooldown", 0.0)
	lobber.call("_lobber_lob_attack", player)
	await create_timer(0.4).timeout
	_check(lobber.special_action_code
			== GameZombie.SPECIAL_LOB_CHANNEL,
			"lobber not channeling the ring")
	await create_timer(1.5).timeout
	_check(lobber.special_action_code == GameZombie.SPECIAL_NONE,
			"lobber still channeling after the lob")
	_check(_mortars(entities) >= 1,
			"acid mortar glob/pool must exist after the lob")
	_check(player.hp < hero_hp_before,
			"hero inside the ring must take the splash")
	await create_timer(0.8).timeout
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if zombie.dead:
			pack_dead += 1
	_check(pack_dead == 5,
			"pool must melt the five pack zombies, got %d"
			% pack_dead)
	_check(is_equal_approx(far.hp, 400.0),
			"pack outside the pool must not melt")
	_check(GameState.secret_found("acid_bath"),
			"five pool melts must earn Acid Bath")

	# Interrupt: echo during the channel lobs nothing.
	player.global_position = base + Vector2(1600.0, 0.0)
	var lobber2: GameZombie = _stage(game, entities,
			"lobber_test_two", base + Vector2(1180.0, 0.0), 600.0, true)
	var mortars_before: int = _mortars(entities)
	lobber2.set("_lob_cooldown", 0.0)
	lobber2.call("_lobber_lob_attack", player)
	await create_timer(0.2).timeout
	_check(lobber2.apply_echo_stun(1.5),
			"echo refused on channeling lobber")
	await create_timer(1.2).timeout
	_check(_mortars(entities) == mortars_before,
			"interrupted channel must not lob a glob")
	_check(lobber2.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted lobber stuck channeling")

	# Dodged: hero leaves the ring before the glob lands.
	player.global_position = base + Vector2(1600.0, 700.0)
	player.set("_invuln_timer", 0.0)
	var lobber3: GameZombie = _stage(game, entities,
			"lobber_test_three", base + Vector2(1180.0, 700.0),
			600.0, true)
	lobber3.set("_lob_cooldown", 0.0)
	lobber3.call("_lobber_lob_attack", player)
	await create_timer(0.3).timeout
	player.global_position = base + Vector2(2500.0, 700.0)
	var hp_dodge_before: float = player.hp
	await create_timer(2.2).timeout
	_check(is_equal_approx(player.hp, hp_dodge_before),
			"hero outside the ring must not take acid damage")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_lobber_test failures: ", failures)
	quit(1 if failures > 0 else 0)
