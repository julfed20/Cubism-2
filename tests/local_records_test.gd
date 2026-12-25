extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: local records (roadmap layer 3) -- solo Battle Royale
# best (kills, then survival time) is recorded and persisted like the
# classic best, and the contracts screen shows all local bests in one
# records panel between the cards and the secrets shelf.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Snapshot everything this test mutates; restore at the end so
	# the shared test profile keeps the player's real progress.
	var saved_classic: Array[int] = [GameState.classic_best_wave,
			GameState.classic_best_kills, GameState.classic_best_seconds]
	var saved_br: Array[int] = [GameState.br_best_kills,
			GameState.br_best_seconds]
	var saved_daily_ever: int = GameState.daily_best_wave_ever
	var saved_streak_best: int = GameState.daily_streak_best
	var saved_matches: int = GameState.matches_played
	var saved_wins: int = GameState.wins

	GameState.classic_best_wave = 0
	GameState.classic_best_kills = 0
	GameState.classic_best_seconds = 0
	GameState.br_best_kills = 0
	GameState.br_best_seconds = 0
	GameState.daily_best_wave_ever = 0
	GameState.daily_streak_best = 0
	GameState.matches_played = 0
	GameState.wins = 0
	_check(not GameState.has_any_record(),
			"fresh profile must have no records")

	# BR best: kills first, survival time breaks the tie.
	_check(GameState.record_br_run(5, 120),
			"first BR run must be a record")
	_check(not GameState.record_br_run(4, 999),
			"fewer kills must not replace the BR best")
	_check(GameState.record_br_run(5, 180),
			"same kills, longer survival must be a record")
	_check(not GameState.record_br_run(5, 180),
			"identical BR run must not be a new record")
	_check(GameState.br_best_kills == 5 and GameState.br_best_seconds == 180,
			"BR best must keep the winning run")
	_check(GameState.has_any_record(),
			"a recorded BR best counts as a record")

	# Persisted next to the classic best in settings.cfg.
	var config := ConfigFile.new()
	_check(config.load(GameState.SETTINGS_PATH) == OK,
			"settings.cfg must load after recording")
	_check(int(config.get_value("progress", "br_best_kills", -1)) == 5,
			"br_best_kills must persist")
	_check(int(config.get_value("progress", "br_best_seconds", -1)) == 180,
			"br_best_seconds must persist")

	# Contracts screen: records panel under the cards, with the
	# classic, BR, daily and matches lines filled from GameState.
	GameState.classic_best_wave = 7
	GameState.classic_best_kills = 33
	GameState.classic_best_seconds = 125
	GameState.br_best_kills = 9
	GameState.br_best_seconds = 245
	GameState.daily_best_wave_ever = 6
	GameState.daily_streak_best = 4
	GameState.matches_played = 12
	GameState.wins = 3
	var contracts: Node = load("res://scenes/Contracts.tscn").instantiate()
	root.add_child(contracts)
	await process_frame
	await process_frame
	var column: Node = contracts.get_node("Margin/Content/Scroll/Column")
	var panel: Node = column.get_node_or_null("RecordsPanel")
	_check(panel != null, "contracts screen must show the records panel")
	if panel != null:
		_check(column.get_child(1) == panel,
				"records panel must sit right under the cards")
		var texts: Array[String] = []
		for label: Node in panel.find_children("*", "Label", true, false):
			texts.append((label as Label).text)
		_check(texts.size() >= 5,
				"records panel needs title + classic/BR/daily/matches lines")
		var joined: String = " | ".join(texts)
		_check(joined.contains("7") and joined.contains("33"),
				"records panel must show the classic best")
		_check(joined.contains("9") and joined.contains("04:05"),
				"records panel must show the BR best")
		_check(joined.contains("12"),
				"records panel must show matches played")
	contracts.queue_free()
	await process_frame

	# Restore the player's real progress.
	GameState.classic_best_wave = saved_classic[0]
	GameState.classic_best_kills = saved_classic[1]
	GameState.classic_best_seconds = saved_classic[2]
	GameState.br_best_kills = saved_br[0]
	GameState.br_best_seconds = saved_br[1]
	GameState.daily_best_wave_ever = saved_daily_ever
	GameState.daily_streak_best = saved_streak_best
	GameState.matches_played = saved_matches
	GameState.wins = saved_wins
	GameState._save_progress()
	GameState.contracts_changed.emit()
	print("local_records_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
