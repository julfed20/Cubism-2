extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: elite shieldbearer (roadmap layer 2, third elite).
# Frontal bullets clank off and crack the shield, flanking wounds,
# heavy hits smash through, overflow breaks the shield, echo stun
# drops the guard, and the shield turns slower than a dash.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _make_zombie(arena: Node2D, at: Vector2) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.is_shieldbearer = true
	zombie.hunts_always = true
	zombie.attack_damage = 10.0
	zombie.speed = 0.0
	zombie.get_node("Health").set("max_health", 500.0)
	zombie.get_node("Health").set("current_health", 500.0)
	zombie.global_position = at
	arena.add_child(zombie)
	return zombie


func _hit(zombie: GameZombie, amount: float, from: Vector2,
		knockback: float) -> void:
	zombie.set("_invuln_timer", 0.0)
	zombie.take_damage(amount, from, knockback)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence: classic wave 7+, slot %7==3, capped; BR wave 1 one.
	_check(not game_script.wave_zombie_is_shieldbearer(6, 3, 0, false),
			"shieldbearer must not appear before wave 7")
	_check(game_script.wave_zombie_is_shieldbearer(7, 3, 0, false),
			"wave 7 slot 3 should be a shieldbearer")
	_check(not game_script.wave_zombie_is_shieldbearer(7, 4, 0, false),
			"non-slot spawn became a shieldbearer")
	_check(not game_script.wave_zombie_is_shieldbearer(7, 10, 1, false),
			"wave 7 must cap shieldbearers at one")
	_check(game_script.wave_zombie_is_shieldbearer(24, 3, 1, false),
			"wave 24 should allow a second shieldbearer")
	_check(not game_script.wave_zombie_is_shieldbearer(24, 10, 2, false),
			"shieldbearers must cap at two")
	_check(game_script.wave_zombie_is_shieldbearer(1, 3, 0, true),
			"BR wave 1 should field one shieldbearer")
	_check(not game_script.wave_zombie_is_shieldbearer(2, 3, 0, true),
			"BR shieldbearer only in wave 1")
	_check(is_equal_approx(game_script.shieldbearer_hp(100.0), 125.0),
			"shieldbearer hp x1.25")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Коряга со щитом"),
			"Russian shieldbearer announcement missing")
	_check(ResourceLoader.exists("res://sounds/shield_clank.wav"),
			"shield clank sound missing")
	_check(ResourceLoader.exists("res://sounds/shield_break.wav"),
			"shield break sound missing")
	for stage: int in 3:
		_check(ResourceLoader.exists(
				"res://sprites/zombie/shield_%d.png" % stage),
				"shield crack stage %d missing" % stage)

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame
	player.global_position = Vector2(20000, 20000)

	var zombie: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-600, 0))
	await process_frame
	_check(zombie.modulate.is_equal_approx(GameZombie.SHIELDBEARER_TINT),
			"shieldbearer is not tinted slate")
	_check(zombie.get_node_or_null("ShieldMark") != null,
			"shield cone mark missing")
	_check(zombie.get_node_or_null("ShieldSprite") != null,
			"shield sprite missing")
	zombie.shield_facing = Vector2.RIGHT
	var hp_before: float = zombie.hp

	# Frontal bullet: no wound, shield cracks.
	_hit(zombie, 20.0, zombie.global_position + Vector2(200, 0), 100.0)
	_check(is_equal_approx(zombie.hp, hp_before),
			"frontal bullet wounded through the shield")
	_check(zombie.shield_ratio < 1.0 and zombie.shield_ratio > 0.7,
			"frontal bullet did not crack the shield")

	# Flank shot from behind: full damage.
	_hit(zombie, 20.0, zombie.global_position + Vector2(-200, 0), 100.0)
	_check(is_equal_approx(zombie.hp, hp_before - 20.0),
			"flank bullet did not wound")

	# Side shot outside the cone: full damage too.
	_hit(zombie, 10.0, zombie.global_position + Vector2(0, -200), 100.0)
	_check(is_equal_approx(zombie.hp, hp_before - 30.0),
			"side bullet outside the cone was blocked")

	# Echo stun drops the guard: frontal bullet wounds.
	zombie.apply_echo_stun(1.0)
	_check(zombie.is_echo_stunned(), "echo stun did not apply")
	_hit(zombie, 10.0, zombie.global_position + Vector2(200, 0), 100.0)
	_check(is_equal_approx(zombie.hp, hp_before - 40.0),
			"stunned shieldbearer still blocked frontal fire")
	zombie.set("_echo_stun_timer", 0.0)

	# Heavy melee shove smashes through and wrecks the shield.
	var ratio_before: float = zombie.shield_ratio
	_hit(zombie, 15.0, zombie.global_position + Vector2(60, 0), 300.0)
	_check(is_equal_approx(zombie.hp, hp_before - 55.0),
			"melee shove did not smash through")
	_check(zombie.shield_ratio < ratio_before - 0.2,
			"melee shove did not wreck the shield")

	# Frontal fire until the shield shatters: overflow passes
	# through and the zombie speeds up.
	var speed_before: float = zombie.speed
	zombie.speed = 100.0
	speed_before = zombie.speed
	var guard: int = 0
	while zombie.shield_ratio > 0.0 and guard < 20:
		_hit(zombie, 20.0, zombie.global_position + Vector2(200, 0), 100.0)
		guard += 1
	_check(zombie.shield_ratio <= 0.0, "shield never broke")
	_check(zombie.speed > speed_before,
			"shieldbearer did not speed up after the break")
	var hp_after_break: float = zombie.hp
	_hit(zombie, 10.0, zombie.global_position + Vector2(200, 0), 100.0)
	_check(is_equal_approx(zombie.hp, hp_after_break - 10.0),
			"broken shield still blocked frontal fire")
	zombie.queue_free()
	await process_frame

	# The shield turns at a limited rate: a hero teleporting behind
	# it (the dash) opens the back before it swings round.
	var turner: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(0, -500))
	await process_frame
	turner.shield_facing = Vector2.RIGHT
	player.global_position = turner.global_position + Vector2(-300, 0)
	turner.set("_current_target", player)
	turner.call("_tick_shield", 0.1)
	_check(turner.shield_facing.dot(Vector2.LEFT) < 0.0,
			"shield snapped round instantly; dash flank is impossible")
	_check(turner.shield_blocks_hit(
			turner.global_position + Vector2(-200, 0), 100.0) == false,
			"back was still covered right after the flank")
	for i: int in 20:
		turner.call("_tick_shield", 0.1)
	_check(turner.shield_facing.dot(Vector2.LEFT) > 0.95,
			"shield never turned to face the hero")

	print("elite_shieldbearer_test failures: ", failures)
	quit(1 if failures > 0 else 0)
