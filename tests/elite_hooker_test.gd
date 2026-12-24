extends SceneTree
# Regression: elite hooker (roadmap layer 2). Casts a hook with
# the exact catch ring, reels a caught hero toward the pack;
# killing it mid-reel earns Cut the Line; a dash snaps the chain.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, hooker: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, hooker) as GameZombie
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
	_check(not game_script.wave_zombie_is_hooker(12, 11, 0, false),
			"hooker must not appear before wave 13")
	_check(game_script.wave_zombie_is_hooker(13, 11, 0, false),
			"wave 13 slot 11 should be a hooker")
	_check(not game_script.wave_zombie_is_hooker(13, 12, 0, false),
			"non-slot spawn became a hooker")
	_check(not game_script.wave_zombie_is_hooker(13, 34, 1, false),
			"wave 13 must cap hookers at one")
	_check(game_script.wave_zombie_is_hooker(24, 11, 1, false),
			"wave 24 should allow a second hooker")
	_check(game_script.wave_zombie_is_hooker(2, 11, 0, true),
			"BR wave 2 should field one hooker")
	_check(not game_script.wave_zombie_is_hooker(3, 11, 0, true),
			"BR hooker only in wave 2")
	_check(is_equal_approx(game_script.hooker_hp(100.0), 120.0),
			"hooker hp must be x1.20")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-рыбак"),
			"Russian hooker text missing")
	_check(ResourceLoader.exists("res://sounds/hook_cast.wav"),
			"hook cast sound missing")
	_check(ResourceLoader.exists("res://sounds/hook_catch.wav"),
			"hook catch sound missing")
	_check(ResourceLoader.exists("res://sounds/hook_snap.wav"),
			"hook snap sound missing")
	_check("cut_the_line" in GameState.SECRET_IDS,
			"cut_the_line missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 13)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the hooker scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_hooker_test failures: ", failures)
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

	# Reel: stationary hero in the ring gets dragged in.
	var hooker: GameZombie = _stage(game, entities,
			"hooker_test_one", base, 400.0, true)
	hooker.set("_hook_cooldown", 0.0)
	hooker.call("_hooker_hook_attack", player)
	await create_timer(0.3).timeout
	_check(hooker.special_action_code == GameZombie.SPECIAL_HOOK_WINDUP
			and hooker.telegraph_length > 300.0,
			"hooker not casting with catch ring")
	_check(await _wait_code(hooker, GameZombie.SPECIAL_HOOK_REEL, 2.0),
			"hooker never caught the hero")
	await create_timer(0.5).timeout
	_check(player.global_position.distance_to(base) < 380.0,
			"reel did not drag the hero in: %f" % player
			.global_position.distance_to(base))
	_check(await _wait_code(hooker, GameZombie.SPECIAL_NONE, 3.0),
			"hooker never finished the reel")

	# Secret: kill the next hooker mid-reel.
	player.global_position = base + Vector2(1450.0, 0.0)
	var second: GameZombie = _stage(game, entities,
			"hooker_test_two", base + Vector2(1000.0, 0.0),
			400.0, true)
	second.set("_hook_cooldown", 0.0)
	second.call("_hooker_hook_attack", player)
	_check(await _wait_code(second, GameZombie.SPECIAL_HOOK_REEL, 2.0),
			"second hooker never caught the hero")
	second.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	_check(GameState.secret_found("cut_the_line"),
			"killing hooker mid-reel must earn Cut the Line")

	# Miss: hero far from the ring is not dragged.
	player.global_position = base + Vector2(2900.0, 0.0)
	var third: GameZombie = _stage(game, entities,
			"hooker_test_three", base + Vector2(2000.0, 0.0),
			400.0, true)
	third.set("_hook_cooldown", 0.0)
	third.call("_hooker_hook_attack", player)
	await create_timer(0.2).timeout
	player.global_position = base + Vector2(2000.0, 900.0)
	await create_timer(1.2).timeout
	_check(third.special_action_code == GameZombie.SPECIAL_NONE,
			"missed hook still reeling")
	_check(player.global_position.distance_to(
			base + Vector2(2000.0, 900.0)) < 5.0,
			"missed hook dragged the hero")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_hooker_test failures: ", failures)
	quit(1 if failures > 0 else 0)
