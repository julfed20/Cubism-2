extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: unstable portals event (roadmap layer 2, third random
# match event). Waves 8/17/26... portals stay open the whole event
# but exits scramble the hero to safe ground near the exit end.

class Arena extends "res://scripts/game.gd":
	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func _physics_process(_delta: float) -> void:
		pass

	func advance_portals(delta: float) -> void:
		super._physics_process(delta)

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _child(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	return node


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Cadence: classic 8/17/26/35, never BR, never sharing a wave
	# with boss, caravan or eclipse.
	_check(not game_script.wave_has_unstable_portals(7, false),
			"unstable portals must not start on wave 7")
	_check(game_script.wave_has_unstable_portals(8, false),
			"wave 8 should crackle")
	_check(game_script.wave_has_unstable_portals(17, false),
			"wave 17 should crackle")
	_check(game_script.wave_has_unstable_portals(26, false),
			"wave 26 should crackle")
	_check(not game_script.wave_has_unstable_portals(8, true),
			"BR waves must not scramble portals")
	for wave: int in range(1, 91):
		if not game_script.wave_has_unstable_portals(wave, false):
			continue
		_check(not game_script.wave_has_boss(wave, false),
				"unstable portals share boss wave %d" % wave)
		_check(not game_script.wave_has_caravan(wave, false),
				"unstable portals share caravan wave %d" % wave)
		_check(not game_script.wave_has_eclipse(wave, false),
				"unstable portals share eclipse wave %d" % wave)

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Порталы нестабильны!"),
			"Russian unstable-portals text missing")
	_check(language_source.contains("Порталлар туруктаах буолбатах!"),
			"SAH unstable-portals text missing")
	_check(ResourceLoader.exists("res://sounds/portal_unstable.wav"),
			"unstable portal sound missing")

	# Whole event on an arena with a real pair + hero.
	GameState.current_level = 1
	var arena: Arena = Arena.new()
	var container: Node = _child(arena, Node2D.new(), "MapContainer")
	var navigation: Node = _child(container, NavigationRegion2D.new(),
			"NavigationRegion2D")
	_child(navigation, Node2D.new(), "MapRoot")
	_child(container, Node2D.new(), "Entities")
	for spawner_name: String in ["PlayerSpawner", "BulletSpawner",
			"PickupSpawner", "ChestSpawner", "CrystalSpawner"]:
		_child(arena, MultiplayerSpawner.new(), spawner_name)
	_child(arena, AudioStreamPlayer.new(), "MatchMusic")
	root.add_child(arena)
	current_scene = arena
	var pair: PortalPair = load("res://scenes/objects/PortalPair.tscn") \
			.instantiate() as PortalPair
	arena.map_root.add_child(pair)
	NetworkManager.game_mode = "classic"
	arena._configure_portals()
	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	player.peer_id = "1"
	arena.entities.add_child(player)
	player.set_process(false)
	player.set_physics_process(false)
	var a: Vector2 = pair.to_global(pair.point_a)
	var b: Vector2 = pair.to_global(pair.point_b)

	# Closed phase: no teleport until the event forces it open.
	player.global_position = a + Vector2(300, 0)
	arena.advance_portals(0.1)
	_check(not pair.is_open, "portals should start closed")
	arena.wave_number = 8
	arena._start_unstable_portals()
	_check(arena.unstable_portals_time_left > 44.0,
			"unstable timer did not start")
	_check(pair.is_open and pair.unstable,
			"event must force portals open")
	_check(str(arena.match_status).begins_with("Unstable portals!"),
			"unstable status not announced")
	# Double start is a no-op.
	arena.unstable_portals_time_left = 5.0
	arena._start_unstable_portals()
	_check(is_equal_approx(arena.unstable_portals_time_left, 5.0),
			"unstable event restarted while active")
	arena.unstable_portals_time_left = 45.0

	# Scrambled exit: lands in the ring around the exit end,
	# never exactly on it, revision still advances.
	player.global_position = a
	arena.advance_portals(0.0)
	var thrown: float = player.global_position.distance_to(b)
	_check(thrown >= game_script.UNSTABLE_EXIT_MIN - 1.0
			and thrown <= game_script.UNSTABLE_EXIT_MAX + 1.0,
			"scrambled exit must land in the ring, got %.0f" % thrown)
	_check(player.movement_revision == 1,
			"scrambled transfer must advance movement revision")

	# Sudden Guest secret: kills inside the short window after a
	# portal exit count; late kills do not; six in one event find
	# it. Threshold edges first.
	_check(not game_script.portal_secret_reached(5),
			"5 post-exit kills must not reach the secret")
	_check(game_script.portal_secret_reached(6),
			"6 post-exit kills must reach the Sudden Guest secret")
	GameState.secrets_found.erase("sudden_guest")
	_check(arena._portal_exit_window_left > 0.0,
			"portal exit must arm the Sudden Guest window")
	for i: int in range(5):
		arena.on_zombie_killed(1, player.global_position, false, false)
	_check(arena._portal_secret_kills == 5,
			"post-exit kills must count toward the secret")
	_check(not GameState.secret_found("sudden_guest"),
			"secret found before the sixth post-exit kill")
	arena._tick_unstable_portals(game_script.PORTAL_SECRET_WINDOW + 0.5)
	_check(is_equal_approx(arena._portal_exit_window_left, 0.0),
			"Sudden Guest window must close on time")
	arena.on_zombie_killed(1, player.global_position, false, false)
	_check(arena._portal_secret_kills == 5,
			"kills after the window must not count")
	# Next exit re-arms (arming itself verified above via the real
	# scrambled exit); the sixth counted kill finds the secret.
	arena._portal_exit_window_left = game_script.PORTAL_SECRET_WINDOW
	arena.on_zombie_killed(1, player.global_position, false, false)
	_check(GameState.secret_found("sudden_guest"),
			"sixth post-exit kill must find the Sudden Guest secret")
	GameState.secrets_found.erase("sudden_guest")
	var game_source: String = FileAccess.get_file_as_string(
			"res://scripts/game.gd")
	_check(game_source.contains("\"secret_sudden_guest\""),
			"secret_sudden_guest analytics event missing")

	# Timer end: flag clears, normal cadence resumes open.
	arena._tick_unstable_portals(100.0)
	_check(is_equal_approx(arena.unstable_portals_time_left, 0.0),
			"unstable event did not end on timer")
	_check(not pair.unstable, "pair still unstable after the event")
	_check(str(arena.match_status) == "Portals are stable again!",
			"stable-again status missing")

	# Normal exit again: exact other end, no scramble.
	player.global_position = a + Vector2(300, 0)
	arena.advance_portals(0.0)
	player.global_position = a
	arena.advance_portals(0.0)
	_check(player.global_position == b,
			"stable portal must land exactly on the exit")

	# A fresh event resets the Sudden Guest counter.
	arena._start_unstable_portals()
	_check(arena._portal_secret_kills == 0
			and is_equal_approx(arena._portal_exit_window_left, 0.0),
			"new unstable event must reset the secret counter")

	arena.queue_free()
	await process_frame
	print("unstable_portals_test failures: ", failures)
	quit(0 if failures == 0 else 1)
