extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: zombies must pay coins (the HUD counter was always 0),
# coins magnet-fly to the player and collect, and match coins bank into
# the persistent GameState balance instead of vanishing.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd")

	# Reward grows with the wave and stays in a sane band.
	_check(game_script.zombie_coin_reward(1, 0) == 4, "wave 1 min reward wrong")
	_check(game_script.zombie_coin_reward(1, 2) == 6, "wave 1 max reward wrong")
	_check(game_script.zombie_coin_reward(5, 1) > game_script.zombie_coin_reward(1, 1),
			"later waves must pay more")
	_check(game_script.zombie_coin_reward(0, 99) == 6, "reward inputs must clamp")

	# Split: at most three coins, parts sum to the total, none empty.
	for total: int in [1, 2, 3, 4, 5, 6, 11]:
		var parts: Array = game_script.split_coin_reward(total)
		var sum: int = 0
		for part: int in parts:
			sum += part
			_check(part > 0, "coin part must be positive")
		_check(sum == total, "coin parts %s must sum to %d" % [str(parts), total])
		_check(parts.size() <= 3, "too many coin pickups for %d" % total)
	_check(game_script.split_coin_reward(0).is_empty(), "zero reward drops nothing")

	# Arena with a recording stand-in for the game scene.
	var arena_script := GDScript.new()
	arena_script.source_code = "extends Node2D\nvar drops: Array = []\n" \
			+ "func drop_zombie_coins(at: Vector2, bonus: int = 0) -> void:\n\tdrops.append(at)\n"
	_check(arena_script.reload() == OK, "arena stub failed to compile")
	var arena: Node2D = arena_script.new()
	root.add_child(arena)
	current_scene = arena

	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	# Unique far-away arena: earlier tests leave players in the tree.
	player.global_position = Vector2(5000, 5000)
	await process_frame
	_check(player.coins == 0, "player must start the match with 0 coins")

	# A coin inside magnet radius flies to the player and collects.
	var coin: GamePickup = load("res://scenes/objects/Pickup.tscn").instantiate() as GamePickup
	coin.item_id = "coin"
	coin.amount = 3
	coin.global_position = Vector2(5120, 5000)
	arena.add_child(coin)
	var waited: float = 0.0
	while player.coins == 0 and waited < 2.0:
		await physics_frame
		waited += 1.0 / 60.0
	_check(player.coins == 3, "magnet coin did not collect (coins=%d)" % player.coins)

	# A coin far away stays put instead of crossing the map.
	var far_coin: GamePickup = load("res://scenes/objects/Pickup.tscn").instantiate() as GamePickup
	far_coin.item_id = "coin"
	far_coin.amount = 2
	far_coin.global_position = Vector2(5000, 5600)
	arena.add_child(far_coin)
	for i: int in 30:
		await physics_frame
	_check(is_instance_valid(far_coin) and far_coin.global_position == Vector2(5000, 5600),
			"far coin must not magnet across the map")
	_check(player.coins == 3, "far coin must not collect remotely")

	# Killing a zombie asks the game to drop its coins at the body.
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.global_position = Vector2(5900, 5900)
	arena.add_child(zombie)
	await process_frame
	zombie.take_damage(999.0, Vector2(5800, 5900))
	_check(arena.drops.size() == 1, "zombie death did not drop coins")
	if arena.drops.size() == 1:
		_check((arena.drops[0] as Vector2).distance_to(Vector2(5900, 5900)) < 1.0,
				"coins must drop at the zombie body")

	# Banking adds to the persistent balance (restored right after).
	var balance_before: int = GameState.coins
	_check(GameState.add_coins(7), "add_coins failed")
	_check(GameState.coins == balance_before + 7, "add_coins did not bank")
	GameState.coins = balance_before
	GameState._save_progress()

	arena.queue_free()
	print("coin_economy_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
