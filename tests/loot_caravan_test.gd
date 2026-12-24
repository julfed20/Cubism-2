extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: loot caravan (roadmap layer 2, first random match event).
# A golden zombie flees the hero dropping coins; catch it for a burst,
# ignore it and it escapes -- and it never blocks the wave quota.

var failures: int = 0


class StubGame:
	extends Node2D
	var zone_center: Vector2 = Vector2.ZERO
	var coins_dropped: int = 0
	var caught: int = 0
	var escaped: int = 0
	var last_bonus: int = -1

	func drop_zombie_rewards(_at: Vector2, bonus: int = 0,
			_is_boss: bool = false) -> void:
		last_bonus = bonus

	func drop_caravan_coin(_at: Vector2) -> void:
		coins_dropped += 1

	func on_caravan_caught(_at: Vector2) -> void:
		caught += 1

	func on_caravan_escaped() -> void:
		escaped += 1


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _make_caravan(arena: Node2D, at: Vector2, speed: float) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.is_caravan = true
	zombie.hunts_always = true
	zombie.attack_damage = 0.0
	zombie.speed = speed
	zombie.get_node("Health").set("max_health", 200.0)
	zombie.get_node("Health").set("current_health", 200.0)
	zombie.global_position = at
	arena.add_child(zombie)
	return zombie


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Cadence: classic 4/7/13/16, never a boss wave; BR wave 2 only.
	_check(not game_script.wave_has_caravan(1, false),
			"caravan must not appear on wave 1")
	_check(not game_script.wave_has_caravan(3, false),
			"caravan must not appear before wave 4")
	_check(game_script.wave_has_caravan(4, false),
			"wave 4 should field the caravan")
	_check(game_script.wave_has_caravan(7, false),
			"wave 7 should field the caravan")
	_check(not game_script.wave_has_caravan(10, false),
			"caravan must not share the boss wave 10")
	_check(game_script.wave_has_caravan(13, false),
			"wave 13 should field the caravan")
	_check(game_script.wave_has_caravan(2, true),
			"BR wave 2 should field the caravan")
	_check(not game_script.wave_has_caravan(1, true),
			"BR caravan only in wave 2")
	_check(not game_script.wave_has_caravan(3, true),
			"BR caravan must not join the final wave")
	_check(is_equal_approx(game_script.caravan_hp(100.0), 180.0),
			"caravan hp must be x1.8")
	_check(game_script.caravan_speed(4) < 200.0
			and game_script.caravan_speed(30) <= 172.0,
			"caravan must stay slower than the hero")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Караван с добычей"),
			"Russian caravan text missing")
	_check(language_source.contains("Баай караван"),
			"SAH caravan text missing")
	_check(ResourceLoader.exists("res://sprites/zombie/loot_sack.png"),
			"loot sack sprite missing")
	_check(ResourceLoader.exists("res://sounds/caravan_jingle.wav"),
			"caravan jingle missing")
	var analytics_source: String = FileAccess.get_file_as_string(
			"res://autoloads/Analytics.gd")
	_check(analytics_source.contains("\"match_event\""),
			"match_event analytics event not whitelisted")

	# Flee heading: away from the hero, bent toward the centre.
	var heading: Vector2 = GameZombie.caravan_flee_direction(
			Vector2(500, 0), Vector2.ZERO, Vector2.ZERO)
	_check(heading.x > 0.5 and heading.length() > 0.99,
			"caravan must flee away from the hero")
	var cornered: Vector2 = GameZombie.caravan_flee_direction(
			Vector2(2000, 0), Vector2(1900, 0), Vector2.ZERO)
	_check(cornered.x < heading.x,
			"centre pull must bend the flee heading at the border")

	var arena := StubGame.new()
	arena.zone_center = Vector2(30000, 30000)
	root.add_child(arena)
	current_scene = arena

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame
	player.global_position = Vector2(30000, 30000)

	var caravan: GameZombie = _make_caravan(arena,
			player.global_position + Vector2(300, 0), 160.0)
	await process_frame
	_check(caravan.modulate.is_equal_approx(GameZombie.CARAVAN_TINT),
			"caravan is not tinted gold")
	_check(caravan.get_node_or_null("CaravanMark") != null,
			"caravan gold ring mark missing")
	_check(caravan.get_node_or_null("LootSack") != null,
			"loot sack sprite missing on the caravan")

	# It runs away from the hero and never bites, even point blank.
	var start_x: float = caravan.global_position.x
	for i: int in 40:
		await physics_frame
	_check(caravan.global_position.x > start_x + 40.0,
			"caravan did not flee from the hero")
	var hero_hp: float = player.hp
	caravan.global_position = player.global_position + Vector2(40, 0)
	for i: int in 50:
		await physics_frame
	_check(is_equal_approx(player.hp, hero_hp),
			"caravan must never attack the hero")

	# Coin trail + escape clock (host tick, driven directly).
	caravan.set("_caravan_coin_timer", 0.01)
	_check(not caravan._tick_caravan(0.1),
			"caravan escaped before its timer")
	_check(arena.coins_dropped >= 1, "caravan dropped no trail coin")
	caravan.set("_caravan_timer", 0.05)
	_check(caravan._tick_caravan(0.1),
			"caravan did not escape when its timer ran out")
	_check(arena.escaped == 1, "escape was not reported to the game")
	_check(caravan.is_queued_for_deletion(),
			"escaped caravan was not despawned")
	await process_frame

	# Caught: death pays the 60-coin bonus and reports the catch.
	var caught_caravan: GameZombie = _make_caravan(arena,
			player.global_position + Vector2(500, 0), 0.0)
	await process_frame
	caught_caravan.take_damage(999.0, player.global_position, 100.0)
	_check(arena.last_bonus == 60,
			"caught caravan must pay the 60 coin bonus")
	_check(arena.caught == 1, "catch was not reported to the game")

	# The wave quota must not count the caravan (source guard: the
	# remaining-enemies and defeat-counter scans exclude it).
	var game_source: String = FileAccess.get_file_as_string(
			"res://scripts/game.gd")
	_check(game_source.count("not (node as GameZombie).is_caravan") >= 2,
			"caravan must be excluded from wave quota scans")

	quit(0 if failures == 0 else 1)
