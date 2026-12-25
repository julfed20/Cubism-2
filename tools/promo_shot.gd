extends Node
## ROOTRING promo screenshot harness: stages real gameplay close-ups
## (koryagi ring around the hero, boss bat windup) with a zoomed
## camera so characters read large, like mobile store screenshots.
## Everything on screen is the real Game scene, real sprites/HUD;
## only enemy placement, wave number and camera zoom are staged.
## Usage: xvfb-run godot --path . --resolution 2400x1080 \
##   res://tools/promo_shot.tscn -- phase=ring|boss out=/abs/shot.png
## Add --no-winter-event for the warm-season variant.

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "ring"))
	var out := str(args.get("out", "/tmp/promo-shot.png"))
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	GameState.current_level = 1
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(1.6).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	if player == null:
		push_error("promo_shot: local player not found")
		get_tree().quit(1)
		return
	var initial_enemies := get_tree().get_nodes_in_group("enemy")
	player.set("_shield_timer", 30.0)
	var entities: Node2D = game.get_node("MapContainer/Entities")
	if phase == "boss":
		game.wave_number = 5
		game.match_status = "BOSS! Wave 5 — dodge the stones!"
		var boss: GameZombie = game._make_wave_zombie("promo_boss",
				player.global_position + Vector2(215, 10),
				game.boss_hp(5, false), game.boss_speed(), false,
				game.boss_bat_damage(5), true)
		entities.add_child(boss, true)
		_add_koryaga(game, entities, player, Vector2(-215, 70), "promo_w1")
		_add_koryaga(game, entities, player, Vector2(-150, -120),
				"promo_w2")
		player.camera.zoom = Vector2(2.0, 2.0)
		player.camera.reset_smoothing()
		await get_tree().create_timer(0.7).timeout
		boss.global_position = player.global_position + Vector2(215, 40)
		boss.speed = 0.0
		boss.set("_throw_cooldown", 99.0)
		boss.set("_can_attack", true)
		var guard: int = 0
		while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
				and guard < 300:
			await get_tree().physics_frame
			guard += 1
		await get_tree().create_timer(0.38).timeout
	else:
		game.wave_number = 7
		game.match_status = "Wave 7 — hold the ring!"
		# Ring of koryagi closing in: walkers, runners, a spitter and
		# a shieldbearer, varied radius so it reads as a real horde.
		var ring := [
			[Vector2(-200, -110), false, false, false],
			[Vector2(20, -155), false, false, false],
			[Vector2(230, -115), true, false, false],
			[Vector2(270, 30), false, false, false],
			[Vector2(150, 125), false, false, false],
			[Vector2(-40, 140), true, false, false],
			[Vector2(-230, 90), false, true, false],
			[Vector2(-275, -25), false, false, false],
		]
		var i: int = 0
		for entry in ring:
			_add_koryaga(game, entities, player, entry[0],
					"promo_ring_%d" % i, entry[1], entry[2], entry[3])
			i += 1
		player.camera.zoom = Vector2(2.2, 2.2)
		player.camera.reset_smoothing()
		await get_tree().create_timer(0.55).timeout
	for node in initial_enemies:
		if is_instance_valid(node):
			(node as Node).queue_free()
	if phase == "boss":
		game.match_status = "BOSS! Wave 5 — dodge the stones!"
	else:
		game.match_status = "Wave 7 — hold the ring!"
	# The staging shield tints the hero cyan (player._process_hurt);
	# drop it before the capture so store shots show his real warm
	# face instead of a greenish one (observed 2026-12-25).
	player.set("_shield_timer", 0.0)
	player.modulate = Color.WHITE
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out)
	print("PROMOSHOT ", phase, " saved ", out, " err=", err,
			" size=", img.get_size())
	get_tree().quit()


func _add_koryaga(game: Node, entities: Node2D, player: GamePlayer,
		offset: Vector2, zombie_id: String, is_runner: bool = false,
		is_spitter: bool = false, is_shieldbearer: bool = false) -> void:
	var zombie: GameZombie = game._make_wave_zombie(zombie_id,
			player.global_position + offset, 60.0, 26.0, is_runner,
			10.0, false, is_spitter, false, is_shieldbearer)
	entities.add_child(zombie, true)
