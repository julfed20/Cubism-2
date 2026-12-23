extends SceneTree
# Regression: classic is endless survival (owner request 2026-12-23).
# Waves never stop, kills/clock never end the run, the hero has 3
# lives (bonus life every 5 waves, small heal per cleared wave), and
# the match ends in defeat only when the last life is spent.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game_script: GDScript = load("res://scripts/game.gd")
	# Escalation never caps out: HP grows forever, damage ramps to 26.
	_check(game_script.wave_zombie_hp(30) > game_script.wave_zombie_hp(20),
		"endless: zombie HP must keep growing past wave 20")
	_check(is_equal_approx(game_script.wave_zombie_damage(1), 10.0),
		"endless: wave 1 bite must stay 10")
	_check(is_equal_approx(game_script.wave_zombie_damage(9), 18.0),
		"endless: wave 9 bite must be 18")
	_check(is_equal_approx(game_script.wave_zombie_damage(99), 26.0),
		"endless: bite damage must cap at 26")
	_check(game_script.lives_hearts(3) == "♥♥♥", "hearts: 3 lives")
	_check(game_script.lives_hearts(2) == "♥♥♡", "hearts: 2 lives")
	_check(game_script.lives_hearts(0) == "♡♡♡", "hearts: 0 lives")
	_check(game_script.lives_hearts(5) == "♥♥♥♥♥", "hearts: bonus lives")

	# Dynamic wave announcements translate with their numbers filled.
	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(game_script.translate_match_status("Wave 7!") == "Волна 7!",
		"status: wave announcement must translate")
	_check(game_script.translate_match_status("Wave 5 cleared — bonus life!")
		== "Волна 5 отбита — бонусная жизнь!", "status: bonus life must translate")
	_check(game_script.translate_match_status("Wave 3 cleared — next wave in 5s")
		== "Волна 3 отбита — следующая через 5с", "status: cleared must translate")
	TranslationServer.set_locale(previous_locale)

	# Best-run record: wave first, then kills; restore afterwards.
	var best_wave: int = GameState.classic_best_wave
	var best_kills: int = GameState.classic_best_kills
	var best_seconds: int = GameState.classic_best_seconds
	GameState.classic_best_wave = 4
	GameState.classic_best_kills = 40
	_check(not GameState.record_classic_run(3, 999, 60), "record: lower wave is not a record")
	_check(not GameState.record_classic_run(4, 40, 60), "record: equal run is not a record")
	_check(GameState.record_classic_run(4, 41, 60), "record: more kills on best wave is a record")
	_check(GameState.record_classic_run(5, 1, 60), "record: higher wave is a record")
	GameState.classic_best_wave = best_wave
	GameState.classic_best_kills = best_kills
	GameState.classic_best_seconds = best_seconds
	GameState._save_progress()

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

	var player: GamePlayer = null
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePlayer:
			player = node as GamePlayer
	_check(player != null, "endless: local player did not spawn")
	if player == null:
		game.queue_free()
		GameState.current_mode = previous_mode
		GameState.current_level = previous_level
		print("endless_classic_test failures: %d" % failures)
		quit(0 if failures == 0 else 1)
		return

	# Start: 3 lives, clock counts up, no countdown defeat waiting.
	_check(game.lives_left(1) == 3, "endless: hero must start with 3 lives")
	_check(game.can_respawn(1), "endless: first death must respawn")
	game.match_elapsed = 754.0
	_check(game.get_match_time_text() == "12:34",
		"endless: clock must count survival time up, got %s" % game.get_match_time_text())
	_check(game.get_zone_text().contains("♥♥♥"),
		"endless: HUD counters must show hearts, got %s" % game.get_zone_text())

	# Cleared wave patches the hero; every 5th wave grants a life.
	player.health.set("current_health", 50.0)
	player.hp = 50.0
	game.wave_number = 4
	game._on_classic_wave_cleared()
	_check(player.hp >= 69.0, "endless: cleared wave must heal, hp %f" % player.hp)
	_check(game.lives_left(1) == 3, "endless: wave 4 must not grant a life")
	game.wave_number = 5
	game._on_classic_wave_cleared()
	_check(game.lives_left(1) == 4, "endless: wave 5 must grant a bonus life")
	_check(str(game.match_status).contains("bonus life"),
		"endless: bonus life must be announced")
	game.wave_number = 10
	game._on_classic_wave_cleared()
	game.wave_number = 15
	game._on_classic_wave_cleared()
	_check(game.lives_left(1) == 5, "endless: lives must cap at 5")

	# Deaths spend lives one by one; only the last one ends the run.
	game._lives_by_player.clear()
	game._progress_saved = true  # keep the test out of saved progress
	game.wave_number = 7
	game.zombies_defeated = 63
	game._on_player_died(1)
	_check(game.lives_left(1) == 2 and not game.match_finished,
		"endless: first death spends a life, run continues")
	_check(game.can_respawn(1), "endless: 2 lives left must still respawn")
	game._on_player_died(1)
	_check(game.lives_left(1) == 1 and not game.match_finished,
		"endless: second death spends a life, run continues")
	_check(not game.can_respawn(1), "endless: last life must not respawn")
	game._on_player_died(1)
	_check(game.lives_left(1) == 0 and game.match_finished,
		"endless: last death must finish the match")
	_check(str(game.match_status).begins_with("DEFEAT — Out of lives"),
		"endless: defeat status wrong: %s" % game.match_status)
	_check(game.get_classic_defeat_text().contains("7")
		and game.get_classic_defeat_text().contains("63"),
		"endless: defeat panel must show wave and kills")

	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	print("endless_classic_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
