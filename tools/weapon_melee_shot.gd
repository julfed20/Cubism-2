extends Node
## Play-test harness: empty shotgun swung as a weapon at a zombie,
## captured at windup / strike / follow-through.
## Usage: godot --resolution 2400x1080 res://tools/weapon_melee_shot.tscn -- out=/abs/prefix

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	SettingsManager.control_mode = "mobile"
	GameState.current_mode = "classic"
	TranslationServer.set_locale("ru")
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(2.0).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	# Empty shotgun in hand, zombie right in front of the hero.
	player.inventory.add_item("shotgun")
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "shotgun":
			player.select_inventory_slot(index)
	player.magazine["shotgun"] = 0
	player.global_position += Vector2(260, 260)
	player._mobile_aim_direction = Vector2.RIGHT
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	game.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(105, 0)
	zombie.set_physics_process(false)
	await get_tree().create_timer(0.3).timeout
	player._mobile_aim_direction = Vector2.RIGHT
	# Deterministic phases: software rendering frame times vary too
	# much to catch a 0.43 s swing by wall-clock timers.
	player.set_process(false)
	player.melee_attack()
	var prefix := str(args.get("out", "/tmp/weapon-melee"))
	var phases: Array = [[0.24, "windup"], [0.30, "strike"], [0.26, "follow"]]
	for phase in phases:
		player.body_sprite.rotation = 0.0
		player.body_sprite.position = player._body_base_position
		player._update_weapon_swing(player._swing_duration * float(phase[0]))
		if str(phase[1]) == "strike":
			player._start_melee_slash(Vector2.RIGHT, player._swing_side)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var out := "%s-%s.png" % [prefix, str(phase[1])]
		print("SHOT saved ", out, " err=", img.save_png(out),
			" zombie_hp=", zombie.hp,
			" gun_angle=", snappedf(player.weapon_pivot.rotation, 0.01),
			" gun_x=", snappedf(player.weapon_sprite.position.x, 0.1),
			" gun_scale=", snappedf(player.weapon_sprite.scale.x, 0.01))
	get_tree().quit()
