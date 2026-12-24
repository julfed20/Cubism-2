extends Node
## Play-test harness: tar-bomb aim preview, boss stone telegraph,
## spitter aim line (audit shots for ranged-attack telegraphs).
## Usage: godot --resolution 2400x1080 res://tools/aim_telegraphs_shot.tscn -- out=/abs/aim


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	entities.add_child(zombie)
	zombie.global_position = at
	zombie.speed = 0.0
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/aim"))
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
	var entities: Node = game.get_node("MapContainer/Entities")
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	player.set("_invuln_timer", 60.0)

	# 1. Tar bomb selected: arc + landing ring before the throw.
	var landing: Vector2 = game.call("throw_preview_for", player,
			"tar_bomb", Vector2.RIGHT)["landing"]
	_zombie(entities, landing, "AimShotCentre")
	_zombie(entities, landing + Vector2(96, 52), "AimShotEdge")
	player.inventory.add_item("tar_bomb", 1)
	var slot: int = -1
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "tar_bomb":
			slot = index
	player.select_inventory_slot(slot)
	player.set("_mobile_aim_direction", Vector2.RIGHT)
	await get_tree().create_timer(0.4).timeout
	var preview_node: Node2D = player.get_node_or_null("ThrowPreview") as Node2D
	print("SHOT preview node=", preview_node,
			" showing=", preview_node.call("is_showing") if preview_node else "?",
			" landing=", preview_node.call("landing_position") if preview_node else "?",
			" radius=", preview_node.call("preview_radius") if preview_node else "?",
			" selected=", player.inventory.get_selected(),
			" player_pos=", player.global_position)
	await _save(prefix + "-tar-preview.png")

	# 2. Boss stone windup: arc + landing ring on the hero.
	player.select_inventory_slot(0)
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	var boss: GameZombie = _zombie(entities,
			player.global_position + Vector2(-430, 0), "AimShotBoss")
	boss.is_boss = true
	boss.hunts_always = true
	boss.call("_apply_boss_look")
	boss.set("_can_attack", true)
	player.velocity = Vector2.ZERO
	boss.call("_boss_throw_attack", player)
	await get_tree().create_timer(0.35).timeout
	await _save(prefix + "-boss-stone.png")
	await get_tree().create_timer(1.6).timeout
	boss.queue_free()
	await get_tree().create_timer(0.3).timeout

	# 3. Spitter windup (existing telegraph, audit shot).
	var spitter: GameZombie = _zombie(entities,
			player.global_position + Vector2(-420, 0), "AimShotSpitter")
	spitter.is_spitter = true
	spitter.hunts_always = true
	spitter.call("_apply_spitter_look")
	spitter.set("_can_attack", true)
	player.velocity = Vector2.ZERO
	spitter.call("_spitter_attack", player)
	await get_tree().create_timer(0.35).timeout
	await _save(prefix + "-spitter.png")
	get_tree().quit()
