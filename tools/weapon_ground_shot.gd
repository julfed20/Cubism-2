extends Node
## Play-test harness: every weapon lying on the ground next to the hero
## (pistol / SMG above, shotgun / rifle below, medkit + ammo for scale),
## so ground-loot proportions can be judged at mobile resolution.
## Usage: godot --resolution 2400x1080 res://tools/weapon_ground_shot.tscn -- out=/abs/shot.png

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
	var origin: Vector2 = player.global_position
	var layout := {
		"pistol": Vector2(-210, -110),
		"smg": Vector2(210, -110),
		"shotgun": Vector2(-210, 120),
		"rifle": Vector2(210, 120),
		"medkit": Vector2(-360, 10),
		"ammo_rifle": Vector2(360, 10),
	}
	for item_id in layout:
		var pickup: GamePickup = game.call("spawn_pickup", item_id, 1,
				origin + layout[item_id])
		await get_tree().process_frame
		var sprite := pickup.get_node("Sprite2D") as Sprite2D
		print("SHOT ", item_id, " texture=", sprite.texture.get_size(),
				" scale=", sprite.scale,
				" drawn=", sprite.texture.get_size() * sprite.scale.x)
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/weapon_ground.png"))
	print("SHOT saved ", out, " err=", img.save_png(out), " size=", img.get_size())
	get_tree().quit()
