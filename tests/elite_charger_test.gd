extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: elite charger (roadmap layer 2). Paws, telegraphs a
# lane, charges through it trampling its own pack; sidestepping
# hero is safe, standing hero takes the heavy hit, a wall crash
# stuns it, and five trample kills in one charge earn Matador.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _stage(game: Node, entities: Node, zombie_id: String,
		at: Vector2, hp: float, charger: bool) -> GameZombie:
	var zombie: GameZombie = game.call("_make_wave_zombie", zombie_id,
			at, hp, 0.0, false, 10.0, false, false, false,
			false, false, false, false, false, "", charger) as GameZombie
	entities.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence: classic wave 9+, slot %11==5, capped; BR wave 2.
	_check(not game_script.wave_zombie_is_charger(8, 5, 0, false),
			"charger must not appear before wave 9")
	_check(game_script.wave_zombie_is_charger(9, 5, 0, false),
			"wave 9 slot 5 should be a charger")
	_check(not game_script.wave_zombie_is_charger(9, 6, 0, false),
			"non-slot spawn became a charger")
	_check(not game_script.wave_zombie_is_charger(9, 16, 1, false),
			"wave 9 must cap chargers at one")
	_check(game_script.wave_zombie_is_charger(16, 5, 1, false),
			"wave 16 should allow a second charger")
	_check(not game_script.wave_zombie_is_charger(16, 16, 2, false),
			"chargers must cap at two")
	_check(game_script.wave_zombie_is_charger(2, 5, 0, true),
			"BR wave 2 should field one charger")
	_check(not game_script.wave_zombie_is_charger(3, 5, 0, true),
			"BR charger only in wave 2")
	_check(is_equal_approx(game_script.charger_hp(100.0), 145.0),
			"charger hp must be x1.45")
	_check(not game_script.charger_secret_reached(4),
			"four trample kills must not reach Matador")
	_check(game_script.charger_secret_reached(5),
			"five trample kills must reach Matador")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга-таран"),
			"Russian charger text missing")
	_check(language_source.contains("МАТАДОР"),
			"Russian Matador name missing")
	_check(ResourceLoader.exists("res://sounds/charger_snort.wav"),
			"charger snort sound missing")
	_check(ResourceLoader.exists("res://sounds/charger_crash.wav"),
			"charger crash sound missing")
	_check("matador" in GameState.SECRET_IDS,
			"matador missing from the secrets shelf")

	# Whole charge on the real game scene.
	GameState.current_mode = "classic"
	var saved_secrets: Dictionary = GameState.secrets_found.duplicate()
	GameState.secrets_found = {}
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	game.set("wave_number", 9)
	game.set("_wave_kill_quota", 50)
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the charger scene")
	if player == null:
		GameState.secrets_found = saved_secrets
		game.queue_free()
		print("elite_charger_test failures: ", failures)
		quit(1)
		return
	# Clear the staged wave so only our actors are on the lane.
	# Earlier tests leak heroes too: the charger must aim at ours.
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
	# Freeze hero physics: leaked input/velocity from earlier tests
	# must not bend the locked lane away from the pack.
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	# Stage far outside the map: no building/chest/prop can stop
	# the charge halfway (random hero spawn made this flaky).
	var base: Vector2 = Vector2(20000.0, 20000.0)
	player.global_position = base + Vector2(420.0, 0.0)

	# Charge one: hero sidesteps (teleports out of the lane after
	# the aim locks), pack of five in the lane gets trampled dead.
	var charger: GameZombie = _stage(game, entities,
			"charger_test_one", base, 400.0, true)
	var pack: Array = []
	for i: int in 5:
		pack.append(_stage(game, entities, "charger_pack_%d" % i,
				base + Vector2(110.0 + 55.0 * float(i), 0.0),
				50.0, false))
	await process_frame
	_check(charger.is_charger, "staged zombie is not a charger")
	_check(charger.modulate.is_equal_approx(GameZombie.CHARGER_TINT),
			"charger is not tinted orange")
	_check(charger.get_node_or_null("ChargerMark") != null,
			"charger ground ring missing")
	charger.set("_charge_cooldown", 0.0)
	charger.call("_charger_charge_attack", player)
	await process_frame
	_check(charger.special_action_code
			== GameZombie.SPECIAL_CHARGE_WINDUP,
			"charger never telegraphed its lane")
	_check(charger.telegraph_length > 400.0,
			"charger lane telegraph too short")
	player.global_position += Vector2(0.0, 320.0)
	await create_timer(2.2).timeout
	var trampled_dead: int = 0
	for node: Variant in pack:
		# Dead zombies free themselves after the death animation.
		if not is_instance_valid(node) or (node as GameZombie).dead:
			trampled_dead += 1
	_check(trampled_dead == 5,
			"charge must trample the whole pack, got %d" % trampled_dead)
	_check(GameState.secret_found("matador"),
			"five trample kills must earn Matador")
	_check(charger.global_position.x > base.x + 300.0,
			"charger did not charge down the lane")

	# Charge two: hero stands in the lane and takes the heavy hit.
	charger.global_position = base
	player.global_position = base + Vector2(420.0, 0.0)
	player.replace_shield(0.0)
	var hp_before: float = player.hp
	charger.set("_charge_cooldown", 0.0)
	charger.set("_can_attack", true)
	charger.set("is_attacking", false)
	charger.call("_charger_charge_attack", player)
	var hit_waited: float = 0.0
	while player.hp >= hp_before and hit_waited < 3.2:
		await create_timer(0.1).timeout
		hit_waited += 0.1
	_check(player.hp < hp_before,
			"standing in the lane must hurt the hero")

	# Charge three: a wall in the lane crashes and stuns it.
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40.0, 400.0)
	shape.shape = rect
	wall.add_child(shape)
	entities.add_child(wall)
	charger.global_position = base
	player.global_position = base + Vector2(420.0, 0.0)
	player.replace_shield(60.0)
	wall.global_position = base + Vector2(220.0, 0.0)
	charger.set("_charge_cooldown", 0.0)
	charger.set("_can_attack", true)
	charger.set("is_attacking", false)
	charger.call("_charger_charge_attack", player)
	var crash_waited: float = 0.0
	while not charger.is_echo_stunned() and crash_waited < 4.0:
		await create_timer(0.1).timeout
		crash_waited += 0.1
	_check(charger.is_echo_stunned(),
			"wall crash must stun the charger")

	GameState.secrets_found = saved_secrets
	game.queue_free()
	await process_frame
	await process_frame
	print("elite_charger_test failures: ", failures)
	quit(0 if failures == 0 else 1)
