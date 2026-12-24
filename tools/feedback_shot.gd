extends Node
## Owner feedback 2026-12-24 shots: seamless tutorial->wave 1,
## medkit path/slot, caravan guide, radio operators + scream chain,
## gun slot highlight. godot --resolution 2400x1080
## res://tools/feedback_shot.tscn -- out=/abs.png mode=seamless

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
	GameState.tutorial_done = false
	GameState._tutorial_pending = true
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	await get_tree().create_timer(0.6).timeout
	var hud: Node = game.get_node("HUD")
	var mode := str(args.get("mode", "seamless"))
	var player: Node = hud.get("player")
	if mode == "weapon":
		hud.call("_tutorial_action_done", "move")
		hud.call("_tutorial_action_done", "explore")
		player.inventory.add_item("medkit", 1)
		for i in range(player.inventory.max_slots):
			if str(player.inventory.get_slot(i).get("id", "")) == "medkit":
				player.inventory.selected_slot = i
		await get_tree().create_timer(0.5).timeout
	elif mode == "seamless":
		hud.call("_tutorial_action_done", "move")
		hud.call("_tutorial_action_done", "explore")
		var enemy: Node = game.get("_tutorial_enemy")
		enemy.call("take_damage", 999.0, enemy.get("global_position"), 0.0)
		await get_tree().create_timer(3.2).timeout
	else:
		# Finish tutorial instantly, then stage the moment.
		hud.call("finish_tutorial")
		await get_tree().create_timer(0.3).timeout
		game.set("_wave_pending_spawns", 0)
		if mode == "medkit_chest":
			player.hp = 25.0
			hud.call("show_medkit_lesson")
			await get_tree().create_timer(0.6).timeout
		elif mode == "medkit_slot":
			player.inventory.add_item("medkit", 1)
			player.hp = 25.0
			hud.call("show_medkit_lesson")
			await get_tree().create_timer(0.6).timeout
		elif mode == "caravan":
			var caravan: Node = load("res://scenes/objects/Zombie.tscn").instantiate()
			caravan.set("is_caravan", true)
			caravan.set("zombie_id", "caravan_shot")
			caravan.set("global_position",
					player.get("global_position") + Vector2(1500, -500))
			game.get_node("MapContainer/Entities").add_child(caravan)
			await get_tree().create_timer(0.6).timeout
		elif mode == "radio":
			var base: Vector2 = player.get("global_position")
			for i in range(7):
				var z: Node = load("res://scenes/objects/Zombie.tscn").instantiate()
				z.set("zombie_id", "shot_%d" % i)
				if i == 0:
					z.set("is_spy", true)
					z.set("is_spy_scout", true)
					z.set("global_position", base + Vector2(420, -160))
				elif i == 1:
					z.set("is_spy", true)
					z.set("global_position", base + Vector2(760, 120))
				else:
					z.set("global_position", base + Vector2(
							650.0 + float(i % 3) * 130.0,
							-120.0 + float(i) * 80.0))
				game.get_node("MapContainer/Entities").add_child(z)
			await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/feedback.png"))
	print("SHOT saved ", out, " err=", img.save_png(out),
			" size=", img.get_size(), " mode=", mode)
	get_tree().quit()
