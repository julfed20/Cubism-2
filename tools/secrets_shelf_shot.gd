extends Node
## Play-test harness: secrets shelf on the contracts screen, one
## secret found + one locked, then the full shelf.
## Usage: godot --resolution 2400x1080 res://tools/secrets_shelf_shot.tscn -- out=/abs/secrets


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	print("SHOT saved ", path, " err=", image.save_png(path),
			" size=", image.get_size())


func _ready() -> void:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var prefix := str(args.get("out", "/tmp/secrets"))
	TranslationServer.set_locale("ru")
	GameState.secrets_found = {"chest_keeper": true}
	var screen: Node = load("res://scenes/Contracts.tscn").instantiate()
	add_child(screen)
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-one-found.png")
	screen.queue_free()
	await get_tree().create_timer(0.2).timeout
	GameState.secrets_found = {"chest_keeper": true, "dark_hunter": true}
	screen = load("res://scenes/Contracts.tscn").instantiate()
	add_child(screen)
	await get_tree().create_timer(0.8).timeout
	await _save(prefix + "-full.png")
	print("SHOT shelf count=", GameState.secrets_found_count())
	get_tree().quit()
