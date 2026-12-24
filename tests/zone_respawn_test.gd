extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: BR zone centre/radii come from the map (not fixed 0,0/1200),
# zone damage ramps 2->10 HP/s instead of a flat lethal 40 HP/s, the HUD
# warns outside the zone, spawns spread on validated ground instead of
# piling onto one point, and respawn picks a safe point with a shield.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")
	_check(is_equal_approx(game_script.zone_damage_per_second(0.0), 2.0),
		"early zone damage must be forgiving")
	_check(is_equal_approx(game_script.zone_damage_per_second(0.5), 6.0),
		"mid zone damage wrong")
	_check(is_equal_approx(game_script.zone_damage_per_second(1.0), 10.0),
		"final zone damage wrong")
	_check(is_equal_approx(game_script.zone_damage_per_second(99.0), 10.0),
		"zone damage must clamp")

	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	await physics_frame

	# Island bounds are 3950x2600 centred near (-25, 75).
	_check(game.zone_center.distance_to(Vector2(-25, 75)) < 60.0,
		"zone centre must come from map bounds, got %s" % game.zone_center)
	_check(game.zone_start_radius >= 1200.0 and game.zone_start_radius <= 1400.0,
		"island start radius wrong: %f" % game.zone_start_radius)
	_check(game.zone_target_radius <= 260.0, "target radius too big")

	var player: GamePlayer = null
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePlayer:
			player = node as GamePlayer
	_check(player != null, "local player did not spawn")
	if player == null:
		_cleanup(game, previous_mode, previous_level)
		return

	# Classic spawn is a random safe place on the map (owner
	# 2026-12-24), not always the spawn clearing: repeated picks land
	# far apart, on clear ground, away from the map zombies.
	var spawn_base := Vector2(0, 11)
	_check(bool(game.call("_is_spawn_area_clear", player.global_position)),
		"classic spawn is not on clear ground: %s" % player.global_position)
	seed(20261224)
	var classic_spawns: Array[Vector2] = []
	for i: int in range(12):
		var pick: Vector2 = game.call("_spawn_position", 0)
		classic_spawns.append(pick)
		_check(bool(game.call("_is_spawn_area_clear", pick)),
			"random classic spawn not clear: %s" % pick)
		_check(float(game.call("_nearest_threat_distance", pick, player)) >= 260.0,
			"random classic spawn too close to a zombie: %s" % pick)
	var max_spread: float = 0.0
	for a: Vector2 in classic_spawns:
		for b: Vector2 in classic_spawns:
			max_spread = maxf(max_spread, a.distance_to(b))
	_check(max_spread > 800.0,
		"classic spawns do not spread over the map, spread %f" % max_spread)

	# BR spawn: on a ring well away from the centre, inside the zone, clear.
	NetworkManager.game_mode = "battle_royale"
	# A real BR match starts its countdown at 210; classic endless
	# leaves match_time_left at 0, which would end this flipped match.
	game.match_time_left = 210.0
	var br_spawn: Vector2 = game.call("_spawn_position", 777)
	_check(br_spawn.distance_to(game.zone_center) > 250.0,
		"BR spawn too close to centre: %s" % br_spawn)
	_check(br_spawn.distance_to(game.zone_center) < game.zone_start_radius - 50.0,
		"BR spawn outside starting zone")
	_check(bool(game.call("_is_spawn_point_clear", br_spawn)),
		"BR spawn is not on clear ground: %s" % br_spawn)

	# HUD warns while outside the zone and hides back inside.
	var hud: Node = game.get_node("HUD")
	hud.set("player", player)
	player.global_position = game.zone_center + Vector2(game.zone_radius + 300.0, 0)
	await process_frame
	await process_frame
	_check(bool(hud.call("is_zone_warning_active")),
		"zone warning must show outside the zone")
	player.global_position = game.zone_center
	await process_frame
	_check(not bool(hud.call("is_zone_warning_active")),
		"zone warning must hide inside the zone")

	# Zone ticks: 1 HP early (2 HP/s), 5 HP in the final circle (10 HP/s).
	player.hp = 100.0
	player.health.set("current_health", 100.0)
	player.set("_shield_timer", 0.0)
	player.set("_invuln_timer", 0.0)
	player.global_position = game.zone_center + Vector2(2000.0, 0)
	game.match_elapsed = 20.0
	game.match_time_left = 200.0
	game.set("_zone_damage_timer", 0.49)
	game.call("_tick_match_rules", 0.02)
	_check(is_equal_approx(player.hp, 99.0),
		"early zone tick must deal 1 HP, hp=%f" % player.hp)
	player.set("_invuln_timer", 0.0)
	game.match_elapsed = 205.0
	game.set("_zone_damage_timer", 0.49)
	game.call("_tick_match_rules", 0.02)
	_check(is_equal_approx(player.hp, 94.0),
		"final zone tick must deal 5 HP, hp=%f" % player.hp)
	_check(is_equal_approx(game.zone_radius, game.zone_target_radius),
		"zone must end at target radius")

	# Safe respawn avoids a zombie camping the spawn point, and the
	# respawned hero is shielded.
	NetworkManager.game_mode = "classic"
	var camper: GameZombie = null
	for node: Node in get_nodes_in_group("enemy"):
		if node is GameZombie and game.is_ancestor_of(node):
			camper = node as GameZombie
			break
	_check(camper != null, "no map zombie for respawn test")
	if camper != null:
		camper.global_position = spawn_base
		var safe: Vector2 = game.call("get_safe_respawn_position", player)
		_check(safe.distance_to(spawn_base) > 120.0,
			"safe respawn too close to camping zombie: %s" % safe)
		_check(bool(game.call("_is_spawn_point_clear", safe)),
			"safe respawn is not on clear ground")
		player.restore_respawn_state(safe)
		_check(player.global_position == safe, "respawn must use the safe point")
		_check(player.is_shielded(), "respawn must grant a shield")
		var hp_before: float = player.hp
		_check(not player.take_damage(50.0, safe + Vector2(40, 0), 0.0),
			"respawn shield must block damage")
		_check(player.hp == hp_before, "shielded respawn lost HP")

	# City is huge now (144x68 tiles): zone centre is the map centre
	# and the start radius is wide but capped, not linear in map size.
	game.set_process(false)
	game.set_physics_process(false)
	hud.set_process(false)
	game.set("_portal_pairs", {})
	game.call("load_map", load("res://scenes/maps/City.tscn"))
	await process_frame
	await process_frame
	game.call("_configure_zone_for_map")
	_check(game.zone_center.distance_to(Vector2.ZERO) < 60.0,
		"city zone centre wrong: %s" % game.zone_center)
	_check(game.zone_start_radius > 2000.0 and game.zone_start_radius <= 2200.0,
		"city start radius must be wide but capped: %f" % game.zone_start_radius)

	# Random Classic spawns are safe on every classic map, not just
	# Island: City streets and Desert ruins included.
	NetworkManager.game_mode = "classic"
	seed(777)
	for i: int in range(8):
		var city_pick: Vector2 = game.call("_spawn_position", 0)
		_check(bool(game.call("_is_spawn_area_clear", city_pick)),
			"city random spawn not clear: %s" % city_pick)
	game.call("load_map", load("res://scenes/maps/Desert.tscn"))
	await process_frame
	await process_frame
	game.call("_configure_zone_for_map")
	seed(888)
	for i: int in range(8):
		var desert_pick: Vector2 = game.call("_spawn_position", 0)
		_check(bool(game.call("_is_spawn_area_clear", desert_pick)),
			"desert random spawn not clear: %s" % desert_pick)

	_cleanup(game, previous_mode, previous_level)


func _cleanup(game: Node, previous_mode: String, previous_level: int) -> void:
	# The final-circle tick above crosses the BR event-perk zone
	# milestone: single-player cards pause the tree, and that pause
	# must not leak into the next test.
	if is_instance_valid(game):
		game.get_tree().paused = false
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	NetworkManager.game_mode = previous_mode
	if is_instance_valid(game):
		game.queue_free()
	print("zone_respawn_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
