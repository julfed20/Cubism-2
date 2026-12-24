extends Node
## Owner playtest 2026-12-24 proof harness: tutorial -> Classic in
## the same scene, then a zombie bite and two boss bat swings next
## to the hero. Captures the second swing frame by frame (the one
## that used to freeze bat-down) with HP dropping on the HUD.
## Usage: godot --resolution 2400x1080 \
##   res://tools/boss_damage_shot.tscn -- out_dir=/abs/dir

var _out_dir: String = "/tmp/boss_damage_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false
	GameState.onboarding_stage = GameState.STAGE_TUTORIAL
	GameState._launch_stage = GameState.STAGE_TUTORIAL
	GameState._onboarding_advanced = false
	GameState._tutorial_pending = true
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(1.2).timeout
	var player: GamePlayer = game.call("_find_player", 1)
	print("boss_damage_shot tutorial shield left=",
			player.shield_seconds_left(), " hp=", player.hp)
	game.get_node("HUD").call("finish_tutorial", false)
	await get_tree().process_frame
	print("boss_damage_shot graduated shield left=",
			player.shield_seconds_left(), " wave=", game.wave_number)
	game.set("_wave_pending_spawns", 0)
	game.set("_wave_intermission_timer", 9999.0)
	await get_tree().create_timer(3.4).timeout
	print("boss_damage_shot grace over shield left=",
			player.shield_seconds_left(), " hp=", player.hp)
	var entities: Node2D = game.get_node("MapContainer/Entities")

	# Zombie bite in the graduated Classic scene.
	var biter: GameZombie = game.call("_make_wave_zombie",
			"shot_biter", player.global_position + Vector2(55, 0),
			500.0, 0.0, false, 10.0)
	entities.add_child(biter, true)
	var guard: int = 0
	while not biter.is_winding_up and guard < 300:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.18).timeout
	await _shot("01-zombie-bite-windup-2400x1080.png")
	await get_tree().create_timer(0.6).timeout
	print("boss_damage_shot after bite hp=", player.hp)
	await _shot("02-zombie-bite-landed-2400x1080.png")
	biter.queue_free()
	await get_tree().physics_frame

	# Boss bat: first swing lands, second swing captured in motion.
	player.velocity = Vector2.ZERO
	player.set("knockback_velocity", Vector2.ZERO)
	player.set("_invuln_timer", 0.0)
	var boss: GameZombie = game.call("_make_wave_zombie",
			"shot_boss", player.global_position + Vector2(120, 0),
			620.0, 0.0, false, 25.0, true)
	entities.add_child(boss, true)
	guard = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
			and guard < 300:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(1.0).timeout
	print("boss_damage_shot after first bat hp=", player.hp)
	guard = 0
	while guard < 400:
		player.velocity = Vector2.ZERO
		player.set("knockback_velocity", Vector2.ZERO)
		player.global_position = boss.global_position + Vector2(120, 0)
		if boss.boss_action_code == GameZombie.BOSS_ACTION_BAT_WINDUP:
			break
		await get_tree().physics_frame
		guard += 1
	print("boss_damage_shot second windup frame=",
			boss.animated_sprite.frame,
			" playing=", boss.animated_sprite.is_playing(),
			" hp=", player.hp)
	for i: int in 6:
		await _shot("03-boss-second-swing-%d-2400x1080.png" % i)
		await get_tree().create_timer(0.16).timeout
	print("boss_damage_shot after second bat hp=", player.hp)
	await _shot("04-boss-second-swing-landed-2400x1080.png")
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("boss_damage_shot saved ", path, " size=", img.get_size())
