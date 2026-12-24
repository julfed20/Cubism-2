extends SceneTree
# Regression: veteran-or-newcomer test (owner design 2026-12-23).
# Ring with no help: win -> menu forever; die -> safe task tutorial
# (move, explore the map, shoot the enemy) -> Classic; dash/reload later in context
# immediately, no menu in between (owner 2026-12-24).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _is_paused() -> bool:
	return get_root().get_tree().paused


func _run() -> void:
	_check(GameState.next_onboarding_stage(GameState.STAGE_RING, true)
			== GameState.STAGE_DONE, "chain: ring win -> menu")
	_check(GameState.next_onboarding_stage(GameState.STAGE_RING, false)
			== GameState.STAGE_TUTORIAL, "chain: ring loss -> tutorial")
	_check(GameState.next_onboarding_stage(GameState.STAGE_TUTORIAL, true)
			== GameState.STAGE_DONE, "chain: tutorial done -> onboarding done")
	_check(bool(GameState.launch_plan_for_stage(
			GameState.STAGE_DONE).get("menu", false)),
			"chain: done stage boots to the menu")
	_check(bool(GameState.launch_plan_for_stage(
			GameState.STAGE_TUTORIAL).get("tutorial", false)),
			"chain: tutorial stage boots into the safe tutorial")

	var previous_stage: int = GameState.onboarding_stage
	var previous_launch_stage: int = GameState._launch_stage
	var previous_advanced: bool = GameState._onboarding_advanced
	var previous_tutorial_done: bool = GameState.tutorial_done
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	# The move step is earned by a joystick drag: pin mobile
	# controls instead of depending on persisted settings (a clean
	# profile defaults to auto/desktop and the drag never counts).
	var previous_control_mode: String = SettingsManager.control_mode
	SettingsManager.set_control_mode("mobile")
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false

	# Ring: no help, death sends to tutorial, win earns the menu.
	GameState.onboarding_stage = GameState.STAGE_RING
	GameState._launch_stage = GameState.STAGE_RING
	GameState._onboarding_advanced = false
	GameState._instant_action_pending = true
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	get_root().add_child(game)
	await process_frame
	await process_frame
	_check(bool(game.get("opening_action_active")), "chain: ring staged")
	var hud: Node = game.get_node("HUD")
	_check(not bool(hud.call("is_tutorial_active")),
			"chain: no tutorial before losing")
	await process_frame
	_check(bool(hud.call("is_ring_minimal")),
			"chain: ring HUD is minimal")
	_check(not bool(hud.call("is_fight_label_visible")),
			"chain: first the ring alone, no text yet")
	game.set("match_elapsed", 1.4)
	await process_frame
	_check(bool(hud.call("is_fight_label_visible")),
			"chain: FIGHT slams in after the first beat")
	game.set("match_elapsed", 0.0)
	_check(not hud.get_node("HUDRoot/HealthBackground").visible
			and not hud.get_node("HUDRoot/CoinsPanel").visible
			and not hud.get_node("HUDRoot/SlotContainer").visible
			and not hud.get_node("HUDRoot/MatchPanel").visible,
			"chain: ring hides health/coins/slots/status plates")
	_check(not hud.get_node("HUDRoot/MatchPanel").visible,
			"chain: no timer, no interface at all in the ring")
	_check(not hud.get_node("HUDRoot/DashButton").visible
			and not hud.get_node("HUDRoot/VirtualJoystick").visible,
			"chain: controls wait until the FIGHT text leaves")
	# The ring is staged inside a classic match, but classic's paired
	# portals must not leak in: no "portals in N s" toast over the
	# fight (owner playtest 2026-12-23) and no teleport out of the ring.
	_check((game.get("_portal_pairs") as Dictionary).is_empty(),
			"chain: no portal pairs run in the ring")
	_check(not bool((game.call("get_portal_hud_state") as Dictionary)
			.get("available", true)),
			"chain: portal HUD state unavailable in the ring")
	game.set("match_elapsed", 9.0)
	await process_frame
	await process_frame
	_check(not hud.get_node("HUDRoot/PortalToast").visible,
			"chain: portal toast never shows in the ring")
	game.set("match_elapsed", 0.0)
	var panel: Node = game.get_node("UI/DeathPanel")
	panel.call("show_death", 5.0)
	var subtitle: Label = panel.get_node_or_null("SubtitleLabel") as Label
	_check(subtitle != null and subtitle.visible
			and subtitle.text.contains("3"),
			"chain: death countdown to tutorial shows, got %s"
			% (subtitle.text if subtitle != null else "none"))
	panel.call("hide_panel")
	game.set("zombies_defeated", 24)
	game.call("_tick_waves", 0.016)
	_check(bool(game.get("match_finished")),
			"chain: clearing the ring finishes the match")
	_check(GameState.onboarding_stage == GameState.STAGE_DONE,
			"chain: ring win earns the menu, got %d"
			% GameState.onboarding_stage)
	game.queue_free()
	await process_frame

	# Safe tutorial: tasks one by one, live, nobody can die.
	GameState.onboarding_stage = GameState.STAGE_TUTORIAL
	GameState._launch_stage = GameState.STAGE_TUTORIAL
	GameState._onboarding_advanced = false
	GameState._tutorial_pending = true
	var tut_game: Node = load("res://scenes/Game.tscn").instantiate()
	get_root().add_child(tut_game)
	await process_frame
	await process_frame
	await process_frame
	_check(bool(tut_game.get("tutorial_active")),
			"chain: safe tutorial staged")
	_check((tut_game.get("_portal_pairs") as Dictionary).is_empty(),
			"chain: no portal pairs run in the safe tutorial")
	var tut_hud: Node = tut_game.get_node("HUD")
	_check(bool(tut_hud.call("is_tutorial_active")),
			"chain: tutorial tasks started")
	_check(not _is_paused(), "chain: safe tutorial is live, not paused")
	_check(str(tut_hud.call("tutorial_step_name")) == "move",
			"chain: first task is movement")
	var joystick: Control = tut_hud.get_node("HUDRoot/VirtualJoystick")
	joystick.set("value", Vector2.RIGHT)
	tut_hud.call("_update_tutorial")
	joystick.set("value", Vector2.ZERO)
	_check(str(tut_hud.call("tutorial_step_name")) == "explore",
			"chain: moving advances to exploring the map")
	_check(not bool(tut_game.call("tutorial_enemy_alive")),
			"chain: no enemy while exploring")
	tut_hud.call("_tutorial_action_done", "explore")
	_check(str(tut_hud.call("tutorial_step_name")) == "aim",
			"chain: exploring advances to the enemy task")
	_check(bool(tut_game.call("tutorial_enemy_alive")),
			"chain: an enemy appears for the shooting task")
	# Tapping the enemy is not shooting it.
	var tap := InputEventScreenTouch.new()
	tap.position = tut_game.call("tutorial_enemy_screen_position")
	tap.pressed = true
	tut_hud.call("_input", tap)
	_check(str(tut_hud.call("tutorial_step_name")) == "aim",
			"chain: tap does not earn the shooting task")
	var enemy: Node = tut_game.get("_tutorial_enemy")
	var tut_player: Node2D = tut_game.call("_find_player", 1)
	var tut_hero_at: Vector2 = tut_player.global_position
	var scene_before: Node = get_root().get_tree().current_scene
	enemy.call("take_damage", 999.0, enemy.get("global_position"), 0.0)
	tut_hud.call("_update_tutorial")
	# Dash/reload are taught later in context, not dumped here:
	# shooting the enemy finishes the safe tutorial.
	_check(not bool(tut_hud.call("is_tutorial_active")),
			"chain: shooting finishes the tutorial, got %s"
			% str(tut_hud.call("tutorial_step_name")))
	_check(GameState.onboarding_stage == GameState.STAGE_DONE,
			"chain: tutorial completion finishes onboarding, got %d"
			% GameState.onboarding_stage)
	_check(GameState.current_mode == "classic"
			and GameState.current_level == 1,
			"chain: tutorial completion arms a Classic run")
	# Seamless (owner playtest): the tutorial scene itself becomes
	# the classic run -- same scene instance, no fade/reload, wave 1
	# armed in place and fresh chests around the hero.
	await process_frame
	_check(is_instance_valid(tut_game) and tut_game.is_inside_tree(),
			"chain: tutorial scene stays alive, no scene change")
	_check(get_root().get_tree().current_scene == scene_before,
			"chain: current_scene untouched by graduation")
	_check(tut_player.global_position.distance_to(tut_hero_at) < 1.0,
			"chain: hero not teleported by graduation, moved %s"
			% str(tut_player.global_position - tut_hero_at))
	var tut_panel: Node = tut_game.get_node("UI/DeathPanel")
	_check(not tut_panel.get_node("MenuFade").visible
			and str(tut_panel.call("fade_destination")) == "menu",
			"chain: no fade armed on graduation")
	_check(int(tut_game.call("lives_left", 1)) == 3
			and int(tut_game.get("zombies_defeated")) == 0
			and float(tut_game.get("match_elapsed")) < 5.0,
			"chain: classic run starts fresh in place (lives/kills/clock)")
	_check(not bool(tut_game.get("tutorial_active"))
			and not bool(tut_game.get("match_finished")),
			"chain: tutorial hands over to a live classic run")
	_check(int(tut_game.get("wave_number")) == 1
			and int(tut_game.get("_wave_pending_spawns")) > 0,
			"chain: wave 1 armed in the same scene, pending %s"
			% str(tut_game.get("_wave_pending_spawns")))
	var grad_chests: int = 0
	for node: Node in tut_game.get_node("MapContainer/Entities").get_children():
		if node is GameChest and str(node.get("chest_id")).begins_with("chest_grad_"):
			grad_chests += 1
	_check(grad_chests >= 1,
			"chain: fresh graduation chests spawned, got %d" % grad_chests)
	tut_game.queue_free()
	await process_frame

	# One scene for the whole chain (owner playtest 2026-12-24):
	# die in the ring -> countdown -> the SAME scene becomes the
	# tutorial -> finish it -> the SAME scene is the classic run.
	# No fade, no reload, no teleport at either transition.
	GameState.onboarding_stage = GameState.STAGE_RING
	GameState._launch_stage = GameState.STAGE_RING
	GameState._onboarding_advanced = false
	GameState._instant_action_pending = true
	GameState.tutorial_done = false
	var chain_game: Node = load("res://scenes/Game.tscn").instantiate()
	get_root().add_child(chain_game)
	await process_frame
	await process_frame
	_check(bool(chain_game.get("opening_action_active")),
			"chain: one-scene ring staged")
	var chain_player: Node2D = chain_game.call("_find_player", 1)
	var chain_hero_at: Vector2 = chain_player.global_position
	var chain_scene: Node = get_root().get_tree().current_scene
	var chain_panel: Node = chain_game.get_node("UI/DeathPanel")
	chain_player.visible = false
	chain_panel.call("show_death", 5.0)
	chain_panel.set("_timer", 0.01)
	for i: int in 30:
		await process_frame
		if bool(chain_game.get("tutorial_active")):
			break
	_check(bool(chain_game.get("tutorial_active"))
			and not bool(chain_game.get("opening_action_active")),
			"chain: ring death turns the same scene into the tutorial")
	_check(is_instance_valid(chain_game) and chain_game.is_inside_tree()
			and get_root().get_tree().current_scene == chain_scene,
			"chain: no scene change on ring death")
	_check(chain_player.visible
			and chain_player.global_position.distance_to(chain_hero_at) < 1.0,
			"chain: hero gets up where he fell, moved %s"
			% str(chain_player.global_position - chain_hero_at))
	var chain_hud: Node = chain_game.get_node("HUD")
	await process_frame
	await process_frame
	_check(bool(chain_hud.call("is_tutorial_active"))
			and str(chain_hud.call("tutorial_step_name")) == "move",
			"chain: tutorial lessons start in the ring scene")
	_check(not chain_panel.get_node("MenuFade").visible,
			"chain: no fade on ring death either")
	chain_hud.call("finish_tutorial", false)
	await process_frame
	_check(not bool(chain_game.get("tutorial_active"))
			and int(chain_game.get("wave_number")) == 1
			and int(chain_game.get("_wave_pending_spawns")) > 0,
			"chain: same scene is now the classic run, wave 1")
	_check(get_root().get_tree().current_scene == chain_scene
			and chain_player.global_position.distance_to(chain_hero_at) < 1.0,
			"chain: still one scene, hero never teleported")
	chain_game.queue_free()
	await process_frame

	GameState.onboarding_stage = previous_stage
	GameState._launch_stage = previous_launch_stage
	GameState._onboarding_advanced = previous_advanced
	GameState.tutorial_done = previous_tutorial_done
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	GameState._save_progress()
	SettingsManager.set_control_mode(previous_control_mode)
	print("onboarding_chain_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
