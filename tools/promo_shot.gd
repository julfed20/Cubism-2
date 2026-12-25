extends Node
## ROOTRING promo screenshot harness: stages real gameplay close-ups
## (koryagi ring around the hero, boss bat windup) with a zoomed
## camera so characters read large, like mobile store screenshots.
## Everything on screen is the real Game scene, real sprites/HUD;
## only enemy placement, wave number and camera zoom are staged.
## Usage: xvfb-run godot --path . --resolution 2400x1080 \
##   res://tools/promo_shot.tscn -- phase=ring|boss out=/abs/shot.png
## Add --no-winter-event for the warm-season variant. Portrait
## 1080x1920 needs zoom=3.4 (ring) / zoom=3.0 camx=70 (boss):
## the stretch scales by width, so the landscape zoom leaves the
## hero tiny in portrait (observed 2026-12-25).

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2:
			args[parts[0]] = parts[1]
	var phase := str(args.get("phase", "ring"))
	var out := str(args.get("out", "/tmp/promo-shot.png"))
	var zoom_override := float(args.get("zoom", "0"))
	var camx := float(args.get("camx", "0"))
	var camy := float(args.get("camy", "0"))
	# compact scales staging offsets (portrait width crops the
	# landscape ring/boss distances).
	var compact := float(args.get("compact", "1"))
	SettingsManager.control_mode = "mobile"
	# A first-time context tip (dash vs boss windup) darkens the
	# whole frame with an arrow; store shots show a veteran run.
	# Set the dict directly so no progress file is written.
	for tip_id in ["dash_boss", "dash_runner", "dash_spitter",
			"dash_exploder", "storm", "eclipse", "reload",
			"reload_empty", "shield_flank", "low_hp"]:
		GameState.context_tips_done[tip_id] = true
	GameState.current_mode = "classic"
	GameState.current_level = 1
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	add_child(game)
	get_tree().current_scene = game
	await get_tree().create_timer(1.6).timeout
	var player: GamePlayer = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).is_local:
			player = node as GamePlayer
	if player == null:
		push_error("promo_shot: local player not found")
		get_tree().quit(1)
		return
	# Spawn is random and often lands by the shore/walls, which
	# fills portrait frames with water and square wall tiles.
	# Stage on the most open ground the map offers instead: grid
	# search scoring clear points around each candidate.
	var best_spot := player.global_position
	var best_score := -100000
	for gx in range(-12, 13):
		for gy in range(-12, 13):
			var cand := Vector2(gx * 90.0, gy * 90.0)
			if not game._is_spawn_point_clear(cand):
				continue
			var score := 0
			for ox in range(-6, 7):
				for oy in range(-6, 7):
					# Grass surface only: stone/wood floors count
					# as "clear" for spawning but read as square
					# wall tiles in a store shot.
					if _is_grass(game,
							cand + Vector2(ox * 90.0, oy * 90.0)):
						score += 1
					elif abs(oy) <= 3:
						# Non-grass inside the landscape frame (house
						# floor at the left edge, 2026-12-26 reshoot)
						# must outweigh extra grass outside it.
						score -= 12
			if score > best_score:
				best_score = score
				best_spot = cand
	print("PROMOSHOT spot ", best_spot, " score ", best_score)
	player.global_position = best_spot
	player.camera.reset_smoothing()
	await get_tree().physics_frame
	var initial_enemies := get_tree().get_nodes_in_group("enemy")
	player.set("_shield_timer", 30.0)
	var entities: Node2D = game.get_node("MapContainer/Entities")
	if phase == "boss":
		game.wave_number = 5
		game.match_status = "BOSS! Wave 5 — dodge the stones!"
		var boss: GameZombie = game._make_wave_zombie("promo_boss",
				player.global_position + Vector2(215, 10) * compact,
				game.boss_hp(5, false), game.boss_speed(), false,
				game.boss_bat_damage(5), true)
		entities.add_child(boss, true)
		_add_koryaga(game, entities, player, Vector2(-215, 70) * compact, "promo_w1")
		_add_koryaga(game, entities, player,
				Vector2(-150, -120) * compact, "promo_w2")
		var bz := zoom_override if zoom_override > 0.0 else 2.0
		player.camera.zoom = Vector2(bz, bz)
		player.camera.offset = Vector2(camx, camy)
		player.camera.reset_smoothing()
		await get_tree().create_timer(0.7).timeout
		boss.global_position = player.global_position + Vector2(215, 40) * compact
		boss.speed = 0.0
		boss.set("_throw_cooldown", 99.0)
		boss.set("_can_attack", true)
		var guard: int = 0
		while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
				and guard < 300:
			await get_tree().physics_frame
			guard += 1
		await get_tree().create_timer(0.38).timeout
	else:
		game.wave_number = 7
		game.match_status = "Wave 7 — hold the ring!"
		# Ring of koryagi closing in: walkers, runners, a spitter and
		# a shieldbearer, varied radius so it reads as a real horde.
		var ring := [
			[Vector2(-200, -110), false, false, false],
			[Vector2(20, -155), false, false, false],
			[Vector2(230, -115), true, false, false],
			[Vector2(270, 30), false, false, false],
			[Vector2(150, 125), false, false, false],
			[Vector2(-40, 140), true, false, false],
			[Vector2(-230, 90), false, true, false],
			[Vector2(-275, -25), false, false, false],
		]
		var i: int = 0
		for entry in ring:
			_add_koryaga(game, entities, player, entry[0] * compact,
					"promo_ring_%d" % i, entry[1], entry[2], entry[3])
			i += 1
		var rz := zoom_override if zoom_override > 0.0 else 2.2
		player.camera.zoom = Vector2(rz, rz)
		player.camera.offset = Vector2(camx, camy)
		player.camera.reset_smoothing()
		await get_tree().create_timer(0.55).timeout
	for node in initial_enemies:
		if is_instance_valid(node):
			(node as Node).queue_free()
	if phase == "boss":
		game.match_status = "BOSS! Wave 5 — dodge the stones!"
	else:
		game.match_status = "Wave 7 — hold the ring!"
	# The staging shield tints the hero cyan (player._process_hurt);
	# drop it before the capture so store shots show his real warm
	# face instead of a greenish one (observed 2026-12-25).
	# Portal countdown toast is staging noise in a store shot; the
	# HUD re-shows it every update but never resets modulate, so
	# fade it out instead of hiding (harness only).
	var toast := game.find_child("PortalToast", true, false)
	if toast != null:
		(toast as CanvasItem).modulate = Color(1, 1, 1, 0)
	player.set("_shield_timer", 0.0)
	player.modulate = Color.WHITE
	# Staging enemies may have chewed the hero during the wait;
	# a store shot starts at full HP.
	player.heal(9999.0)
	await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out)
	print("PROMOSHOT ", phase, " saved ", out, " err=", err,
			" size=", img.get_size())
	get_tree().quit()


func _add_koryaga(game: Node, entities: Node2D, player: GamePlayer,
		offset: Vector2, zombie_id: String, is_runner: bool = false,
		is_spitter: bool = false, is_shieldbearer: bool = false) -> void:
	var zombie: GameZombie = game._make_wave_zombie(zombie_id,
			player.global_position + offset, 60.0, 26.0, is_runner,
			10.0, false, is_spitter, false, is_shieldbearer)
	# Frozen staging: walkers otherwise reach the hero during the
	# boss-windup wait and the shot catches a red hurt flash.
	zombie.speed = 0.0
	entities.add_child(zombie, true)


func _is_grass(game: Node, world_position: Vector2) -> bool:
	var tilemap := get_tree().get_first_node_in_group(
			"ground_tiles") as TileMapLayer
	if tilemap == null or tilemap.tile_set == null:
		return game._is_spawn_point_clear(world_position)
	var cell: Vector2i = tilemap.local_to_map(
			tilemap.to_local(world_position))
	var tile_data: TileData = tilemap.get_cell_tile_data(cell)
	if tile_data == null:
		return false
	# Iso obstacle tiles are plain grass floor now, so surface
	# alone counts a tree as open ground and the boss shot staged
	# behind iso trees (observed 2026-12-25).  Solid or iso-object
	# cells are not a clearing.
	if tile_data.get_collision_polygons_count(0) > 0:
		return false
	if IsoObstacles.frame_for(tilemap.get_cell_source_id(cell),
			tilemap.get_cell_atlas_coords(cell)) >= 0:
		return false
	if tilemap.tile_set.get_custom_data_layer_by_name("surface") >= 0:
		return str(tile_data.get_custom_data("surface")) == "grass"
	return game._is_spawn_point_clear(world_position)
