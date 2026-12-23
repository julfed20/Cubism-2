extends Node
## Play-test harness: Settings scrolled to the analytics opt-out toggle
## and privacy text.
## Usage: godot --resolution 2400x1080 res://tools/settings_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	TranslationServer.set_locale("ru")
	var settings: Node = load("res://scenes/Settings.tscn").instantiate()
	add_child(settings)
	await get_tree().create_timer(0.8).timeout
	var scroll := settings.get_node("Scroll") as ScrollContainer
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/settings.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
