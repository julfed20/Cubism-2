extends SceneTree
# Regression: elite blinker (roadmap layer 2). Channels a portal
# ring behind the hero, vanishes, appears inside it with a slam;
# killing it right after it appears earns Doorstep; leaving the
# ring dodges; echo interrupts the channel.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, blinker: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, blinker) as GameZombie
	entities.add_child(zombie)
	return zombie


func _wait_code(zombie: GameZombie, code: int,
		timeout: float) -> bool:
	var waited: float = 0.0
	while zombie.special_action_code != code and waited < timeout:
		await create_timer(0.05).timeout
		waited += 0.05
	return zombie.special_action_code == code


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_blinker(13, 13, 0, false),
			"blinker must not appear before wave 14")
	_check(game_script.wave_zombie_is_blinker(14, 13, 0, false),
			"wave 14 slot 13 should be a blinker")
	_check(not game_script.wave_zombie_is_blinker(14, 14, 0, false),
			"non-slot spawn became a blinker")
	_check(not game_script.wave_zombie_is_blinker(14, 42, 1, false),
			"wave 14 must cap blinkers at one")
	_check(game_script.wave_zombie_is_blinker(26, 13, 1, false),
			"wave 26 should allow a second blinker")
	_check(game_script.wave_zombie_is_blinker(2, 13, 0, true),
			"BR wave 2 should field one blinker")
	_check(not game_script.wave_zombie_is_blinker(3, 13, 0, true),
			"BR blinker only in wave 2")
	_check(is_equal_approx(game_script.blinker_hp(100.0), 115.0),
			"blinker hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-мерцатель"),
			"Russian blinker text missing")
	_check(ResourceLoader.exists("res://sounds/blink_channel.wav"),
			"blink channel sound missing")
	_check(ResourceLoader.exists("res://sounds/blink_vanish.wav"),
			"blink vanish sound missing")
	_check(ResourceLoader.exists("res://sounds/blink_pop.wav"),
			"blink pop sound missing")
	_check("doorstep" in GameState.SECRET_IDS,
			"doorstep missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 14)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the blinker scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_blinker_test failures: ", failures)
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
	var base: Vector2 = Vector2(26000.0, 26000.0)
	player.global_position = base + Vector2(450.0, 0.0)
	var hp_before: float = player.hp

	# Appear: stationary hero eats the slam behind his back, and
	# the gone beat cannot be shot.
	var blinker: GameZombie = _stage(game, entities,
			"blinker_test_one", base, 400.0, true)
	blinker.set("_blink_cooldown", 0.0)
	blinker.call("_blinker_blink_attack", player)
	await create_timer(0.3).timeout
	_check(blinker.special_action_code \
			== GameZombie.SPECIAL_BLINK_CHANNEL
			and blinker.telegraph_length > 400.0,
			"blinker not channeling with appear ring")
	_check(await _wait_code(blinker,
			GameZombie.SPECIAL_BLINK_GONE, 2.0),
			"blinker never vanished")
	var gone_hp: float = blinker.hp
	blinker.take_damage(50.0, player.global_position, 0.0)
	_check(is_equal_approx(blinker.hp, gone_hp),
			"gone blinker must not take damage")
	_check(await _wait_code(blinker, GameZombie.SPECIAL_NONE, 2.0),
			"blinker never appeared")
	await create_timer(0.2).timeout
	_check(blinker.global_position.distance_to(
			player.global_position) < 160.0,
			"blinker did not appear behind the hero: %f" % blinker
			.global_position.distance_to(player.global_position))
	_check(player.hp < hp_before,
			"appear slam did not hurt the stationary hero")

	# Secret: kill the next blinker right as it appears.
	player.global_position = base + Vector2(1450.0, 0.0)
	player.set("_invuln_timer", 0.0)
	var second: GameZombie = _stage(game, entities,
			"blinker_test_two", base + Vector2(1000.0, 0.0),
			400.0, true)
	second.set("_blink_cooldown", 0.0)
	second.call("_blinker_blink_attack", player)
	_check(await _wait_code(second,
			GameZombie.SPECIAL_BLINK_GONE, 2.0),
			"second blinker never vanished")
	_check(await _wait_code(second, GameZombie.SPECIAL_NONE, 2.0),
			"second blinker never appeared")
	second.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	_check(GameState.secret_found("doorstep"),
			"killing blinker right after appear must earn Doorstep")

	# Dodge: hero leaves the ring during the channel.
	player.global_position = base + Vector2(2900.0, 0.0)
	player.set("_invuln_timer", 0.0)
	hp_before = player.hp
	var third: GameZombie = _stage(game, entities,
			"blinker_test_three", base + Vector2(2450.0, 0.0),
			400.0, true)
	third.set("_blink_cooldown", 0.0)
	third.call("_blinker_blink_attack", player)
	await create_timer(0.2).timeout
	player.global_position = base + Vector2(2450.0, 900.0)
	_check(await _wait_code(third, GameZombie.SPECIAL_NONE, 3.0),
			"third blinker never finished the blink")
	await create_timer(0.2).timeout
	_check(is_equal_approx(player.hp, hp_before),
			"dodged blink still hurt the hero")
	_check(third.global_position.distance_to(
			base + Vector2(2984.0, 0.0)) < 60.0,
			"blinker did not appear in its ring: %s" % str(
			third.global_position))

	# Interrupt: echo during the channel keeps it in place.
	player.global_position = base + Vector2(4450.0, 0.0)
	var fourth: GameZombie = _stage(game, entities,
			"blinker_test_four", base + Vector2(4000.0, 0.0),
			400.0, true)
	fourth.set("_blink_cooldown", 0.0)
	fourth.call("_blinker_blink_attack", player)
	await create_timer(0.3).timeout
	_check(fourth.apply_echo_stun(1.5),
			"echo stun refused on channeling blinker")
	await create_timer(1.2).timeout
	_check(fourth.special_action_code == GameZombie.SPECIAL_NONE
			and fourth.global_position.distance_to(
			base + Vector2(4000.0, 0.0)) < 5.0,
			"interrupted blinker still blinked")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_blinker_test failures: ", failures)
	quit(1 if failures > 0 else 0)
