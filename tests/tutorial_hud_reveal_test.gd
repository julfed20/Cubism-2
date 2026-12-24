extends SceneTree
# Regression: owner playtest 2026-12-24. (1) During the tutorial the
# HUD itself appears gradually, smoothly animated, only as each part
# becomes necessary -- armor, shop, the top time panel, inventory,
# weapon/ammo and the buttons are not all present from the start.
# (2) Empty magazine on the "shoot the enemy" step: the game reloads
# automatically FOR the player (not merely in advance), even with an
# empty reserve, so the lesson can never soft-lock.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _vis(hud: Node, path: String) -> bool:
	var node: Node = hud.get_node_or_null(path)
	return node != null and bool(node.get("visible"))


func _run() -> void:
	var previous_stage: int = GameState.onboarding_stage
	var previous_launch_stage: int = GameState._launch_stage
	var previous_advanced: bool = GameState._onboarding_advanced
	var previous_tutorial_done: bool = GameState.tutorial_done
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	var previous_control_mode: String = SettingsManager.control_mode
	SettingsManager.set_control_mode("mobile")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false
	GameState.onboarding_stage = GameState.STAGE_TUTORIAL
	GameState._launch_stage = GameState.STAGE_TUTORIAL
	GameState._onboarding_advanced = false
	GameState._tutorial_pending = true

	var game: Node = load("res://scenes/Game.tscn").instantiate()
	get_root().add_child(game)
	await process_frame
	await process_frame
	await process_frame
	var hud: Node = game.get_node("HUD")
	var player: Node = game.call("_find_player", 1)
	_check(bool(hud.call("is_tutorial_active"))
			and str(hud.call("tutorial_step_name")) == "move",
			"reveal: tutorial starts at movement")
	await process_frame
	# Early tutorial: joystick alone. No armor/shop/time/inventory/
	# weapon/health/coins plates, no action/dash/reload/pause buttons.
	_check(_vis(hud, "HUDRoot/VirtualJoystick"),
			"reveal: joystick is there from the start")
	for path: String in ["HUDRoot/HealthBackground",
			"HUDRoot/CoinsPanel", "HUDRoot/ShopButton",
			"HUDRoot/MatchPanel", "HUDRoot/SlotContainer",
			"HUDRoot/WeaponLabel", "HUDRoot/ActionButton",
			"HUDRoot/ReloadButton", "HUDRoot/DashButton",
			"HUDRoot/PauseButton", "HUDRoot/ArmorPanel"]:
		_check(not _vis(hud, path),
				"reveal: %s must wait for its moment" % path)
	for group: String in ["health", "inventory", "weapon", "armor",
			"time", "coins", "shop", "dash", "pause"]:
		_check(not bool(hud.call("is_hud_group_revealed", group)),
				"reveal: group %s starts unrevealed" % group)

	# Explore: still minimal, until gameplay makes a plate necessary.
	hud.call("_tutorial_action_done", "move")
	_check(str(hud.call("tutorial_step_name")) == "explore",
			"reveal: movement advances to explore")
	await process_frame
	_check(not _vis(hud, "HUDRoot/MatchPanel")
			and not _vis(hud, "HUDRoot/SlotContainer")
			and not _vis(hud, "HUDRoot/WeaponLabel"),
			"reveal: exploring is still a clean screen")
	# First coins earned -> the coin plate pops in; shop still waits.
	player.set("coins", int(player.get("coins")) + 15)
	await process_frame
	_check(bool(hud.call("is_hud_group_revealed", "coins")),
			"reveal: first coins reveal the coin plate")
	_check(not bool(hud.call("is_hud_group_revealed", "shop")),
			"reveal: shop still waits for Classic")
	# Armor looted mid-lesson -> inventory + armor plate appear then.
	_check(bool(player.call("collect_item", "bulletproof_vest")),
			"reveal: vest collected during explore")
	await process_frame
	_check(bool(hud.call("is_hud_group_revealed", "inventory"))
			and bool(hud.call("is_hud_group_revealed", "armor")),
			"reveal: armor pickup reveals inventory and armor")
	_check(not bool(hud.call("is_hud_group_revealed", "weapon"))
			and not bool(hud.call("is_hud_group_revealed", "time")),
			"reveal: weapon/time still wait for their moment")

	# Aim step: health + weapon/ammo + buttons arrive, animated.
	hud.call("_tutorial_action_done", "explore")
	_check(str(hud.call("tutorial_step_name")) == "aim",
			"reveal: explore advances to aim")
	_check(bool(hud.call("is_hud_group_revealed", "health"))
			and bool(hud.call("is_hud_group_revealed", "weapon")),
			"reveal: enemy reveals health and weapon interface")
	_check(bool(hud.call("is_hud_group_animating", "weapon")),
			"reveal: weapon interface arrives with an animation")
	_check(not bool(hud.call("is_hud_group_revealed", "time"))
			and not bool(hud.call("is_hud_group_revealed", "shop"))
			and not bool(hud.call("is_hud_group_revealed", "dash"))
			and not bool(hud.call("is_hud_group_revealed", "pause")),
			"reveal: time/shop/dash/pause wait for Classic")
	await create_timer(1.0).timeout
	for path: String in ["HUDRoot/HealthBackground",
			"HUDRoot/SlotContainer", "HUDRoot/WeaponLabel",
			"HUDRoot/ActionButton", "HUDRoot/ReloadButton",
			"HUDRoot/ArmorPanel", "HUDRoot/CoinsPanel"]:
		_check(_vis(hud, path),
				"reveal: %s settled visible after its pop" % path)
	var weapon_label: Control = hud.get_node("HUDRoot/WeaponLabel")
	_check(is_equal_approx(weapon_label.modulate.a, 1.0)
			and weapon_label.scale.is_equal_approx(Vector2.ONE),
			"reveal: weapon label animation settles clean")
	_check(not _vis(hud, "HUDRoot/MatchPanel")
			and not _vis(hud, "HUDRoot/ShopButton")
			and not _vis(hud, "HUDRoot/DashButton")
			and not _vis(hud, "HUDRoot/PauseButton"),
			"reveal: later plates still hidden during aim")

	# Empty magazine on the shooting step: the game reloads for the
	# player, with visible feedback, again and again if needed.
	var magazine: Dictionary = player.get("magazine")
	_check(str(player.get("current_weapon").get("id", "")) == "smg",
			"autoreload: SMG in hand for the lesson")
	magazine["smg"] = 0
	hud.call("_update_tutorial")
	_check(int(player.get("magazine").get("smg", 0)) > 0,
			"autoreload: empty magazine reloads itself")
	_check(int(hud.call("tutorial_auto_reload_count")) == 1,
			"autoreload: counted once")
	_check(_vis(hud,
			"HUDRoot/TutorialOverlay/TutorialAutoReloadLabel"),
			"autoreload: RELOAD feedback is shown")
	# Empty reserve too: tutorial ammo is granted, never a soft-lock.
	var reserve: int = int(player.call("reserve_ammo_for", "smg"))
	if reserve > 0:
		player.get("inventory").call("remove_item", "ammo_smg", reserve)
	player.get("magazine")["smg"] = 0
	hud.call("_update_tutorial")
	_check(int(player.get("magazine").get("smg", 0)) == 30,
			"autoreload: empty reserve still reloads a full magazine")
	# And once more after emptying it again mid-lesson.
	player.get("magazine")["smg"] = 0
	hud.call("_update_tutorial")
	_check(int(player.get("magazine").get("smg", 0)) > 0
			and int(hud.call("tutorial_auto_reload_count")) == 3,
			"autoreload: repeats whenever the magazine runs dry")

	# Graduation: the rest cascades in, then the full HUD is normal.
	var enemy: Node = game.get("_tutorial_enemy")
	enemy.call("take_damage", 999.0, enemy.get("global_position"), 0.0)
	hud.call("_update_tutorial")
	_check(not bool(hud.call("is_tutorial_active")),
			"reveal: shooting finishes the tutorial")
	for group: String in ["time", "shop", "dash", "pause"]:
		_check(bool(hud.call("is_hud_group_revealed", group)),
				"reveal: %s cascades in at Classic" % group)
	await create_timer(1.8).timeout
	await process_frame
	for path: String in ["HUDRoot/HealthBackground",
			"HUDRoot/CoinsPanel", "HUDRoot/ShopButton",
			"HUDRoot/MatchPanel", "HUDRoot/SlotContainer",
			"HUDRoot/WeaponLabel", "HUDRoot/ActionButton",
			"HUDRoot/ReloadButton", "HUDRoot/DashButton",
			"HUDRoot/PauseButton", "HUDRoot/ArmorPanel"]:
		_check(_vis(hud, path),
				"reveal: full HUD in Classic, %s visible" % path)
	game.queue_free()
	await process_frame

	# Outside the tutorial nothing is gated: a normal Classic match
	# starts with the full HUD, exactly as before.
	GameState.tutorial_done = true
	GameState._tutorial_pending = false
	GameState._instant_action_pending = false
	var classic: Node = load("res://scenes/Game.tscn").instantiate()
	get_root().add_child(classic)
	await process_frame
	await process_frame
	await process_frame
	var classic_hud: Node = classic.get_node("HUD")
	_check(not bool(classic_hud.call("is_tutorial_active")),
			"reveal: no tutorial in a normal match")
	for path: String in ["HUDRoot/HealthBackground",
			"HUDRoot/CoinsPanel", "HUDRoot/ShopButton",
			"HUDRoot/MatchPanel", "HUDRoot/SlotContainer",
			"HUDRoot/DashButton", "HUDRoot/PauseButton"]:
		_check(_vis(classic_hud, path),
				"reveal: normal match HUD untouched, %s" % path)
	classic.queue_free()
	await process_frame

	GameState.onboarding_stage = previous_stage
	GameState._launch_stage = previous_launch_stage
	GameState._onboarding_advanced = previous_advanced
	GameState.tutorial_done = previous_tutorial_done
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	GameState._save_progress()
	SettingsManager.set_control_mode(previous_control_mode)
	print("tutorial_hud_reveal_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
