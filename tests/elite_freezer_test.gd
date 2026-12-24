extends SceneTree
# Regression: elite freezer (roadmap layer 2). Channels a frost
# ring around itself and novas: hero inside is slowed, its own
# pack inside freezes into brittle statues, and shattering four
# before they thaw earns Ice Statues. Echo interrupts the
# channel; stepping out of the ring dodges the nova.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, freezer: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			false, freezer) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_freezer(16, 23, 0, false),
			"freezer must not appear before wave 17")
	_check(game_script.wave_zombie_is_freezer(17, 23, 0, false),
			"wave 17 slot 23 should be a freezer")
	_check(not game_script.wave_zombie_is_freezer(17, 24, 0, false),
			"non-slot spawn became a freezer")
	_check(not game_script.wave_zombie_is_freezer(17, 64, 1, false),
			"wave 17 must cap freezers at one")
	_check(game_script.wave_zombie_is_freezer(32, 23, 1, false),
			"wave 32 should allow a second freezer")
	_check(game_script.wave_zombie_is_freezer(2, 23, 0, true),
			"BR wave 2 should field one freezer")
	_check(not game_script.wave_zombie_is_freezer(3, 23, 0, true),
			"BR freezer only in wave 2")
	_check(is_equal_approx(game_script.freezer_hp(100.0), 115.0),
			"freezer hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-морозник"),
			"Russian freezer text missing")
	_check(ResourceLoader.exists("res://sounds/freezer_channel.wav"),
			"freezer channel sound missing")
	_check(ResourceLoader.exists("res://sounds/freezer_nova.wav"),
			"freezer nova sound missing")
	_check(ResourceLoader.exists("res://sounds/freezer_shatter.wav"),
			"freezer shatter sound missing")
	_check("ice_statues" in GameState.SECRET_IDS,
			"ice_statues missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 17)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the freezer scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_freezer_test failures: ", failures)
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

	# Nova: hero inside the ring is slowed, pack inside freezes,
	# pack outside and the freezer itself stay unfrozen.
	var freezer: GameZombie = _stage(game, entities,
			"freezer_test_one", base + Vector2(-160.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 4:
		pack.append(_stage(game, entities, "freezer_pack_%d" % i,
				base + Vector2(-160.0 + 90.0 * cos(TAU * float(i) / 4.0),
						90.0 * sin(TAU * float(i) / 4.0)), 40.0))
	var far: GameZombie = _stage(game, entities, "freezer_far",
			base + Vector2(700.0, 0.0), 400.0)
	freezer.set("_frost_cooldown", 0.0)
	freezer.call("_freezer_frost_attack", player)
	await create_timer(0.45).timeout
	_check(freezer.special_action_code
			== GameZombie.SPECIAL_FROST_CHANNEL,
			"freezer not channeling the ring")
	await create_timer(0.65).timeout
	_check(freezer.special_action_code == GameZombie.SPECIAL_NONE,
			"freezer still channeling after the nova")
	_check(player.call("_resin_speed_multiplier") < 0.6,
			"hero inside the ring must be slowed by the nova")
	var frozen_count: int = 0
	for zombie: GameZombie in pack:
		if zombie.is_frozen():
			frozen_count += 1
	_check(frozen_count == 4,
			"nova must freeze the four pack zombies, got %d"
			% frozen_count)
	_check(not far.is_frozen(),
			"pack outside the ring must not freeze")
	_check(not freezer.is_frozen(),
			"freezer must not freeze itself")

	# Shatter: frozen statues take bonus damage and four frozen
	# deaths inside the nova window earn Ice Statues.
	var hp_before: float = pack[0].hp
	pack[0].take_damage(10.0, player.global_position, 0.0)
	_check(is_equal_approx(hp_before - pack[0].hp, 15.0),
			"frozen statue must take x1.5 shatter damage")
	for zombie: GameZombie in pack:
		zombie.take_damage(500.0, player.global_position, 0.0)
	await process_frame
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if zombie.dead:
			pack_dead += 1
	_check(pack_dead == 4, "statues must shatter, got %d" % pack_dead)
	_check(GameState.secret_found("ice_statues"),
			"four shattered statues must earn Ice Statues")

	# Interrupt: echo during the channel novas nothing.
	player.global_position = base + Vector2(1600.0, 0.0)
	var freezer2: GameZombie = _stage(game, entities,
			"freezer_test_two", base + Vector2(1440.0, 0.0), 600.0, true)
	var bystander: GameZombie = _stage(game, entities,
			"freezer_bystander", base + Vector2(1500.0, 80.0), 400.0)
	freezer2.set("_frost_cooldown", 0.0)
	freezer2.call("_freezer_frost_attack", player)
	await create_timer(0.2).timeout
	_check(freezer2.apply_echo_stun(1.5),
			"echo refused on channeling freezer")
	await create_timer(1.1).timeout
	_check(not bystander.is_frozen(),
			"interrupted channel must not freeze the pack")
	_check(freezer2.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted freezer stuck channeling")

	# Dodged: hero leaves the ring before the nova lands.
	player.global_position = base + Vector2(1600.0, 700.0)
	var freezer3: GameZombie = _stage(game, entities,
			"freezer_test_three", base + Vector2(1440.0, 700.0),
			600.0, true)
	freezer3.set("_frost_cooldown", 0.0)
	freezer3.call("_freezer_frost_attack", player)
	await create_timer(0.3).timeout
	player.global_position = base + Vector2(2400.0, 700.0)
	await create_timer(0.9).timeout
	_check(player.call("_resin_speed_multiplier") > 0.9,
			"hero outside the ring must not be slowed")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_freezer_test failures: ", failures)
	quit(1 if failures > 0 else 0)
