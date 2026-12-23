extends Node
## Play-test harness: tar-bomb blast warning ring, detonation, and the
## scorched crater left after the resin puddle is gone.
## Usage: godot --resolution 2400x1080 res://tools/bomb_shot.tscn -- out=/abs/bomb

func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path), " size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.name = zombie_name
	entities.add_child(zombie)
	zombie.global_position = at
	zombie.speed = 0.0
	zombie.set_physics_process(false)
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/bomb"))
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
	var landing: Vector2 = game.call("_throw_landing_position", player, Vector2.RIGHT, 260.0)
	var centre: GameZombie = _zombie(entities, landing, "BombShotCentre")
	var edge: GameZombie = _zombie(entities, landing + Vector2(100, 34), "BombShotEdge")
	var outside: GameZombie = _zombie(entities, landing + Vector2(158, -28), "BombShotOutside")
	player.inventory.add_item("tar_bomb", 1)
	var slot: int = -1
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "tar_bomb":
			slot = index
	player.select_inventory_slot(slot)
	await get_tree().create_timer(0.25).timeout
	game.call("throw_resin_bomb", player, Vector2.RIGHT, slot)
	await get_tree().create_timer(0.24).timeout
	await _save(prefix + "-zone.png")
	await get_tree().create_timer(0.55).timeout
	await _save(prefix + "-explosion.png")
	print("SHOT hp centre=", centre.hp, " edge=", edge.hp, " outside=", outside.hp,
		" player=", player.hp)
	await get_tree().create_timer(1.25).timeout
	await _save(prefix + "-resin-scorch.png")
	# Fast-forward only the ground effects to prove the crater outlives resin.
	for entity: Node in entities.get_children():
		if entity is ResinPatch:
			(entity as ResinPatch)._process(7.0)
		elif entity is GameBombExplosion:
			(entity as GameBombExplosion)._process(7.0)
	await get_tree().create_timer(0.2).timeout
	await _save(prefix + "-scorch.png")
	get_tree().quit()
