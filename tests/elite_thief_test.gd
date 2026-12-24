extends SceneTree
# Regression: elite thief (roadmap layer 2). Snatches match
# coins instead of biting and flees; killing it in the chase
# drops the coins back and a fast catch earns Caught the
# Thief; letting the flee clock run out loses the coins.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", false,
			false, false, false, false, false, true) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(not game_script.wave_zombie_is_thief(14, 17, 0, false),
			"thief must not appear before wave 15")
	_check(game_script.wave_zombie_is_thief(15, 17, 0, false),
			"wave 15 slot 17 should be a thief")
	_check(not game_script.wave_zombie_is_thief(15, 18, 0, false),
			"non-slot spawn became a thief")
	_check(not game_script.wave_zombie_is_thief(15, 48, 1, false),
			"wave 15 must cap thieves at one")
	_check(game_script.wave_zombie_is_thief(28, 17, 1, false),
			"wave 28 should allow a second thief")
	_check(game_script.wave_zombie_is_thief(2, 17, 0, true),
			"BR wave 2 should field one thief")
	_check(not game_script.wave_zombie_is_thief(3, 17, 0, true),
			"BR thief only in wave 2")
	_check(is_equal_approx(game_script.thief_hp(100.0), 110.0),
			"thief hp must be x1.10")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-воришка"),
			"Russian thief text missing")
	_check(ResourceLoader.exists("res://sounds/thief_snatch.wav"),
			"thief snatch sound missing")
	_check(ResourceLoader.exists("res://sounds/thief_escape.wav"),
			"thief escape sound missing")
	_check("caught_thief" in GameState.SECRET_IDS,
			"caught_thief missing from the secrets shelf")

	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 15)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the thief scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_thief_test failures: ", failures)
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
	player.coins = 40
	var hp_before: float = player.hp

	# Snatch: coins drop, no bite, thief bolts with the sack.
	var thief: GameZombie = _stage(game, entities,
			"thief_test_one", base + Vector2(60.0, 0.0), 400.0)
	thief.set("_steal_cooldown", 0.0)
	thief.call("_thief_steal_attack", player)
	await create_timer(0.7).timeout
	_check(player.coins == 15,
			"thief must snatch 25 coins, hero has %d" % player.coins)
	_check(thief.stolen_coins == 25, "thief not carrying the coins")
	_check(is_equal_approx(player.hp, hp_before),
			"snatch must not bite the hero")
	_check(thief.special_action_code == GameZombie.SPECIAL_THIEF_FLEE,
			"thief not fleeing after the snatch")
	var flee_from: Vector2 = thief.global_position
	await create_timer(0.6).timeout
	_check(thief.global_position.distance_to(player.global_position)
			> flee_from.distance_to(player.global_position) + 40.0,
			"fleeing thief is not gaining distance")

	# Echo plants the fleeing thief: free catch window.
	_check(thief.apply_echo_stun(1.2), "echo refused on fleeing thief")
	var planted: Vector2 = thief.global_position
	await create_timer(0.5).timeout
	_check(thief.global_position.distance_to(planted) < 5.0,
			"echo-stunned thief kept fleeing")

	# Caught fast: secret + stolen coins drop back as pickups.
	thief.take_damage(9999.0, player.global_position, 0.0)
	await process_frame
	await process_frame
	_check(GameState.secret_found("caught_thief"),
			"fast catch must earn Caught the Thief")
	var dropped: int = 0
	for node: Node in entities.get_children():
		if node is GamePickup and node.item_id == "coin":
			dropped += node.amount
	_check(dropped >= 25,
			"stolen coins must drop back, got %d" % dropped)

	# Escape: clock runs out, coins are gone, hunter again.
	player.global_position = base + Vector2(2000.0, 0.0)
	player.coins = 10
	var second: GameZombie = _stage(game, entities,
			"thief_test_two", base + Vector2(2060.0, 0.0), 400.0)
	second.set("_steal_cooldown", 0.0)
	second.call("_thief_steal_attack", player)
	await create_timer(0.7).timeout
	_check(player.coins == 0 and second.stolen_coins == 10,
			"thief must take only what the hero carries")
	second.set("_flee_timer", 0.05)
	await create_timer(0.4).timeout
	_check(second.stolen_coins == 0
			and second.special_action_code == GameZombie.SPECIAL_NONE,
			"escaped thief must keep the coins and hunt again")

	# Empty pockets: no snatch, no flee.
	var third: GameZombie = _stage(game, entities,
			"thief_test_three", base + Vector2(2060.0, 300.0), 400.0)
	player.global_position = base + Vector2(2000.0, 300.0)
	player.coins = 0
	third.set("_steal_cooldown", 0.0)
	third.call("_thief_steal_attack", player)
	await create_timer(0.7).timeout
	_check(third.stolen_coins == 0
			and third.special_action_code == GameZombie.SPECIAL_NONE,
			"thief fled with empty pockets")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	print("elite_thief_test failures: ", failures)
	quit(1 if failures > 0 else 0)
