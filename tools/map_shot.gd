extends Node
## Map screenshot harness (mobile resolution).
## Usage: godot --resolution 2400x1080 res://tools/map_shot.tscn -- \
##   phase=island_overview|island_hut|island_lake|island_spawn|\
##         island_south|city_overview|city_boundary|city_avenue|\
##         city_south out=/abs/shot.png
## *_overview / island_hut / island_lake / city_boundary are map-only
## aerials; the rest are real classic gameplay. island_south and
## city_south stand at the south boundary: backdrop ocean / city
## must fill the frame past the shore / roadworks, no grey void.

const PHASES := {
	"island_overview": ["res://scenes/maps/Island.tscn", Vector2(-25, 60), 0.24],
	"island_hut": ["res://scenes/maps/Island.tscn", Vector2(-520, -330), 0.85],
	"island_lake": ["res://scenes/maps/Island.tscn", Vector2(760, 430), 0.8],
	"island_forest": ["res://scenes/maps/Island.tscn", Vector2(-1150, -650), 0.85],
	"city_overview": ["res://scenes/maps/City.tscn", Vector2(0, 0), 0.16],
	"city_boundary": ["res://scenes/maps/City.tscn", Vector2(-3150, -1250), 0.8],
	"desert_overview": ["res://scenes/maps/Desert.tscn", Vector2(0, 0), 0.34],
	"desert_temple": ["res://scenes/maps/Desert.tscn", Vector2(0, -550), 0.85],
	"desert_oasis": ["res://scenes/maps/Desert.tscn", Vector2(1500, 780), 0.85],
	# BR plane-flight ends over Desert (route +-880x+-299 at MAP_ZOOM
	# 0.44): the west/east border ring is in frame here, so the dune
	# backdrop past it must read as continuing desert, not map edge.
	"desert_flight_west": ["res://scenes/maps/Desert.tscn", Vector2(-880, -299), 0.44],
	"desert_flight_east": ["res://scenes/maps/Desert.tscn", Vector2(880, 299), 0.44],
}


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "island_overview"))
	var out := str(args.get("out", "/tmp/map-shot.png"))
	if PHASES.has(phase):
		var spec: Array = PHASES[phase]
		var map: Node = load(spec[0]).instantiate()
		add_child(map)
		# Hide placed zombies so aerials show the map itself.
		for child in map.get_children():
			if child.name.begins_with("Zombie"):
				child.visible = false
		var camera := Camera2D.new()
		camera.position = spec[1]
		camera.zoom = Vector2(spec[2], spec[2])
		add_child(camera)
		camera.make_current()
		await get_tree().create_timer(0.6).timeout
	else:
		SettingsManager.control_mode = "mobile"
		GameState.current_level = 3 if phase.begins_with("desert") else (2 if phase.begins_with("city") else 1)
		GameState.current_mode = "battle_royale" if phase == "desert_royale_loot" else "classic"
		var game: Node = load("res://scenes/Game.tscn").instantiate()
		add_child(game)
		get_tree().current_scene = game
		await get_tree().create_timer(0.6).timeout
		var player: Node2D = get_tree().get_first_node_in_group("player")
		var stands := {
			# West avenue exit facing the roadworks boundary.
			"city_avenue": Vector2(-3050, -625),
			# South avenue exit: roadworks, then backdrop city.
			"city_south": Vector2(-625, 1560),
			# South shore: beach, sea, backdrop ocean to horizon.
			"island_south": Vector2(25, 1270),
			# Lake shore: lily/foam/shallow water tiles in frame
			# through the real Game scene (winter swap applies).
			"island_lake_game": Vector2(560, 430),
		# Hut: bark wall/window + dirt tiles in frame
		# through the real Game scene (winter swap).
		"island_hut_game": Vector2(-520, -330),
			"desert_temple_game": Vector2(25, -350),
			# BR: pulled-in NW portal end + chest just inside the zone ring.
			"desert_royale_loot": Vector2(-1100, -620),
		}
		if phase == "desert_royale_loot":
			# Skip the plane cutscene: land instantly, then stand by the loot.
			for node in game.find_children("*", "BrDrop", true, false):
				node.call("_land")
			await get_tree().create_timer(0.3).timeout
		if stands.has(phase) and player != null:
			player.global_position = stands[phase]
			player.camera.reset_smoothing()
			await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out)
	print("MAPSHOT ", phase, " saved ", out, " err=", err,
			" size=", img.get_size(),
			" draw_calls=",
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
