extends SceneTree
# Regression: elite leaper (roadmap layer 2). Crouches with the
# exact landing ring, arcs through the air and slams down --
# hero and pack inside the ring are hit; killing it mid-flight
# earns Anti-Air; echo-stun drops it out of the air harmless.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, leaper: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, leaper) as GameZombie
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
	_check(not game_script.wave_zombie_is_leaper(11, 9, 0, false),
			"leaper must not appear before wave 12")
	_check(game_script.wave_zombie_is_leaper(12, 9, 0, false),
			"wave 12 slot 9 should be a leaper")
	_check(not game_script.wave_zombie_is_leaper(12, 10, 0, false),
			"non-slot spawn became a leaper")
	_check(not game_script.wave_zombie_is_leaper(12, 28, 1, false),
			"wave 12 must cap leapers at one")
	_check(game_script.wave_zombie_is_leaper(22, 9, 1, false),
			"wave 22 should allow a second leaper")
	_check(game_script.wave_zombie_is_leaper(2, 9, 0, true),
			"BR wave 2 should field one leaper")
	_check(not game_script.wave_zombie_is_leaper(3, 9, 0, true),
			"BR leaper only in wave 2")
	_check(is_equal_approx(game_script.leaper_hp(100.0), 115.0),
			"leaper hp must be x1.15")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-прыгун"),
			"Russian leaper text missing")
	_check(ResourceLoader.exists("res://sounds/leap_crouch.wav"),
			"leap crouch sound missing")
	_check(ResourceLoader.exists("res://sounds/leap_jump.wav"),
			"leap jump sound missing")
	_check(ResourceLoader.exists("res://sounds/leap_land.wav"),
			"leap land sound missing")
	_check("anti_air" in GameState.SECRET_IDS,
			"anti_air missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 12)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the leaper scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_leaper_test failures: ", failures)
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
	var base: Vector2 = Vector2(24000.0, 24000.0)
	player.global_position = base + Vector2(450.0, 0.0)
	var hero_hp_before: float = player.hp

	# Landing: ring on the stationary hero, slam hits hero+pack.
	var leaper: GameZombie = _stage(game, entities,
			"leaper_test_one", base, 400.0, true)
	var ally: GameZombie = _stage(game, entities,
			"leaper_ally", player.global_position + Vector2(60, 30),
			100.0, false)
	ally.set_physics_process(false)
	leaper.set("_leap_cooldown", 0.0)
	leaper.call("_leaper_leap_attack", player)
	await create_timer(0.3).timeout
	_check(leaper.special_action_code == GameZombie.SPECIAL_LEAP_WINDUP
			and leaper.telegraph_length > 300.0,
			"leaper not crouching with landing ring")
	_check(await _wait_code(leaper, GameZombie.SPECIAL_LEAP_AIR, 2.0),
			"leaper never jumped")
	_check(await _wait_code(leaper, GameZombie.SPECIAL_NONE, 3.0),
			"leaper never landed")
	await create_timer(0.2).timeout
	_check(leaper.global_position.distance_to(
			player.global_position) < 200.0,
			"leaper did not land on the ring: %f" % leaper
			.global_position.distance_to(player.global_position))
	_check(player.hp < hero_hp_before,
			"landing slam did not hit the hero")
	_check(ally.hp < 100.0,
			"landing slam did not shove the pack")

	# Secret: kill the next leaper mid-flight.
	player.global_position = base + Vector2(1450.0, 0.0)
	var second: GameZombie = _stage(game, entities,
			"leaper_test_two", base + Vector2(1000.0, 0.0),
			400.0, true)
	second.set("_leap_cooldown", 0.0)
	second.call("_leaper_leap_attack", player)
	_check(await _wait_code(second, GameZombie.SPECIAL_LEAP_AIR, 2.0),
			"second leaper never jumped")
	second.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	_check(GameState.secret_found("anti_air"),
			"killing leaper mid-flight must earn Anti-Air")

	# Echo drop: a third leaper falls out of the air, harmless.
	player.global_position = base + Vector2(2450.0, 0.0)
	var hero_hp_drop: float = player.hp
	var third: GameZombie = _stage(game, entities,
			"leaper_test_three", base + Vector2(2000.0, 0.0),
			400.0, true)
	third.set("_leap_cooldown", 0.0)
	third.call("_leaper_leap_attack", player)
	_check(await _wait_code(third, GameZombie.SPECIAL_LEAP_AIR, 2.0),
			"third leaper never jumped")
	third.apply_echo_stun(1.5)
	await create_timer(1.0).timeout
	_check(third.special_action_code == GameZombie.SPECIAL_NONE,
			"echo-stunned leaper still airborne")
	_check(is_equal_approx(player.hp, hero_hp_drop),
			"dropped leaper still slammed the hero")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_leaper_test failures: ", failures)
	quit(1 if failures > 0 else 0)
