extends Node
## Owner 2026-12-24: the tutorial dim had a sharp bright SQUARE
## cut-out around the hero. This harness shoots the medkit lesson
## phases with the round feathered spotlight: pickup (hero + the
## medkit on the ground lit, dashed path) and use (medkit slot +
## heal button lit, arrow between them, no hero window).
##   xvfb-run godot --resolution 2400x1080 \
##     res://tools/spotlight_round_shot.tscn -- \
##     phase=pickup out=/abs.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "use"))
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = true
	GameState._tutorial_pending = false
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(0.8).timeout
	var hud: Node = game.get_node("HUD")
	if hud.has_method("finish_tutorial"):
		hud.call("finish_tutorial", true)
	var player: Node = hud.get("player")
	game.set("_wave_pending_spawns", 0)
	var empty: Array = []
	for index in range(player.inventory.max_slots):
		empty.append({})
	player.inventory.apply_snapshot(empty, -1)
	for entry in [["pistol", 1], ["ammo_pistol", 12],
			["tar_bomb", 2], ["pulse_beacon", 1],
			["noise_lure", 1], ["sentry_tower", 1],
			["miner_helmet", 1], ["bulletproof_vest", 1]]:
		player.inventory.add_item(entry[0], entry[1])
	player.health.call("set_network_health", 51.0)
	player.hp = 51.0
	hud.set("_medkit_lesson_active", true)
	hud.set("_medkit_start_hp", 51.0)
	var overlay: Node = hud.get("_tutorial_overlay")
	overlay.visible = true
	overlay.set("dim_alpha", 0.55)
	hud.get("_tutorial_skip_button").visible = false
	hud.get("_tutorial_title").visible = true
	if phase == "pickup":
		hud.set("_medkit_phase", "pickup")
		player.select_inventory_slot(0)
		game.call("spawn_pickup", "medkit", 1,
				player.global_position + Vector2(300, -60))
	else:
		player.inventory.add_item("medkit", 1)
		player.select_inventory_slot(8)
		hud.set("_medkit_phase", "use")
	# Let the per-frame lesson update place the holes/path/arrow.
	await get_tree().create_timer(0.7).timeout
	print("SHOT phase=", phase, " hole=", overlay.get("hole_rect"),
			" hole2=", overlay.get("hole2_rect"),
			" alpha_corner=", overlay.call("spotlight_alpha_at",
					(overlay.get("hole2_rect") as Rect2).position))
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/spotlight-round.png"))
	print("SHOT saved ", out, " err=", img.save_png(out),
			" size=", img.get_size())
	get_tree().quit()
