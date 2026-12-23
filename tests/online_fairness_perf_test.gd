extends SceneTree
# Regression: honest online movement + scan throttling (backlog #5
# remainder and the known request_move bug).
# request_move used to accept any client position: a modified client
# could teleport across the map or move at any speed. The host now
# gives each peer a movement budget (token bucket) that refills above
# the fastest legitimate motion (dash + bomb knockback), so honest
# play never starves while teleports/speed cheats are capped.
# Sentry target scans and noise-lure emits used to rescan the whole
# enemy group every physics frame; both now run at 10 Hz with the
# sentry tracking its cached target in between. The HUD action button
# no longer rebuilds its info Dictionary every rendered frame.

var failures: int = 0
var arena: Node2D


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _zombie(at: Vector2) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.position = at
	arena.add_child(zombie)
	zombie.set_physics_process(false)
	zombie.set_process(false)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd")

	# --- Movement budget math ---
	var burst: float = game_script.CLIENT_MOVE_BURST
	var max_speed: float = game_script.CLIENT_MOVE_MAX_SPEED
	_check(max_speed > 713.0 + 560.0,
		"budget refill must stay above dash + bomb knockback speed")
	_check(game_script.clamp_client_move(Vector2.ZERO, Vector2(50, 0), burst) == Vector2(50, 0),
		"move inside budget is accepted verbatim")
	var clamped: Vector2 = game_script.clamp_client_move(Vector2.ZERO, Vector2(7200, 0), burst)
	_check(is_equal_approx(clamped.length(), burst),
		"cross-map teleport is clamped to the burst budget")
	_check(game_script.clamp_client_move(Vector2(10, 10), Vector2(500, 10), 0.0) == Vector2(10, 10),
		"empty budget means no movement")
	_check(game_script.clamp_client_move(Vector2(10, 10), Vector2(INF, 0), burst) == Vector2(10, 10),
		"non-finite destination is rejected")
	_check(is_equal_approx(game_script.refill_client_move_credit(0.0, 10.0), burst),
		"credit refills only up to the burst cap")
	_check(is_equal_approx(game_script.refill_client_move_credit(100.0, -5.0), 100.0),
		"negative dt never drains credit")

	# Sustained cheat: 60 teleport packets/s for 2 s toward a far point
	# must travel no more than burst + refill over the whole window,
	# however many packets are sent.
	var cheat_pos: Vector2 = Vector2.ZERO
	var cheat_credit: float = burst
	for i: int in range(120):
		cheat_credit = game_script.refill_client_move_credit(cheat_credit, 1.0 / 60.0)
		var next: Vector2 = game_script.clamp_client_move(
			cheat_pos, Vector2(100000, 0), cheat_credit)
		cheat_credit -= cheat_pos.distance_to(next)
		cheat_pos = next
	_check(cheat_pos.x <= burst + max_speed * 2.0 + 1.0,
		"sustained teleport cheat is capped at the refill rate: %f" % cheat_pos.x)

	# Honest play: dash + knockback speed in 33 ms packets for 1 s is
	# never clamped, and neither is plane/parachute motion.
	var hero_pos: Vector2 = Vector2.ZERO
	var hero_credit: float = burst
	var hero_target: Vector2 = Vector2.ZERO
	var hero_clamped: bool = false
	for i: int in range(30):
		hero_target += Vector2(1273.0 / 30.0, 0)
		hero_credit = game_script.refill_client_move_credit(hero_credit, 1.0 / 30.0)
		var accepted: Vector2 = game_script.clamp_client_move(hero_pos, hero_target, hero_credit)
		if accepted != hero_target:
			hero_clamped = true
		hero_credit -= hero_pos.distance_to(accepted)
		hero_pos = accepted
	_check(not hero_clamped, "dash + knockback movement is never clamped")

	# The drop-start snap is bounded to the drop area in request_move.
	var game_source: String = FileAccess.get_file_as_string("res://scripts/game.gd")
	_check(game_source.contains("clamp_client_move(player.global_position, desired, credit)"),
		"request_move validates through the movement budget")
	_check(game_source.contains("_client_drop_snapped"),
		"BR drop snap is once per match")

	# --- Sentry scan throttling ---
	# Far from the origin: earlier tests leave their arenas (and enemy
	# group members) in the tree, and they must not join this scan.
	var base: Vector2 = Vector2(100000, 100000)
	arena = Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var far_zombie: GameZombie = _zombie(base + Vector2(100, 0))
	var sentry: GameSentryTower = load("res://scenes/objects/SentryTower.tscn").instantiate() as GameSentryTower
	sentry.position = base
	arena.add_child(sentry)
	sentry.set_physics_process(false)
	sentry._physics_process(0.016)
	_check(absf(sentry.rotation) < 0.01, "sentry aims at the scanned target")
	# A nearer zombie appears and the scanned one moves south: inside
	# the scan interval the turret keeps tracking the cached target
	# instead of rescanning the enemy group.
	far_zombie.global_position = base + Vector2(0, 100)
	var near_zombie: GameZombie = _zombie(base + Vector2(50, 0))
	for i: int in range(5):
		sentry._physics_process(0.016)
	_check(absf(sentry.rotation - PI / 2.0) < 0.01,
		"sentry tracks cached target between scans, rotation %f" % sentry.rotation)
	# After the interval the next scan picks the nearer zombie.
	sentry._physics_process(0.05)
	_check(absf(sentry.rotation) < 0.01,
		"sentry rescans after the interval and picks the nearer zombie")
	# Cached target dies: no aim, no crash, next scan finds the other.
	near_zombie.dead = true
	sentry._physics_process(0.016)
	_check(absf(sentry.rotation - PI / 2.0) < 0.01 or absf(sentry.rotation) < 0.01,
		"sentry survives cached target death")

	# --- Noise lure emit throttling ---
	var lure: NoiseLure = load("res://scenes/objects/NoiseLure.tscn").instantiate() as NoiseLure
	lure.position = base + Vector2(1000, 1000)
	arena.add_child(lure)
	lure.set_physics_process(false)
	var late_zombie: GameZombie = _zombie(base + Vector2(1100, 1000))
	_check(late_zombie._find_noise_lure() == null,
		"zombie arriving after activation does not hear the lure instantly")
	lure._physics_process(0.05)
	_check(late_zombie._find_noise_lure() == null,
		"lure does not rescan before the emit interval")
	lure._physics_process(0.06)
	_check(late_zombie._find_noise_lure() == lure,
		"lure emits again after the interval")

	# --- HUD action button throttling (source guard; behaviour is
	# covered by hud_pause / inventory_action tests) ---
	var hud_source: String = FileAccess.get_file_as_string("res://scripts/hud.gd")
	_check(hud_source.contains("ACTION_BUTTON_INTERVAL"),
		"HUD action button refresh is throttled")
	_check(hud_source.contains("_update_action_button(true)"),
		"HUD action button still refreshes immediately on inventory/health change")

	arena.queue_free()
	await process_frame
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	print("Online fairness/perf regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
