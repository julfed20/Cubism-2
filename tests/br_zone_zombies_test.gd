extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression (owner playtest 2026-12-24): in Battle Royale zombies
# did not die to the zone -- unfair. Now they burn on the same tick
# as heroes (boss/elites too), a zone kill pays no coins and gives
# no kill credit, and zombies steer back inside the circle instead
# of chasing a hero out of it.

var failures: int = 0


class StubGame:
	extends Node2D
	var zone_center: Vector2 = Vector2.ZERO
	var zone_radius: float = 500.0
	var rewards: int = 0
	var boss_defeated: int = 0

	func is_battle_royale_mode() -> bool:
		return true

	func is_position_outside_zone(at: Vector2) -> bool:
		return at.distance_to(zone_center) > zone_radius

	func drop_zombie_rewards(_at: Vector2, _bonus: int = 0,
			_is_boss: bool = false) -> void:
		rewards += 1

	func on_boss_defeated(_secret: bool = false,
			_at: Vector2 = Vector2.ZERO) -> void:
		boss_defeated += 1


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _make_zombie(arena: Node2D, at: Vector2, hp: float) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.hunts_always = true
	zombie.attack_damage = 0.0
	zombie.get_node("Health").set("max_health", hp)
	zombie.get_node("Health").set("current_health", hp)
	zombie.global_position = at
	arena.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Pure safe-point pull: inside untouched, outside lands inside
	# the edge keeping direction.
	_check(game_script.zone_safe_point(Vector2(100, 0), Vector2.ZERO,
			500.0) == Vector2(100, 0),
			"inside point must not move")
	var pulled: Vector2 = game_script.zone_safe_point(
			Vector2(900, 0), Vector2.ZERO, 500.0)
	_check(absf(pulled.length() - 430.0) < 0.5,
			"pulled point must sit at radius-margin, got %f"
			% pulled.length())

	var arena := StubGame.new()
	root.add_child(arena)
	current_scene = arena
	await process_frame

	# Outside the zone with no hero to hunt: the zombie runs back
	# toward the circle instead of standing in the burn.
	var runner := _make_zombie(arena, Vector2(900, 0), 200.0)
	await physics_frame
	var start_distance: float = runner.global_position.length()
	for i: int in 40:
		await physics_frame
	_check(runner.global_position.length() < start_distance - 40.0,
			"zombie outside zone must move inside: %f -> %f"
			% [start_distance, runner.global_position.length()])

	# Zone burn hurts, and a lethal tick kills honestly: dead,
	# died_to_zone, no coin reward, no kill credit.
	var victim := _make_zombie(arena, Vector2(900, 300), 30.0)
	victim.last_attacker_id = 7
	victim.take_zone_damage(5.0, Vector2.ZERO)
	_check(victim.hp < 30.0 and not victim.dead,
			"zone tick must hurt a zombie, hp %f" % victim.hp)
	_check(not victim.died_to_zone,
			"non-lethal zone tick must not mark died_to_zone")
	var rewards_before: int = arena.rewards
	victim.take_zone_damage(100.0, Vector2.ZERO)
	_check(victim.dead and victim.died_to_zone,
			"lethal zone tick must kill the zombie")
	_check(arena.rewards == rewards_before,
			"zone kill must pay no coins")
	_check(victim.last_attacker_id == 0,
			"zone kill must give no kill credit")

	# Boss burns too, and its zone death still reports the defeat
	# (wave progress) without the coin payout.
	var boss := _make_zombie(arena, Vector2(-900, 0), 50.0)
	boss.is_boss = true
	rewards_before = arena.rewards
	boss.take_zone_damage(100.0, Vector2.ZERO)
	_check(boss.dead and boss.died_to_zone,
			"boss must die to the zone like everyone")
	_check(arena.rewards == rewards_before,
			"boss zone kill must pay no coins")
	_check(arena.boss_defeated == 1,
			"boss zone death must still count as defeated")

	arena.queue_free()
	await process_frame

	# Real match tick: a zombie caught outside in an actual BR game
	# takes the same zone tick as the hero.
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	GameState.current_mode = "battle_royale"
	GameState.current_level = 1
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	var zombie: GameZombie = null
	for node: Node in get_nodes_in_group("enemy"):
		if node is GameZombie and not (node as GameZombie).dead:
			zombie = node as GameZombie
			break
	_check(zombie != null, "BR game should field zombies")
	if zombie != null:
		zombie.global_position = game.zone_center \
				+ Vector2(game.zone_radius + 400.0, 0.0)
		zombie.get_node("Health").set("max_health", 500.0)
		zombie.get_node("Health").set("current_health", 500.0)
		zombie.hp = 500.0
		zombie.max_hp = 500.0
		var hp_before: float = zombie.hp
		game.call("_tick_match_rules", 0.6)
		_check(zombie.hp < hp_before,
				"match zone tick must burn zombies: %f -> %f"
				% [hp_before, zombie.hp])
	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level

	print("br_zone_zombies_test failures: %d" % failures)
	quit(1 if failures > 0 else 0)
