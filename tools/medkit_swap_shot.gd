extends Node
## Owner playtest 2026-12-24: during the medkit lesson step
## ("Take the medkit!") a wounded hero with all 9 slots full --
## the game throws the useless rifle ammo beside him, takes the
## medkit selected, and toasts it big. Outside that lesson step
## the inventory is never touched.
##   xvfb-run godot --resolution 2400x1080 \
##     res://tools/medkit_swap_shot.tscn -- out=/abs.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = true
	GameState._tutorial_pending = false
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	# In the real game Game IS the current scene; the medkit
	# lesson gate reads the HUD from there.
	get_tree().current_scene = game
	await get_tree().create_timer(0.8).timeout
	var hud: Node = game.get_node("HUD")
	if hud.has_method("finish_tutorial"):
		hud.call("finish_tutorial", true)
	var player: Node = hud.get("player")
	game.set("_wave_pending_spawns", 0)
	# All 9 slots full, rifle ammo useless (no rifle owned).
	var empty: Array = []
	for index in range(player.inventory.max_slots):
		empty.append({})
	player.inventory.apply_snapshot(empty, -1)
	for entry in [["pistol", 1], ["ammo_pistol", 12],
			["ammo_rifle", 20], ["tar_bomb", 2],
			["pulse_beacon", 1], ["noise_lure", 1],
			["sentry_tower", 1], ["miner_helmet", 1],
			["bulletproof_vest", 1]]:
		player.inventory.add_item(entry[0], entry[1])
	player.select_inventory_slot(0)
	player.health.call("set_network_health", 51.0)
	player.hp = 51.0
	# The lesson step that explicitly says to take the medkit --
	# the only state where the swap is allowed.
	hud.set("_medkit_lesson_active", true)
	hud.set("_medkit_phase", "pickup")
	hud.set("_medkit_start_hp", 51.0)
	var overlay: Node = hud.get("_tutorial_overlay")
	overlay.visible = true
	overlay.set("dim_alpha", 0.35)
	hud.get("_tutorial_skip_button").visible = false
	var title: Label = hud.get("_tutorial_title")
	title.visible = true
	title.text = tr("Take the medkit!")
	print("SHOT before hp=", player.hp, "/", player.max_hp,
			" lesson=", hud.call("medkit_pickup_lesson_active"),
			" slots=", player.inventory.make_snapshot())
	# The chest medkit lands at the hero's feet: the real pickup
	# path does the swap, selects the medkit and toasts it.
	game.call("spawn_pickup", "medkit", 1,
			player.global_position + Vector2(-24, 18))
	await get_tree().create_timer(0.7).timeout
	print("SHOT after slots=", player.inventory.make_snapshot(),
			" selected=", player.inventory.get_selected())
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/medkit-swap.png"))
	print("SHOT saved ", out, " err=", img.save_png(out),
			" size=", img.get_size())
	get_tree().quit()
