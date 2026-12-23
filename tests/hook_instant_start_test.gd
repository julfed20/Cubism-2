extends SceneTree
# Regression: hook chain (owner request 2026-12-23). The first
# launches skip the menu and open mid-fight inside a zombie ring;
# after many returns the menu is the front door again.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Launch rule: launches 1..5 instant, 6th return gets the menu.
	_check(not GameState.should_instant_start(0),
		"hook: launch 0 is not a launch")
	for launch: int in range(1, GameState.INSTANT_ACTION_LAUNCHES + 1):
		_check(GameState.should_instant_start(launch),
			"hook: launch %d must skip the menu" % launch)
	_check(not GameState.should_instant_start(
		GameState.INSTANT_ACTION_LAUNCHES + 1),
		"hook: after many returns the menu must come back")
	_check(not GameState.should_instant_start(50),
		"hook: a veteran must keep the menu")

	# Boot is the front door, and it is not the menu.
	_check(str(ProjectSettings.get_setting("application/run/main_scene"))
		== "res://scenes/Boot.tscn",
		"hook: main scene must be Boot, not the menu")
	_check(load("res://scenes/Boot.tscn") != null,
		"hook: Boot scene must load")

	# Ring geometry: a full closing circle at a fair, visible radius.
	var game_script: GDScript = load("res://scripts/game.gd")
	var offsets: Array = game_script.hook_ring_offsets(12, 330.0)
	_check(offsets.size() == 12, "hook: ring must hold 12 zombies")
	var quadrants: Dictionary = {}
	for offset_value: Variant in offsets:
		var offset: Vector2 = offset_value
		_check(offset.length() > 280.0 and offset.length() < 380.0,
			"hook: ring radius must stay visible but fair, got %f"
			% offset.length())
		quadrants[Vector2i(signi(int(offset.x)), signi(int(offset.y)))] = true
	_check(quadrants.size() >= 4,
		"hook: ring must surround the hero from every side")

	# Status line translates for the Russian page audience.
	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(game_script.translate_match_status(
		"SURROUNDED! Break the ring!") == "ТЫ ОКРУЖЁН! Прорви кольцо!",
		"hook: surrounded status must translate")
	TranslationServer.set_locale(previous_locale)

	# Integration: a staged launch opens at wave 3 inside the ring,
	# SMG in hand, shield up, staging consumed exactly once.
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	var previous_pending: bool = GameState._instant_action_pending
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState._instant_action_pending = true
	var game: Node2D = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	await physics_frame

	_check(not GameState._instant_action_pending,
		"hook: staging must be consumed once")
	_check(game.wave_number == 3,
		"hook: instant action must open at wave 3, got %d" % game.wave_number)
	_check(str(game.match_status) == "SURROUNDED! Break the ring!",
		"hook: opening status must announce the ring, got %s"
		% game.match_status)
	var ring_zombies: int = 0
	var player: GamePlayer = null
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GamePlayer:
			player = node as GamePlayer
		if node is GameZombie and str(node.get("zombie_id")).begins_with("hook_ring_"):
			ring_zombies += 1
			if player != null:
				var distance: float = (node as Node2D).global_position \
					.distance_to(player.global_position)
				_check(distance > 180.0 and distance < 520.0,
					"hook: ring zombie at unfair distance %f" % distance)
	_check(ring_zombies == 14,
		"hook: exactly 14 ring zombies must spawn, got %d" % ring_zombies)
	_check(player != null, "hook: hero must spawn")
	if player != null:
		_check(player.equipped_weapon_id() == "smg",
			"hook: hero must open with the SMG, got %s"
			% player.equipped_weapon_id())
		_check(player.is_shielded(),
			"hook: hero must open behind the short shield")

	game.queue_free()
	await process_frame
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	GameState._instant_action_pending = previous_pending
	print("hook_instant_start_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
