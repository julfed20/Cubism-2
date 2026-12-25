extends Node
## Isometric 3D obstacles screenshot harness (owner 2026-12-25).
## Usage: godot --resolution 2400x1080 \
##   res://tools/iso_obstacles_shot.tscn -- \
##   level=1 winter=1 out=/abs/shot.png
## Teleports the hero into the densest iso-object cluster of the
## map, with a koryaga beside him, and saves one frame.


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	WinterTheme.force_override = int(args.get("winter", "0"))
	if WinterTheme.force_override == 1:
		WinterEvent.arm()  # out-of-season screenshots
	# Summer shots pass --no-winter-event so the WinterEvent
	# autoload (date-driven, December) never arms.
	SettingsManager.control_mode = "mobile"
	GameState.current_level = int(args.get("level", "1"))
	GameState.current_mode = "classic"
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(1.2).timeout
	var player: Node2D = get_tree().get_first_node_in_group("player")
	var iso := get_tree().get_nodes_in_group("iso_obstacles")
	print("ISOSHOT level=", GameState.current_level,
		" winter=", WinterTheme.is_active(),
		" iso_objects=", iso.size(), " player=", player != null)
	if player == null or iso.is_empty():
		get_tree().quit(1)
		return
	# Densest cluster: object with most neighbours within 420 px.
	var best: Node2D = iso[0]
	var best_count := -1
	for node: Node in iso:
		var at := (node as Node2D).global_position
		var count := 0
		for other: Node in iso:
			if at.distance_to((other as Node2D).global_position) < 420.0:
				count += 1
		if count > best_count:
			best_count = count
			best = node as Node2D
	# Hero just south-west of the cluster centre, koryaga beside.
	player.global_position = best.global_position + Vector2(-90, 70)
	if player.get("camera") != null:
		player.camera.reset_smoothing()
	var entities: Node = game.get_node("MapContainer/Entities")
	for node: Node in entities.get_children():
		if node is GameZombie:
			node.queue_free()
	await get_tree().create_timer(0.3).timeout
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
		.instantiate() as GameZombie
	entities.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(190, 30)
	zombie.speed = 0.0
	player.set("_invuln_timer", 60.0)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var out := str(args.get("out", "/tmp/iso-shot.png"))
	print("ISOSHOT cluster=", best_count, " at=", best.global_position,
		" draw_calls=", Performance.get_monitor(
			Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" saved ", out, " err=", image.save_png(out),
		" size=", image.get_size())
	get_tree().quit()
