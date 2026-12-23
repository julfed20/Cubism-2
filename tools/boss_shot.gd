extends Node
## Zombie boss play-test harness: loads the real Game scene
## (classic, mobile controls), spawns the boss next to the hero and
## captures it walking toward the hero (leg cycle), the stone throw
## (ring + stone in flight, boss HP bar) and the raised-bat windup.
## Usage: godot --resolution 2400x1080 res://tools/boss_shot.tscn -- \
##   out_dir=/abs/dir

var _out_dir: String = "/tmp/boss_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	var inst: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(inst)
	get_tree().current_scene = inst
	await get_tree().create_timer(1.6).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	if player == null:
		push_error("boss_shot: local player not found")
		get_tree().quit(1)
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		(node as Node).queue_free()
	player.set("_shield_timer", 30.0)
	inst.wave_number = 5
	inst.match_status = "BOSS! Wave 5 — dodge the stones!"
	var entities: Node2D = inst.get_node("MapContainer/Entities")
	var boss: GameZombie = inst._make_wave_zombie("boss_wave5",
			player.global_position + Vector2(380, -20),
			inst.boss_hp(5, false), inst.boss_speed(), false,
			inst.boss_bat_damage(5), true)
	entities.add_child(boss, true)
	# Walking toward the hero: four shots across the leg cycle.
	boss.set("_throw_cooldown", 99.0)
	for i: int in 4:
		await get_tree().create_timer(0.31).timeout
		await _shot("boss-walk-%d-2400x1080.png" % i)
	boss.global_position = player.global_position + Vector2(380, -20)
	boss.speed = 0.0
	boss.set("_throw_cooldown", 0.15)
	# Stone in flight over its landing ring.
	var guard: int = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_THROW_WINDUP \
			and guard < 300:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(1.05).timeout
	await _shot("boss-stone-throw-2400x1080.png")
	# Raised bat up close.
	await get_tree().create_timer(1.4).timeout
	boss.global_position = player.global_position + Vector2(215, 10)
	boss.set("_throw_cooldown", 99.0)
	boss.set("_can_attack", true)
	guard = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
			and guard < 300:
		await get_tree().physics_frame
		guard += 1
	await get_tree().create_timer(0.38).timeout
	await _shot("boss-bat-windup-2400x1080.png")
	print("boss_shot hp=", boss.hp, "/", boss.max_hp,
			" scale=", boss.animated_sprite.scale)
	get_tree().quit()


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("boss_shot saved ", path, " size=", img.get_size())
