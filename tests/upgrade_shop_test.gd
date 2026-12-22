extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: banked coins must be spendable (they had no sink) on
# permanent upgrades that actually change hero stats, persist, cap at
# level 5, and never charge when the player cannot afford them.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	# Save the real balance/levels; the test spends and must restore.
	var saved_coins: int = GameState.coins
	var saved_levels: Dictionary = GameState.get_upgrade_levels()

	GameState.upgrades = {"vitality": 0, "power": 0, "speed": 0}
	GameState.coins = 30
	_check(GameState.upgrade_cost("vitality") == 50, "vitality level 1 must cost 50")
	_check(not GameState.buy_upgrade("vitality"), "cannot buy with 30 coins")
	_check(GameState.coins == 30 and GameState.get_upgrade_level("vitality") == 0,
			"failed buy must not charge or level up")
	_check(not GameState.buy_upgrade("nope"), "unknown upgrade must fail")
	_check(GameState.upgrade_cost("nope") == -1, "unknown upgrade cost must be -1")

	GameState.coins = 1000
	_check(GameState.buy_upgrade("vitality"), "buy vitality 1")
	_check(GameState.coins == 950, "vitality 1 charges 50, got %d" % GameState.coins)
	_check(GameState.upgrade_cost("vitality") == 100, "vitality level 2 must cost 100")
	for i: int in range(4):
		_check(GameState.buy_upgrade("vitality"), "buy vitality level %d" % (i + 2))
	_check(GameState.get_upgrade_level("vitality") == 5, "vitality caps at 5")
	_check(GameState.upgrade_cost("vitality") == -1, "maxed upgrade has no cost")
	var coins_at_max: int = GameState.coins
	_check(not GameState.buy_upgrade("vitality"), "maxed upgrade cannot be bought")
	_check(GameState.coins == coins_at_max, "maxed buy must not charge")

	# Persistence: levels survive a settings reload.
	GameState.upgrades = {"vitality": 0, "power": 0, "speed": 0}
	GameState.load_settings()
	_check(GameState.get_upgrade_level("vitality") == 5, "levels must persist in settings.cfg")

	# Hero stats: vitality/power/speed apply, clamp, and are idempotent.
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate()
	root.add_child(player)
	await process_frame
	var base_speed: float = player.speed
	player.apply_upgrades({"vitality": 3, "power": 2, "speed": 4})
	_check(is_equal_approx(player.max_hp, 130.0), "vitality 3 -> 130 max HP, got %f" % player.max_hp)
	_check(is_equal_approx(player.hp, 130.0), "full HP grows with the max")
	_check(is_equal_approx(player.damage_multiplier, 1.10), "power 2 -> x1.10 damage")
	_check(is_equal_approx(player.speed, base_speed * 1.12), "speed 4 -> +12%% move speed")
	player.apply_upgrades({"vitality": 3, "power": 2, "speed": 4})
	_check(is_equal_approx(player.max_hp, 130.0) and is_equal_approx(player.speed, base_speed * 1.12),
			"apply_upgrades must be idempotent (online sync reapplies)")
	player.apply_upgrades({"vitality": 99, "power": -3, "speed": 0})
	_check(is_equal_approx(player.max_hp, 150.0), "reported levels clamp to 5")
	_check(is_equal_approx(player.damage_multiplier, 1.0), "negative levels clamp to 0")
	player.queue_free()
	await process_frame

	# Shop screen builds one card per upgrade; menu links to it.
	var shop: Node = load("res://scenes/Shop.tscn").instantiate()
	root.add_child(shop)
	await process_frame
	_check(shop.get_node("%Cards").get_child_count() == 3, "shop must show 3 upgrade cards")
	shop.queue_free()
	var menu: Node = load("res://scenes/MainMenu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	_check(menu.get_node_or_null("Center/Buttons/Shop") != null, "main menu needs a Shop button")
	menu.queue_free()
	await process_frame

	# Restore the player's real progress.
	GameState.coins = saved_coins
	GameState.upgrades = saved_levels
	GameState._save_progress()
	print("upgrade_shop_test failures: %d" % failures)
	quit(1 if failures > 0 else 0)
