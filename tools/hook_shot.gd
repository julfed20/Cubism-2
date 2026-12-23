extends Node
## Play-test harness: the instant-action hook exactly as a new player
## meets it -- staged launch, zombie ring closing in, hero firing the
## SMG into it. This is the screenshot the store page promises.
## Usage: godot --resolution 2400x1080 res://tools/hook_shot.tscn -- out=/abs/shot.png [locale=en]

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
	GameState._instant_action_pending = true
	TranslationServer.set_locale(str(args.get("locale", "ru")))
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	# Let the ring close for a beat so the shot reads as a fight
	# already happening, not a spawn diagram.
	await get_tree().create_timer(float(str(args.get("wait", "1.1")))).timeout
	var player: GamePlayer = get_tree().get_first_node_in_group("player") as GamePlayer
	if player == null:
		print("SHOT ERROR: player not found")
		get_tree().quit(1)
		return
	# Aim across the screen at a right-side ring zombie and hold fire
	# into it, so the tracers read in the still.
	var target: GameZombie = null
	var target_score: float = -INF
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and str(node.get("zombie_id")).begins_with("hook_ring_"):
			var delta: Vector2 = (node as Node2D).global_position \
				- player.global_position
			var score: float = delta.x - absf(delta.y) * 0.5
			if delta.x > 120.0 and score > target_score:
				target_score = score
				target = node as GameZombie
	if target != null:
		player.set("_mobile_aim_direction",
			(target.global_position - player.global_position).normalized())
	for i in 5:
		player.shoot()
		await get_tree().create_timer(0.085).timeout
	await get_tree().create_timer(0.04).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/hook.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size(),
		" status=", game.get("match_status"), " wave=", game.get("wave_number"))
	get_tree().quit()
