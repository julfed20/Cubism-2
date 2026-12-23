extends Node
## Play-test harness: upgrade shop with all six branches.
## Usage: godot --resolution 2400x1080 res://tools/shop_shot.tscn -- out=/abs/shot.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	TranslationServer.set_locale("ru")
	# Display-only state; nothing is bought or saved here.
	GameState.coins = 1234
	GameState.upgrades = {"vitality": 3, "power": 2, "speed": 4,
			"dash": 1, "magnet": 0, "toughness": 5}
	var shop: Node = load("res://scenes/Shop.tscn").instantiate()
	add_child(shop)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/shop.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
