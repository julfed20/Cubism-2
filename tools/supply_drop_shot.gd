extends Node
## Play-test harness: supply-drop event -- parachute crate falling
## to its landing ring beside a zombie pack, then landed with the
## shrinking timer arc.
## Usage: godot --resolution 2400x1080 res://tools/supply_drop_shot.tscn -- out=/abs/supply


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.name = zombie_name
	zombie.hunts_always = true
	zombie.speed = 0.0
	entities.add_child(zombie)
	zombie.global_position = at
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/supply"))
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
	var centre: Vector2 = player.global_position
	player.set("_invuln_timer", 60.0)
	game.set("wave_number", 11)
	var crate_at: Vector2 = centre + Vector2(360, -40)
	game.call("_spawn_supply_drop", crate_at)
	game.set("match_status", "Supply drop! Race to the crate!")
	_zombie(entities, crate_at + Vector2(-150, 90), "SupplyShotA")
	_zombie(entities, crate_at + Vector2(170, 60), "SupplyShotB")
	_zombie(entities, centre + Vector2(-340, 80), "SupplyShotC")
	await get_tree().create_timer(2.4).timeout
	await _save(prefix + "-falling.png")
	# Landed: jump the crate clock to just after touchdown.
	var crate: Node = game.get("_supply_drop")
	if crate != null:
		crate.set("_age", 4.2)
		crate.set("landed", true)
	await get_tree().create_timer(0.4).timeout
	await _save(prefix + "-landed.png")
	print("SHOT crate=", crate != null)
	get_tree().quit()
