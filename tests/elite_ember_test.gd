extends SceneTree
# Regression: elite ember (roadmap layer 2). Channels a fire
# ring around itself, then ignites its own pack inside -- the
# pack burns over time and the fire spreads zombie to zombie,
# the hero inside burns too, and five pack kills from one
# fire earn Wildfire. Echo interrupts the channel; leaving
# the ring dodges it.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, ember: bool = false) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, false,
			false, false, false, false, false, ember) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_ember(20, 43, 0, false),
			"ember must not appear before wave 21")
	_check(game_script.wave_zombie_is_ember(21, 43, 0, false),
			"wave 21 slot 43 should be an ember")
	_check(not game_script.wave_zombie_is_ember(21, 44, 0, false),
			"non-slot spawn became an ember")
	_check(not game_script.wave_zombie_is_ember(21, 102, 1, false),
			"wave 21 must cap embers at one")
	_check(game_script.wave_zombie_is_ember(40, 43, 1, false),
			"wave 40 should allow a second ember")
	_check(game_script.wave_zombie_is_ember(2, 43, 0, true),
			"BR wave 2 should field one ember")
	_check(not game_script.wave_zombie_is_ember(3, 43, 0, true),
			"BR ember only in wave 2")
	_check(is_equal_approx(game_script.ember_hp(100.0), 115.0),
			"ember hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-поджигатель"),
			"Russian ember text missing")
	_check(ResourceLoader.exists("res://sounds/ember_channel.wav"),
			"ember channel sound missing")
	_check(ResourceLoader.exists("res://sounds/ember_ignite.wav"),
			"ember ignite sound missing")
	_check("wildfire" in GameState.SECRET_IDS,
			"wildfire missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 21)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the ember scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_ember_test failures: ", failures)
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

	# Ignite: channel telegraphs, the five pack zombies in the
	# ring burn to death, a sixth just outside the ring catches
	# fire by spread, the hero inside burns, pack far away is
	# untouched, five kills earn Wildfire.
	var ember: GameZombie = _stage(game, entities,
			"ember_test_one", base + Vector2(-90.0, 0.0), 600.0, true)
	var pack: Array[GameZombie] = []
	for i: int in 5:
		pack.append(_stage(game, entities, "ember_pack_%d" % i,
				base + Vector2(-90.0 + 200.0 * cos(TAU * float(i) / 5.0),
						200.0 * sin(TAU * float(i) / 5.0)), 60.0))
	var spread: GameZombie = _stage(game, entities, "ember_spread",
			base + Vector2(-90.0 + 290.0, 0.0), 900.0)
	var far: GameZombie = _stage(game, entities, "ember_far",
			base + Vector2(700.0, 0.0), 400.0)
	var hero_hp_before: float = player.hp
	ember.set("_ember_cooldown", 0.0)
	ember.call("_ember_ignite_attack", player)
	await create_timer(0.4).timeout
	_check(ember.special_action_code
			== GameZombie.SPECIAL_EMBER_CHANNEL,
			"ember not channeling the ring")
	await create_timer(4.4).timeout
	_check(ember.special_action_code == GameZombie.SPECIAL_NONE,
			"ember still burning after the fire")
	_check(player.hp < hero_hp_before,
			"hero in the ring must take burn damage")
	var pack_dead: int = 0
	for zombie: GameZombie in pack:
		if not is_instance_valid(zombie) or zombie.dead:
			pack_dead += 1
	_check(pack_dead == 5,
			"ember fire must burn the five pack zombies, got %d"
			% pack_dead)
	_check(spread.hp < 900.0,
			"fire must spread to the zombie just outside the ring")
	_check(is_equal_approx(far.hp, 400.0),
			"pack far from the fire must not burn")
	_check(GameState.secret_found("wildfire"),
			"five ember kills must earn Wildfire")

	# Interrupt: echo during the channel ignites nothing.
	player.global_position = base + Vector2(1600.0, 0.0)
	player.set("_invuln_timer", 0.0)
	var ember2: GameZombie = _stage(game, entities,
			"ember_test_two", base + Vector2(1510.0, 0.0), 600.0, true)
	var hp_interrupt_before: float = player.hp
	ember2.set("_ember_cooldown", 0.0)
	ember2.call("_ember_ignite_attack", player)
	await create_timer(0.2).timeout
	_check(ember2.apply_echo_stun(1.5),
			"echo refused on channeling ember")
	await create_timer(1.4).timeout
	_check(is_equal_approx(player.hp, hp_interrupt_before),
			"interrupted channel must not burn the hero")
	_check(ember2.special_action_code == GameZombie.SPECIAL_NONE,
			"interrupted ember stuck channeling")

	# Dodged: hero leaves the ring before the ignite.
	player.global_position = base + Vector2(1600.0, 700.0)
	player.set("_invuln_timer", 0.0)
	var ember3: GameZombie = _stage(game, entities,
			"ember_test_three", base + Vector2(1510.0, 700.0),
			600.0, true)
	ember3.set("_ember_cooldown", 0.0)
	ember3.call("_ember_ignite_attack", player)
	await create_timer(0.3).timeout
	player.global_position = base + Vector2(2500.0, 700.0)
	var hp_dodge_before: float = player.hp
	await create_timer(2.2).timeout
	_check(is_equal_approx(player.hp, hp_dodge_before),
			"hero outside the ring must not take burn damage")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_ember_test failures: ", failures)
	quit(1 if failures > 0 else 0)
