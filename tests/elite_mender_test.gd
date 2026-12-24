extends SceneTree
# Regression: elite mender (roadmap layer 2). Channels a heal ring
# over wounded pack; boss/caravan never mend; killing it mid-cast
# earns the Silenced Mender secret.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, mender: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			mender) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_mender(9, 6, 0, false),
			"mender must not appear before wave 10")
	_check(game_script.wave_zombie_is_mender(10, 6, 0, false),
			"wave 10 slot 6 should be a mender")
	_check(not game_script.wave_zombie_is_mender(10, 7, 0, false),
			"non-slot spawn became a mender")
	_check(not game_script.wave_zombie_is_mender(10, 19, 1, false),
			"wave 10 must cap menders at one")
	_check(game_script.wave_zombie_is_mender(18, 6, 1, false),
			"wave 18 should allow a second mender")
	_check(game_script.wave_zombie_is_mender(2, 6, 0, true),
			"BR wave 2 should field one mender")
	_check(not game_script.wave_zombie_is_mender(3, 6, 0, true),
			"BR mender only in wave 2")
	_check(is_equal_approx(game_script.mender_hp(100.0), 120.0),
			"mender hp must be x1.20")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-лекарь"),
			"Russian mender text missing")
	_check(ResourceLoader.exists("res://sounds/mender_channel.wav"),
			"mender channel sound missing")
	_check(ResourceLoader.exists("res://sounds/mender_heal.wav"),
			"mender heal sound missing")
	_check("silenced_mender" in GameState.SECRET_IDS,
			"silenced_mender missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 10)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the mender scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_mender_test failures: ", failures)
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
	player.replace_shield(60.0)
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var base: Vector2 = Vector2(24000.0, 24000.0)
	player.global_position = base + Vector2(900.0, 0.0)

	# Heal: two wounded allies inside the ring mend 35% of max.
	var mender: GameZombie = _stage(game, entities,
			"mender_test_one", base, 400.0, true)
	var ally_a: GameZombie = _stage(game, entities,
			"mender_ally_a", base + Vector2(120, 0), 100.0, false)
	var ally_b: GameZombie = _stage(game, entities,
			"mender_ally_b", base + Vector2(-120, 40), 100.0, false)
	var far: GameZombie = _stage(game, entities,
			"mender_far", base + Vector2(700, 0), 100.0, false)
	for ally: GameZombie in [ally_a, ally_b, far]:
		ally.hp = 40.0
		ally.network_health = 40.0
		ally.get_node("Health").set("current_health", 40.0)
		ally.set_physics_process(false)
	mender.set("_mend_cooldown", 0.0)
	mender.call("_mender_mend_attack")
	await create_timer(1.6).timeout
	_check(ally_a.hp > 70.0, "ally A was not healed: %f" % ally_a.hp)
	_check(ally_b.hp > 70.0, "ally B was not healed: %f" % ally_b.hp)
	_check(is_equal_approx(far.hp, 40.0),
			"far zombie outside ring was healed")

	# Secret: kill a second mender mid-channel.
	ally_a.hp = 30.0
	ally_b.hp = 30.0
	mender.set("_mend_cooldown", 0.0)
	mender.call("_mender_mend_attack")
	await create_timer(0.3).timeout
	_check(mender.special_action_code == 9,
			"mender not channeling before the kill")
	mender.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	_check(GameState.secret_found("silenced_mender"),
			"killing mender mid-cast must earn Silenced Mender")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_mender_test failures: ", failures)
	quit(1 if failures > 0 else 0)
