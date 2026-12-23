extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: threat tuning 2026-12-23 -- faster zombies with a fair
# windup telegraph, runner variant, map-zombie aggro radius, shotgun
# pellets all counting in one physics frame, melee no longer 200 px.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Pure tuning math.
	_check(game_script.wave_zombie_speed(1) == 80.0, "wave 1 zombie speed is not 80")
	_check(game_script.wave_zombie_speed(3) == 88.0, "zombie speed does not grow +4/wave")
	_check(game_script.wave_zombie_speed(50) == 120.0, "zombie speed cap is not 120")
	_check(not game_script.wave_zombie_is_runner(1, 6, 0, false),
		"runner must not appear in wave 1")
	_check(game_script.wave_zombie_is_runner(2, 6, 0, false),
		"every 6th zombie from wave 2 should be a runner")
	_check(not game_script.wave_zombie_is_runner(2, 7, 0, false),
		"non-6th zombie became a runner")
	_check(not game_script.wave_zombie_is_runner(2, 12, 1, true),
		"BR wave 2 must cap runners at one (zone pressure)")
	_check(game_script.wave_zombie_is_runner(3, 12, 1, true),
		"BR final wave may field more runners")
	_check(is_equal_approx(game_script.runner_speed(80.0), 116.0), "runner speed x1.45")
	_check(game_script.runner_speed(200.0) == 160.0, "runner speed cap is not 160")
	_check(is_equal_approx(game_script.runner_hp(40.0), 26.0), "runner hp x0.65")
	_check(GamePlayer.MELEE_RANGE == 140.0, "melee range is not 140")

	# Island loot points: 4 chests, not 2.
	var island: Node = load("res://scenes/maps/Island.tscn").instantiate()
	var chest_markers: int = 0
	for child: Node in island.get_children():
		if child.is_in_group("chest_spawn"):
			chest_markers += 1
	_check(chest_markers == 4, "Island must have 4 chest spawns (got %d)" % chest_markers)
	island.free()

	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(23000, 20000)
	await physics_frame

	# Map zombie ignores a far hero, alerts inside the aggro radius.
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.global_position = Vector2(20000, 20000)
	arena.add_child(zombie)
	await _wait(0.5)
	_check(not bool(zombie.get("_alerted")), "map zombie aggroed from 3000 px")
	_check(zombie.get("_current_target") == null, "map zombie targeted a far hero")
	player.global_position = Vector2(20500, 20000)
	await _wait(0.5)
	_check(bool(zombie.get("_alerted")), "map zombie did not alert at 500 px")
	_check(zombie.get_node_or_null("AlertLabel") != null, "alert ! label was not shown")

	# Windup telegraph: no instant damage, stepping out makes it whiff.
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	var hp_before: float = player.hp
	zombie.global_position = player.global_position + Vector2(60, 0)
	zombie.set("_can_attack", true)
	var guard: int = 0
	while not zombie.is_winding_up and guard < 120:
		await physics_frame
		guard += 1
	_check(zombie.is_winding_up, "zombie never started its windup in range")
	_check(player.hp == hp_before, "zombie dealt instant damage without a windup")
	player.global_position += Vector2(500, 0)
	await _wait(0.7)
	_check(player.hp == hp_before, "zombie strike hit a hero who stepped out (no whiff)")

	# Staying in reach: the strike lands after the windup.
	await _wait(1.1) # attack cooldown
	player.set("_invuln_timer", 0.0)
	zombie.global_position = player.global_position + Vector2(60, 0)
	guard = 0
	while not zombie.is_winding_up and guard < 120:
		await physics_frame
		guard += 1
	_check(zombie.is_winding_up, "zombie did not wind up a second time")
	await _wait(0.7)
	_check(player.hp == hp_before - 10.0,
		"zombie strike did not land for 10 (hp=%s)" % player.hp)

	# A melee shove interrupts the windup.
	await _wait(1.1)
	player.set("_invuln_timer", 0.0)
	var hp_after_hit: float = player.hp
	zombie.global_position = player.global_position + Vector2(60, 0)
	zombie.velocity = Vector2.ZERO
	guard = 0
	while not zombie.is_winding_up and guard < 120:
		await physics_frame
		guard += 1
	_check(zombie.is_winding_up, "zombie did not wind up a third time")
	zombie.take_damage(5.0, player.global_position, 300.0)
	await _wait(0.7)
	_check(player.hp == hp_after_hit, "melee shove did not interrupt the windup")

	# Shotgun pellets in one physics frame all count (8 x 12 = 96).
	var pellet_target: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	pellet_target.global_position = Vector2(24000, 21000)
	arena.add_child(pellet_target)
	await physics_frame
	for i: int in 8:
		pellet_target.take_damage(12.0, pellet_target.global_position + Vector2.LEFT, 100.0)
	_check(pellet_target.dead, "same-frame shotgun pellets were eaten by i-frames")

	# Runner look/stats are applied at spawn.
	var runner: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	runner.is_runner = true
	runner.global_position = Vector2(24500, 21000)
	arena.add_child(runner)
	await process_frame
	_check(runner.attack_damage == 8.0, "runner damage is not 8")
	# In winter the orange tint is baked into the runner sheets so
	# the painted-in hat keeps true colours; modulate stays white.
	_check(runner.modulate.is_equal_approx(GameZombie.RUNNER_TINT)
			or (WinterTheme.is_active()
			and runner.modulate.is_equal_approx(Color.WHITE)),
		"runner is not tinted orange")
	_check(runner.animated_sprite.speed_scale > 1.4, "runner animation is not faster")

	arena.queue_free()
	print("threat_tuning_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
