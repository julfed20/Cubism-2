extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: dash must have something to dodge (owner playtest
# 2026-12-23). Runner lunge catches a hero who just runs straight
# away, a dash sidestep whiffs it; spitter acid glob hits a hero who
# stands still, leaves a puddle that slows + ticks after exposure,
# and dashing through the puddle is safe.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _reset_player(player: GamePlayer, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.hp = 100.0
	player.get_node("Health").set("current_health", 100.0)
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	player.set("_last_stand_used", false)
	player.set("_dash_cooldown_timer", 0.0)
	player.set("_dash_timer", 0.0)


func _make_zombie(arena: Node2D, at: Vector2, runner: bool,
		spitter: bool, damage: float) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.is_runner = runner
	zombie.is_spitter = spitter
	zombie.hunts_always = true
	zombie.attack_damage = damage
	zombie.speed = 120.0 if runner else 80.0
	zombie.global_position = at
	arena.add_child(zombie)
	zombie.set("_lunge_cooldown", 0.0)
	zombie.set("_spit_cooldown", 0.0)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence math: spitters from wave 3, capped, BR final only.
	_check(not game_script.wave_zombie_is_spitter(2, 5, 0, false),
			"spitter must not appear in wave 2")
	_check(game_script.wave_zombie_is_spitter(3, 5, 0, false),
			"every 5th spawn from wave 3 should be a spitter")
	_check(not game_script.wave_zombie_is_spitter(3, 6, 0, false),
			"non-5th spawn became a spitter")
	_check(not game_script.wave_zombie_is_spitter(3, 10, 1, false),
			"wave 3 must cap spitters at one")
	_check(game_script.wave_zombie_is_spitter(8, 10, 2, false),
			"wave 8 should allow a third spitter")
	_check(not game_script.wave_zombie_is_spitter(8, 15, 3, false),
			"wave 8 must cap spitters at three")
	_check(game_script.wave_zombie_is_spitter(3, 5, 0, true),
			"BR final wave should field one spitter")
	_check(not game_script.wave_zombie_is_spitter(3, 10, 1, true),
			"BR must cap spitters at one")
	_check(is_equal_approx(game_script.spitter_hp(40.0), 30.0),
			"spitter hp x0.75")
	_check(GameZombie.LUNGE_SPEED > 200.0 * 3.0,
			"lunge must outrun the hero's 200 px/s by a wide margin")
	_check(GameZombie.ACID_GLOB_SPEED > 200.0 * 2.5,
			"acid glob must be too fast to outrun straight")
	_check(ResourceLoader.exists("res://sounds/acid_spit.wav"),
			"acid spit sound missing")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Кислотная коряга"),
			"Russian spitter announcement missing")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame

	# Attack director: another telegraphing threat blocks the slot.
	var director_a: GameZombie = _make_zombie(arena,
			Vector2(30000, 30000), true, false, 10.0)
	var director_b: GameZombie = _make_zombie(arena,
			Vector2(31000, 30000), true, false, 10.0)
	await physics_frame
	_check(bool(director_a.call("_dash_threat_slot_free")),
			"slot should be free with no telegraphs")
	director_b.special_action_code = GameZombie.SPECIAL_SPIT_WINDUP
	_check(not bool(director_a.call("_dash_threat_slot_free")),
			"spit telegraph must block a simultaneous lunge")
	director_b.special_action_code = GameZombie.SPECIAL_NONE
	director_a.queue_free()
	director_b.queue_free()
	await physics_frame

	# Lunge catches a hero who just runs straight away (walking is
	# not enough -- this is the whole point).
	_reset_player(player, Vector2(20000, 20000))
	var runner: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-170, 0), true, false, 10.0)
	Input.action_press("ui_right")
	var guard: int = 0
	while runner.special_action_code != GameZombie.SPECIAL_LUNGE_WINDUP \
			and guard < 120:
		await physics_frame
		guard += 1
	_check(runner.special_action_code == GameZombie.SPECIAL_LUNGE_WINDUP,
			"runner never telegraphed its lunge")
	_check(runner.telegraph_direction.x > 0.9,
			"lunge telegraph does not point at the hero")
	_check(runner.telegraph_length > 300.0,
			"lunge lane telegraph too short")
	await _wait(GameZombie.LUNGE_WINDUP + GameZombie.LUNGE_DURATION + 0.3)
	Input.action_release("ui_right")
	_check(player.hp < 100.0,
			"lunge missed a hero running straight away (hp=%s)" % player.hp)
	_check(is_equal_approx(player.hp, 90.0),
			"lunge damage should be 1.25x runner bite = 10 (hp=%s)"
			% player.hp)
	runner.queue_free()
	await physics_frame

	# A late dash sideways whiffs the same lunge completely.
	_reset_player(player, Vector2(22000, 20000))
	var runner2: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-170, 0), true, false, 10.0)
	guard = 0
	while runner2.special_action_code != GameZombie.SPECIAL_LUNGE_WINDUP \
			and guard < 120:
		await physics_frame
		guard += 1
	_check(runner2.special_action_code == GameZombie.SPECIAL_LUNGE_WINDUP,
			"second runner never telegraphed its lunge")
	await _wait(0.35) # late reaction: telegraph almost over
	_check(player.try_dash(Vector2.DOWN), "dash did not start")
	await _wait(GameZombie.LUNGE_WINDUP + GameZombie.LUNGE_DURATION + 0.4)
	_check(player.hp == 100.0,
			"dash sidestep did not whiff the lunge (hp=%s)" % player.hp)
	runner2.queue_free()
	await physics_frame

	# Spitter: glob hits a stationary hero and leaves a puddle.
	_reset_player(player, Vector2(24000, 20000))
	var spitter: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-420, 0), false, true, 12.0)
	await process_frame
	# In winter the acid tint is baked into the spitter sheets so
	# the painted-in hat keeps true colours; modulate stays white.
	_check(spitter.modulate.is_equal_approx(GameZombie.SPITTER_TINT)
			or (WinterTheme.is_active()
			and spitter.modulate.is_equal_approx(Color.WHITE)),
			"spitter is not tinted acid-green")
	_check(spitter.get_node_or_null("SpitterMark") != null,
			"spitter cheek marker missing")
	guard = 0
	while spitter.special_action_code != GameZombie.SPECIAL_SPIT_WINDUP \
			and guard < 180:
		await physics_frame
		guard += 1
	_check(spitter.special_action_code == GameZombie.SPECIAL_SPIT_WINDUP,
			"spitter never telegraphed its spit")
	_check(spitter.telegraph_length > 380.0,
			"spit aim line does not reach the hero")
	await _wait(GameZombie.SPIT_WINDUP + 1.1)
	_check(is_equal_approx(player.hp, 91.0),
			"acid glob should deal 0.75x bite = 9 (hp=%s)" % player.hp)
	var puddles: Array[Node] = get_nodes_in_group("acid_puddle")
	_check(puddles.size() >= 1, "acid glob left no puddle")
	spitter.queue_free()

	# Puddle: slow while inside, tick damage only after exposure.
	if puddles.size() >= 1:
		var puddle: Node2D = puddles[0] as Node2D
		# Fresh exposure clock: the hero already stood in this puddle
		# after the glob hit, which correctly counts as exposure.
		puddle.set("_exposure", {})
		_reset_player(player, puddle.global_position)
		await _wait(0.25)
		_check(player.hp == 100.0,
				"puddle ticked before 0.5s exposure (hp=%s)" % player.hp)
		_check(is_equal_approx(
				float(player.call("_resin_speed_multiplier")), 0.85),
				"puddle does not slow the hero by 15%")
		await _wait(0.55)
		_check(player.hp < 100.0,
				"puddle never ticked after exposure (hp=%s)" % player.hp)

		# Dashing through the puddle is safe (i-frames + brief
		# exposure), which is the traversal use of dash.
		_reset_player(player, puddle.global_position + Vector2(-90, 0))
		await physics_frame
		_check(player.try_dash(Vector2.RIGHT), "puddle dash did not start")
		await _wait(0.35)
		_check(player.hp == 100.0,
				"dash through acid puddle took damage (hp=%s)" % player.hp)
		player.global_position = puddle.global_position + Vector2(400, 0)

	arena.queue_free()
	print("dash_threats_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
