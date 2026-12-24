extends SceneTree
# Regression: elite burrower (roadmap layer 2). Dives underground,
# the mound hunts the hero, eruption ring hits hero and pack;
# underground it cannot be shot, echo flushes it out harmless;
# killing it right after it surfaces earns Mole Whacker.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, burrower: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, burrower) as GameZombie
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
	_check(not game_script.wave_zombie_is_burrower(10, 8, 0, false),
			"burrower must not appear before wave 11")
	_check(game_script.wave_zombie_is_burrower(11, 8, 0, false),
			"wave 11 slot 8 should be a burrower")
	_check(not game_script.wave_zombie_is_burrower(11, 9, 0, false),
			"non-slot spawn became a burrower")
	_check(not game_script.wave_zombie_is_burrower(11, 25, 1, false),
			"wave 11 must cap burrowers at one")
	_check(game_script.wave_zombie_is_burrower(20, 8, 1, false),
			"wave 20 should allow a second burrower")
	_check(game_script.wave_zombie_is_burrower(2, 8, 0, true),
			"BR wave 2 should field one burrower")
	_check(not game_script.wave_zombie_is_burrower(3, 8, 0, true),
			"BR burrower only in wave 2")
	_check(is_equal_approx(game_script.burrower_hp(100.0), 110.0),
			"burrower hp must be x1.10")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-копатель"),
			"Russian burrower text missing")
	_check(ResourceLoader.exists("res://sounds/burrow_dive.wav"),
			"burrow dive sound missing")
	_check(ResourceLoader.exists("res://sounds/burrow_rumble.wav"),
			"burrow rumble sound missing")
	_check(ResourceLoader.exists("res://sounds/burrow_emerge.wav"),
			"burrow emerge sound missing")
	_check("mole_whacker" in GameState.SECRET_IDS,
			"mole_whacker missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 11)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the burrower scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_burrower_test failures: ", failures)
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

	# Eruption: mound hunts the stationary hero, ring hits hero
	# and the pack standing next to him.
	var burrower: GameZombie = _stage(game, entities,
			"burrower_test_one", base, 400.0, true)
	var ally: GameZombie = _stage(game, entities,
			"burrower_ally", player.global_position + Vector2(60, 30),
			100.0, false)
	ally.set_physics_process(false)
	burrower.set("_burrow_cooldown", 0.0)
	burrower.call("_burrower_burrow_attack", player)
	await create_timer(1.1).timeout
	_check(burrower.special_action_code == GameZombie.SPECIAL_BURROW
			and burrower.telegraph_length > 0.0,
			"burrower not underground mid-travel")
	_check(not burrower.animated_sprite.visible,
			"burrower sprite must hide underground")
	var hp_underground: float = burrower.hp
	burrower.take_damage(50.0, player.global_position, 0.0)
	_check(is_equal_approx(burrower.hp, hp_underground),
			"underground burrower took bullet damage")
	_check(await _wait_code(burrower, GameZombie.SPECIAL_NONE, 4.0),
			"burrower never surfaced")
	await create_timer(0.2).timeout
	_check(burrower.global_position.distance_to(
			player.global_position) < 200.0,
			"mound did not hunt the hero: %f" % burrower
			.global_position.distance_to(player.global_position))
	_check(player.hp < hero_hp_before,
			"eruption ring did not hit the hero")
	_check(ally.hp < 100.0,
			"eruption ring did not shove the pack")

	# Secret: kill it right after it surfaces.
	burrower.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	_check(GameState.secret_found("mole_whacker"),
			"killing burrower on eruption must earn Mole Whacker")

	# Echo flush: a second burrower surfaces early, harmless.
	player.global_position = base + Vector2(1450.0, 0.0)
	var hero_hp_flush: float = player.hp
	var second: GameZombie = _stage(game, entities,
			"burrower_test_two", base + Vector2(1000.0, 0.0),
			400.0, true)
	second.set("_burrow_cooldown", 0.0)
	second.call("_burrower_burrow_attack", player)
	await create_timer(0.9).timeout
	_check(second.special_action_code == GameZombie.SPECIAL_BURROW,
			"second burrower not underground before flush")
	second.apply_echo_stun(1.5)
	_check(await _wait_code(second, GameZombie.SPECIAL_NONE, 3.0),
			"flushed burrower never surfaced")
	await create_timer(0.2).timeout
	_check(is_equal_approx(player.hp, hero_hp_flush),
			"flushed burrower still hurt the hero")
	_check(second.global_position.distance_to(
			player.global_position) > GameZombie.BURROW_EMERGE_RADIUS,
			"flushed burrower surfaced on top of the hero")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_burrower_test failures: ", failures)
	quit(1 if failures > 0 else 0)
