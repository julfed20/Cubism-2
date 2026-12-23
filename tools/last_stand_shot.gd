extends Node
## Play-test harness: classic match -> lethal hit -> Last Stand mercy
## (1 HP, golden shield, NO announcement text), then screenshot.
## Usage: godot --resolution 2400x1080 res://tools/last_stand_shot.tscn -- out=/abs/shot.png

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
	player.take_damage(999.0, player.global_position + Vector2.LEFT, 0.0)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	print("SHOT hp=", player.hp, " last_stand_active=", player.is_last_stand_active(),
		" available=", player.is_last_stand_available())
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/last-stand.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
