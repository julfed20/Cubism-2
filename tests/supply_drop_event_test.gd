extends SceneTree
# Regression: supply-drop event (roadmap layer 2, fifth random
# match event). Waves 11/29/38... a parachute crate falls near the
# action; reach it after landing for coins + medkit + ammo, or its
# timer runs out and it is gone.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	_check(game_script.wave_has_supply_drop(11, false),
			"wave 11 should drop supplies")
	_check(game_script.wave_has_supply_drop(29, false),
			"wave 29 should drop supplies")
	_check(game_script.wave_has_supply_drop(38, false),
			"wave 38 should drop supplies")
	_check(not game_script.wave_has_supply_drop(20, false),
			"supply drop must not share boss wave 20")
	_check(not game_script.wave_has_supply_drop(11, true),
			"BR waves must not drop supplies")
	for wave: int in range(1, 91):
		_check(not (game_script.wave_has_supply_drop(wave, false)
				and game_script.wave_has_caravan(wave, false)),
				"supply drop and caravan share wave %d" % wave)
		_check(not (game_script.wave_has_supply_drop(wave, false)
				and game_script.wave_has_eclipse(wave, false)),
				"supply drop and eclipse share wave %d" % wave)
		_check(not (game_script.wave_has_supply_drop(wave, false)
				and game_script.wave_has_unstable_portals(wave, false)),
				"supply drop and portals share wave %d" % wave)
		_check(not (game_script.wave_has_supply_drop(wave, false)
				and game_script.wave_has_storm(wave, false)),
				"supply drop and storm share wave %d" % wave)
	_check(game_script.supply_drop_coins(11) == 62,
			"wave 11 crate should pay 62 coins")
	_check(game_script.supply_drop_coins(38) > game_script.supply_drop_coins(11),
			"later crates should pay more")

	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Сброс припасов!"),
			"Russian supply-drop text missing")
	_check(language_source.contains("Припаас түһэрии!"),
			"SAH supply-drop text missing")

	GameState.current_mode = "classic"
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await create_timer(1.5).timeout
	var entities: Node = game.get_node("MapContainer/Entities")
	var player: GamePlayer = null
	for node: Node in entities.get_children():
		if node is GamePlayer:
			player = node as GamePlayer
			break
	_check(player != null, "no hero in the supply-drop scene")
	if player == null:
		print("supply_drop_event_test failures: ", failures)
		quit(1 if failures > 0 else 0)
		return
	game.set("wave_number", 11)
	game.call("_start_supply_drop")
	var crate: Node = game.get("_supply_drop")
	_check(crate != null, "supply crate did not spawn")
	_check(str(game.get("match_status")).begins_with("Supply drop!"),
			"supply drop not announced")
	if crate != null:
		var dist: float = player.global_position.distance_to(
				(crate as Node2D).global_position)
		_check(dist >= 500.0 and dist <= 840.0,
				"crate should land a race away, got %f" % dist)
		# Not claimable mid-fall even standing under it.
		player.global_position = (crate as Node2D).global_position
		game.call("_tick_supply_drop", 0.1)
		_check(game.get("_supply_drop") != null,
				"crate claimed before landing")
		# Landed + hero on it: claim pays out pickups.
		crate.set("landed", true)
		var pickups_before: int = 0
		for node: Node in entities.get_children():
			if node is GamePickup:
				pickups_before += 1
		game.call("_tick_supply_drop", 0.1)
		_check(game.get("_supply_drop") == null,
				"landed crate was not claimed")
		_check(str(game.get("match_status")).begins_with("Supply crate opened!"),
				"claim not announced")
		await create_timer(0.3).timeout
		var pickups_after: int = 0
		var medkits: int = 0
		for node: Node in entities.get_children():
			if node is GamePickup:
				pickups_after += 1
				if (node as GamePickup).item_id == "medkit":
					medkits += 1
		_check(pickups_after > pickups_before,
				"claim spawned no loot")
		_check(medkits >= 1, "claim spawned no medkit")
	# Expiry: a fresh crate whose timer closes is gone, no loot.
	game.call("_start_supply_drop")
	var crate2: Node = game.get("_supply_drop")
	_check(crate2 != null, "second crate did not spawn")
	if crate2 != null:
		player.global_position += Vector2(3000.0, 0.0)
		crate2.set("_age", 999.0)
		game.call("_tick_supply_drop", 0.1)
		_check(game.get("_supply_drop") == null,
				"expired crate did not vanish")
		_check(str(game.get("match_status")) == "The supply crate is gone!",
				"expiry not announced")
	game.queue_free()
	await process_frame
	await process_frame
	print("supply_drop_event_test failures: ", failures)
	quit(1 if failures > 0 else 0)
