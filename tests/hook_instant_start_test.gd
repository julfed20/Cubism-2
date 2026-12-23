extends SceneTree
# Regression: hook chain (owner request 2026-12-23). EVERY launch
# skips the menu and opens mid-fight inside a zombie ring -- the old
# "first 5 launches, then menu" rule hid the hook from returning
# players, so the menu is now one tap inside the opening scene.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Launch rule: every launch is the action scene, veteran included.
	_check(not GameState.should_instant_start(0),
		"hook: launch 0 is not a launch")
	for launch: int in [1, 2, 5, 6, 50, 500]:
		_check(GameState.should_instant_start(launch),
			"hook: launch %d must skip the menu" % launch)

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
	var previous_tutorial_done: bool = GameState.tutorial_done
	# The spotlight tutorial has its own test; here the banner shows.
	GameState.tutorial_done = true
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
	_check(bool(game.call("is_opening_action")),
		"hook: opening scene must be teaching at second zero")
	var hud: Node = game.get_node_or_null("HUD")
	_check(hud != null, "hook: HUD must exist in the game scene")
	if hud != null:
		hud.call("_update_opening_action", game)
		_check(bool(hud.call("is_opening_action_visible")),
			"hook: controls banner + MENU button must show in the fight")
		var menu_button: Button = hud.get_node_or_null(
			"HUDRoot/OpeningMenuButton") as Button
		_check(menu_button != null and menu_button.size.x >= 120.0
			and menu_button.size.y >= 80.0,
			"hook: MENU button must be a thumb-sized way out")
		var panel: Control = hud.get_node_or_null(
			"HUDRoot/OpeningActionPanel") as Control
		_check(panel != null
			and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE,
			"hook: banner must never block tap-to-fire")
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
	GameState.tutorial_done = previous_tutorial_done
	print("hook_instant_start_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
