extends Node
## Play-test harness: Echo Beacon pulse stunning the zombies around the
## hero in classic mode (the mode where it used to do nothing).
## Usage: godot --resolution 2400x1080 res://tools/echo_shot.tscn -- out=/abs/echo

func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path), " size=", image.get_size())


func _zombie(entities: Node, at: Vector2, zombie_name: String) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	zombie.name = zombie_name
	entities.add_child(zombie)
	zombie.global_position = at
	return zombie


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/echo"))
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
	var centre: Vector2 = player.global_position
	var zombies: Array[GameZombie] = [
		_zombie(entities, centre + Vector2(150, -40), "EchoShotA"),
		_zombie(entities, centre + Vector2(-170, 30), "EchoShotB"),
		_zombie(entities, centre + Vector2(60, 170), "EchoShotC"),
	]
	player.inventory.add_item("pulse_beacon", 1)
	var slot: int = -1
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "pulse_beacon":
			slot = index
	player.select_inventory_slot(slot)
	await get_tree().create_timer(0.3).timeout
	await _save(prefix + "-before.png")
	player.call("_use_pulse_beacon", slot)
	await get_tree().create_timer(0.35).timeout
	await _save(prefix + "-stunned.png")
	for zombie: GameZombie in zombies:
		print("SHOT zombie ", zombie.name, " stunned=", zombie.is_echo_stunned(),
			" timer=", zombie._echo_stun_timer)
	await get_tree().create_timer(0.5).timeout
	await _save(prefix + "-stunned-2.png")
	get_tree().quit()
