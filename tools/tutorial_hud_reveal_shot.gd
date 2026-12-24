extends Node
## Owner feedback 2026-12-24 shots: the tutorial HUD appears
## gradually, smoothly animated, as each part becomes necessary
## (armor/shop/time panel/inventory/weapon/buttons), and an empty
## magazine on the shooting step reloads automatically for the
## player. One run captures the whole sequence at phone size:
##   xvfb-run godot --resolution 2400x1080 \
##     res://tools/tutorial_hud_reveal_shot.tscn -- out_dir=/abs/dir

var _out_dir: String = "/tmp/tutorial-hud-reveal"


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := _out_dir.path_join(name)
	print("SHOT ", out, " err=", img.save_png(out),
			" size=", img.get_size())


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	_out_dir = str(args.get("out_dir", _out_dir))
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false
	GameState._tutorial_pending = true
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	await get_tree().create_timer(0.8).timeout
	var hud: Node = game.get_node_or_null("HUD")
	if hud == null or not bool(hud.call("is_tutorial_active")):
		print("SHOT ERROR: tutorial not active")
		get_tree().quit(1)
		return
	var player: Node = hud.get("player")
	# 1. Early tutorial: joystick + task words only.
	await _shot("01-early-tutorial-minimal-2400x1080.png")
	# 2. Explore + gameplay necessity: first coins and a looted vest
	# pop the coin plate, inventory and armor plate in; weapon,
	# time panel and shop still wait.
	hud.call("_tutorial_action_done", "move")
	player.set("coins", int(player.get("coins")) + 15)
	player.call("collect_item", "bulletproof_vest")
	await get_tree().create_timer(0.9).timeout
	await _shot("02-explore-armor-coins-inventory-2400x1080.png")
	# 3. Aim step: health/inventory/weapon arrive animated -- frame
	# sequence proves the smooth pop, not a snap.
	hud.call("_tutorial_action_done", "explore")
	await get_tree().create_timer(0.30).timeout
	await _shot("03-aim-weapon-reveal-mid-2400x1080.png")
	await get_tree().create_timer(0.35).timeout
	await _shot("04-aim-weapon-reveal-late-2400x1080.png")
	await get_tree().create_timer(0.6).timeout
	await _shot("05-aim-weapon-settled-2400x1080.png")
	# 4. Empty magazine: the game reloads for the player, visibly.
	player.get("magazine")["smg"] = 0
	hud.call("_update_tutorial")
	await get_tree().create_timer(0.25).timeout
	print("SHOT auto-reload magazine=",
			int(player.get("magazine").get("smg", 0)),
			" count=", int(hud.call("tutorial_auto_reload_count")))
	await _shot("06-auto-reload-for-player-2400x1080.png")
	# 5. Graduation: time/shop/dash/pause cascade into Classic.
	var enemy: Node = game.get("_tutorial_enemy")
	enemy.call("take_damage", 999.0, enemy.get("global_position"), 0.0)
	hud.call("_update_tutorial")
	await get_tree().create_timer(0.75).timeout
	await _shot("07-graduation-cascade-mid-2400x1080.png")
	await get_tree().create_timer(1.3).timeout
	await _shot("08-classic-full-hud-2400x1080.png")
	print("SHOT done step=", hud.call("tutorial_step_name"),
			" tutorial_active=", game.get("tutorial_active"),
			" wave=", game.get("wave_number"))
	get_tree().quit()
