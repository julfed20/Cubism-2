extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: daily challenge (roadmap layer 3) -- date-seeded mutator
# rotation, best-wave record today/ever, daily contract progress and
# one-time claim, mutator math on the hero, and no leak into normal
# or online matches.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _daily_contract() -> Dictionary:
	for contract: Dictionary in GameState.get_contracts():
		if str(contract["id"]) == "daily_challenge":
			return contract
	return {}


func _run() -> void:
	# Snapshot everything this test mutates; restore at the end so
	# the shared test profile keeps the player's real progress.
	var saved_coins: int = GameState.coins
	var saved_contracts: Array[Dictionary] = GameState.contracts.duplicate(true)
	var saved_reset: int = GameState.contracts_last_reset_date
	var saved_best_today: int = GameState.daily_best_wave_today
	var saved_best_ever: int = GameState.daily_best_wave_ever
	var saved_record_date: int = GameState.daily_record_date
	var saved_streak: int = GameState.daily_streak
	var saved_streak_last: int = GameState.daily_streak_last_date
	var saved_streak_best: int = GameState.daily_streak_best
	var saved_mode: String = GameState.current_mode
	var saved_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.clear_daily_challenge()

	# Date seed: same day -> same mutator, consecutive days rotate
	# through the whole pool without repeating.
	var seen: Dictionary = {}
	for day: int in range(0, GameState.DAILY_MUTATORS.size()):
		var mutator: Dictionary = GameState.daily_mutator_for_day(day)
		seen[str(mutator["id"])] = true
		_check(int(mutator["target_wave"]) >= 5,
				"daily target wave too low for %s" % mutator["id"])
		_check(int(mutator["reward"]) >= 100,
				"daily reward too low for %s" % mutator["id"])
	_check(seen.size() == GameState.DAILY_MUTATORS.size(),
			"mutator rotation must cover the whole pool")
	_check(GameState.daily_mutator_for_unix(86400 * 10 + 3600)["id"]
			== GameState.daily_mutator_for_day(10)["id"],
			"unix seed must land on the same UTC day")
	_check(GameState.daily_mutator_for_day(0)["id"]
			!= GameState.daily_mutator_for_day(1)["id"],
			"consecutive days must not repeat the mutator")

	# The daily contract rides the contracts list with today's
	# target/reward.
	var today: Dictionary = GameState.daily_mutator_today()
	var contract: Dictionary = _daily_contract()
	_check(not contract.is_empty(), "daily_challenge contract missing")
	_check(int(contract.get("target", 0)) == int(today["target_wave"]),
			"daily contract target must come from today's mutator")
	_check(int(contract.get("reward", 0)) == int(today["reward"]),
			"daily contract reward must come from today's mutator")

	# Streak math (pure): same day keeps, yesterday grows, gap or
	# first ever run restarts at 1.
	var period: int = GameState.CONTRACT_PERIOD_SECONDS
	var today_start: int = int(Time.get_unix_time_from_system())
	today_start -= today_start % period
	_check(GameState.daily_streak_after(today_start, 4, today_start, period) == 4,
			"second run the same day must not grow the streak")
	_check(GameState.daily_streak_after(
			today_start - period, 4, today_start, period) == 5,
			"playing the next day must grow the streak")
	_check(GameState.daily_streak_after(
			today_start - 2 * period, 4, today_start, period) == 1,
			"a missed day must restart the streak")
	_check(GameState.daily_streak_after(0, 0, today_start, period) == 1,
			"first ever daily run must start the streak at 1")
	# A dead streak (last played before yesterday) displays as 0
	# even though the saved counter still holds the old series.
	GameState.daily_streak = 6
	GameState.daily_streak_last_date = today_start - 2 * period
	_check(GameState.daily_streak_current() == 0,
			"streak older than yesterday must display as dead")
	GameState.daily_streak_last_date = today_start - period
	_check(GameState.daily_streak_current() == 6,
			"yesterday's streak is still alive today")
	GameState.daily_streak = 0
	GameState.daily_streak_last_date = 0
	GameState.daily_streak_best = 0

	# Recording without an armed challenge is a no-op (normal match).
	GameState.daily_best_wave_today = 0
	GameState.daily_best_wave_ever = 0
	_check(not GameState.record_daily_run(9),
			"unarmed record_daily_run must not set a record")
	_check(GameState.daily_best_wave_ever == 0,
			"unarmed record_daily_run must not move the record")

	# Arm and record: best today/ever, contract progress capped at
	# target, claim pays exactly once.
	var armed: Dictionary = GameState.start_daily_challenge()
	_check(GameState.daily_active_mutator == str(today["id"]),
			"start_daily_challenge must arm today's mutator")
	_check(GameState.current_mode == "classic" and GameState.current_level == 1,
			"daily run must pin classic Island")
	_check(str(armed["id"]) == str(today["id"]), "armed mutator mismatch")
	# Start from a clean daily contract for a deterministic claim.
	for entry: Dictionary in GameState.contracts:
		if str(entry["id"]) == "daily_challenge":
			entry["progress"] = 0
			entry["claimed"] = false
	_check(GameState.record_daily_run(3), "first daily run must be a record")
	_check(GameState.daily_best_wave_today == 3
			and GameState.daily_best_wave_ever == 3,
			"best wave today/ever must track the run")
	_check(GameState.daily_streak == 1 and GameState.daily_streak_best == 1
			and GameState.daily_streak_current() == 1,
			"first recorded run must start the streak")
	_check(int(_daily_contract()["progress"]) == mini(3, int(today["target_wave"])),
			"daily contract progress must follow the best wave")
	_check(not GameState.record_daily_run(2),
			"a worse run must not claim a new record")
	_check(GameState.daily_streak == 1,
			"second run the same day must not grow the streak")
	_check(GameState.daily_best_wave_today == 3,
			"a worse run must not lower today's best")
	GameState.record_daily_run(int(today["target_wave"]) + 4)
	_check(int(_daily_contract()["progress"]) == int(today["target_wave"]),
			"daily contract progress must cap at the target")
	var coins_before: int = GameState.coins
	_check(GameState.claim_contract_reward("daily_challenge"),
			"completed daily contract must claim")
	_check(GameState.coins == coins_before + int(today["reward"]),
			"daily claim must pay the mutator reward")
	_check(not GameState.claim_contract_reward("daily_challenge"),
			"daily reward must claim only once")
	GameState.clear_daily_challenge()

	# Mutator math on the hero (each mutator armed directly).
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	root.add_child(player)
	await process_frame
	player.apply_upgrades({})
	var base_dash: float = player.dash_cooldown_total()
	var base_speed: float = player.speed
	_check(player.daily_coin_amount(7) == 7,
			"coins must not double without Rich Run")
	GameState.daily_active_mutator = "rich_run"
	_check(player.daily_coin_amount(7) == 14, "Rich Run must double coins")
	GameState.daily_active_mutator = "dash_fury"
	player.apply_upgrades({})
	_check(is_equal_approx(player.dash_cooldown_total(), base_dash * 0.55),
			"Dash Fury must cut dash cooldown to 55%")
	_check(is_equal_approx(player.speed, base_speed * 1.10),
			"Dash Fury must add 10% run speed")
	GameState.daily_active_mutator = "glass_hero"
	player.apply_upgrades({})
	_check(is_equal_approx(player.damage_multiplier, 1.3),
			"Glass Hero must add 30% damage dealt")
	_check(is_equal_approx(player.toughness_damage_multiplier(), 1.5),
			"Glass Hero must add 50% damage taken")
	GameState.clear_daily_challenge()
	player.apply_upgrades({})
	_check(is_equal_approx(player.damage_multiplier, 1.0)
			and is_equal_approx(player.toughness_damage_multiplier(), 1.0)
			and is_equal_approx(player.dash_cooldown_total(), base_dash),
			"clearing the mutator must restore base stats")
	player.queue_free()
	await process_frame

	# No Shop: the HUD refuses to open the field shop.
	var hud: Node = load("res://scenes/ui/HUD.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame
	GameState.daily_active_mutator = "no_shop"
	hud.call("open_shop")
	_check(not bool(hud.call("is_shop_open")),
			"No Shop mutator must keep the field shop closed")
	GameState.clear_daily_challenge()
	hud.queue_free()
	await process_frame

	# Going online clears an armed challenge.
	GameState.start_daily_challenge()
	NetworkManager.set_mode(NetworkManager.Mode.HOST)
	_check(GameState.daily_active_mutator.is_empty(),
			"online mode must clear the daily mutator")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)

	# Restore the player's real progress.
	GameState.clear_daily_challenge()
	GameState.coins = saved_coins
	GameState.contracts = saved_contracts
	GameState.contracts_last_reset_date = saved_reset
	GameState.daily_best_wave_today = saved_best_today
	GameState.daily_best_wave_ever = saved_best_ever
	GameState.daily_record_date = saved_record_date
	GameState.daily_streak = saved_streak
	GameState.daily_streak_last_date = saved_streak_last
	GameState.daily_streak_best = saved_streak_best
	GameState.current_mode = saved_mode
	GameState.current_level = saved_level
	GameState._save_progress()
	GameState.contracts_changed.emit()
	print("daily_challenge_test failures: %d" % failures)
	_finish(0 if failures == 0 else 1)
