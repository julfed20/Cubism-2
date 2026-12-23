extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: BR drop sequence — cutscene pauses the match and hides the
# hero, flight moves the plane, JUMP opens the parachute, steering moves
# the hero, landing restores zoom/scale and unpauses.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	root.add_child(player)
	var hud: GameHUD = load("res://scenes/ui/HUD.tscn").instantiate() as GameHUD
	root.add_child(hud)
	hud.player = player
	var drop := BrDrop.new()
	root.add_child(drop)
	await process_frame
	var base_zoom: Vector2 = player.camera.zoom
	var base_smoothing: bool = player.camera.position_smoothing_enabled
	var base_smoothing_speed: float = player.camera.position_smoothing_speed

	drop.start(player, Vector2.ZERO)
	_check((Engine.get_main_loop() as SceneTree).paused, "match must pause during the drop")
	_check(not player.visible, "hero hidden during cutscene/flight")
	_check(player.camera.zoom.x < 0.6, "map zoom during flight, got %s" % player.camera.zoom)
	_check(drop.phase == BrDrop.Phase.CUTSCENE, "starts with plane cutscene")
	# Camera must be locked to the hero for the whole drop: smoothing
	# lag made the hero drift off screen centre under the parachute
	# (canopy/reticle are drawn at screen centre). Short #3 bug.
	_check(not player.camera.position_smoothing_enabled,
		"camera smoothing off during drop so hero stays screen-centred")
	# No interface during the drop: whole HUD hidden, no labels,
	# only the JUMP button (flight phase only).
	hud._process(0.016)
	_check(hud.is_drop_mode() and not hud.hud_root.visible,
		"HUD hidden during plane cutscene")
	_check(not drop._jump_button.visible, "no JUMP button in cutscene")
	var drop_labels: int = 0
	for child: Node in drop.get_children():
		if child is Label:
			drop_labels += 1
	_check(drop_labels == 0, "no title/hint labels during drop")

	_check(player.is_airborne, "hero is airborne in the plane")
	var hp_before: float = player.hp
	_check(not player.take_damage(25.0), "no damage while airborne")
	_check(player.hp == hp_before, "hp unchanged while airborne")
	# Earlier tests may leave players in the group; hide them so the
	# zombie targeting checks only see our hero.
	for node: Node in get_nodes_in_group("player"):
		if node != player and node is GamePlayer:
			(node as GamePlayer).is_hidden = true
	var zombie: Node = load("res://scenes/objects/Zombie.tscn").instantiate()
	root.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(80, 0)
	_check(zombie._find_nearest_alive_player() == null, "zombies ignore airborne hero")

	drop._to_flight()
	_check(drop.phase == BrDrop.Phase.FLIGHT, "cutscene leads to flight")
	_check(drop._jump_button.visible, "JUMP button visible in flight")
	_check(drop._jump_button.custom_minimum_size.x >= 340.0
		and drop._jump_button.custom_minimum_size.y >= 104.0,
		"JUMP button is a big thumb target")
	hud._process(0.016)
	_check(not hud.hud_root.visible, "HUD hidden during flight")
	var start_pos: Vector2 = player.global_position
	for i: int in 60:
		drop._process(0.1)
	_check(player.global_position.distance_to(start_pos) > 300.0, "plane carries hero across the map")

	drop.jump()
	_check(drop.phase == BrDrop.Phase.PARACHUTE, "JUMP opens parachute")
	_check(not drop._jump_button.visible, "JUMP button gone under parachute")
	# Visible steering joystick under the parachute (owner
	# 2026-12-24: descent had no control on the phone -- the HUD
	# joystick hides with the HUD and the old drag-from-centre
	# scheme showed nothing to grab).
	_check(BrDrop.JOYSTICK_RADIUS >= 88.0, "parachute joystick is a big thumb target")
	_check(BrDrop.joystick_vector(Vector2(300, 700), Vector2(392, 700)).x > 0.99,
		"joystick drag right steers right")
	_check(BrDrop.joystick_vector(Vector2(300, 700), Vector2(305, 700)) == Vector2.ZERO,
		"joystick deadzone holds still")
	var stick_press := InputEventScreenTouch.new()
	stick_press.index = 0
	stick_press.pressed = true
	stick_press.position = Vector2(300, 700)
	drop._input(stick_press)
	_check(drop._touch_active and drop._stick_base == Vector2(300, 700),
		"touch plants the joystick base under the thumb")
	var stick_drag := InputEventScreenDrag.new()
	stick_drag.index = 0
	stick_drag.position = Vector2(392, 700)
	drop._input(stick_drag)
	_check(drop._touch_dir.x > 0.99, "dragging the joystick steers, got %s" % drop._touch_dir)
	var stick_release := InputEventScreenTouch.new()
	stick_release.index = 0
	stick_release.pressed = false
	stick_release.position = Vector2(392, 700)
	drop._input(stick_release)
	_check(not drop._touch_active and drop._touch_dir == Vector2.ZERO,
		"releasing the joystick stops steering")
	# Finger still down from pressing JUMP: its press was in the
	# flight phase, so the first parachute drag must adopt it.
	var held_drag := InputEventScreenDrag.new()
	held_drag.index = 1
	held_drag.position = Vector2(300, 700)
	drop._input(held_drag)
	held_drag.position = Vector2(208, 700)
	drop._input(held_drag)
	_check(drop._touch_active and drop._touch_dir.x < -0.99,
		"drag held over from JUMP press steers too, got %s" % drop._touch_dir)
	var held_release := InputEventScreenTouch.new()
	held_release.index = 1
	held_release.pressed = false
	held_release.position = Vector2(208, 700)
	drop._input(held_release)
	# Winter cutscene: snow ground + frosted plane, no green grass
	# (owner 2026-12-24). Summer keeps the green island.
	var winter_ground: Color = BrDrop.cutscene_ground_color(true)
	_check(winter_ground.r > 0.85 and winter_ground.g > 0.9 and winter_ground.b > 0.9,
		"winter cutscene ground is snow, got %s" % winter_ground)
	_check(BrDrop.cutscene_ground_color(false).g > BrDrop.cutscene_ground_color(false).r,
		"summer cutscene ground stays green")
	drop._winter = true
	_check(drop._plane_side_texture() == BrDrop.PLANE_SIDE_WINTER
		and drop._plane_top_texture() == BrDrop.PLANE_TOP_WINTER,
		"winter event flies the frosted plane sprites")
	drop._winter = false
	_check(drop._plane_side_texture() == BrDrop.PLANE_SIDE,
		"summer flies the summer plane")
	hud._process(0.016)
	_check(not hud.hud_root.visible, "HUD hidden under parachute")
	_check(player.visible, "hero visible under parachute")
	_check(not player.camera.position_smoothing_enabled,
		"camera smoothing still off under parachute")
	var jump_pos: Vector2 = player.global_position
	Input.action_press("ui_right")
	for i: int in 30:
		drop._process(0.1)
	Input.action_release("ui_right")
	_check(player.global_position.x > jump_pos.x + 100.0, "steering moves hero right while descending")
	_check(player.global_position.length() <= BrDrop.DROP_RADIUS + 1.0, "hero stays inside drop radius")

	for i: int in 60:
		if drop.phase == BrDrop.Phase.DONE:
			break
		drop._process(0.1)
	_check(drop.phase == BrDrop.Phase.DONE, "parachute descent ends with landing")
	_check(not (Engine.get_main_loop() as SceneTree).paused, "match unpauses after landing")
	_check(player.camera.zoom == base_zoom, "combat zoom restored, got %s" % player.camera.zoom)
	_check(player.camera.position_smoothing_enabled == base_smoothing
		and player.camera.position_smoothing_speed == base_smoothing_speed,
		"combat camera smoothing restored after landing")
	_check(player.scale == Vector2.ONE, "hero scale restored after landing")
	_check(not player.is_airborne, "hero grounded after landing")
	_check(player.is_shielded(), "landing shield active after touchdown")
	hud._process(0.016)
	_check(not hud.is_drop_mode() and hud.hud_root.visible,
		"HUD returns after landing")
	_check(not player.take_damage(25.0), "landing shield blocks damage")
	_check(player.hp == hp_before, "hp unchanged under landing shield")
	_check(zombie._find_nearest_alive_player() == player, "zombies target hero again after landing")
	_check(BrDrop.shadow_radius(1.0) > BrDrop.shadow_radius(0.0), "shadow grows while descending")
	_check(BrDrop.shadow_alpha(1.0) > BrDrop.shadow_alpha(0.0), "shadow darkens while descending")
	# Generated plane sprites + separate animated parts.
	_check(BrDrop.PLANE_SIDE.get_size().x >= 800, "side plane sprite is high-res")
	_check(BrDrop.PLANE_TOP.get_size().y >= 700, "top plane sprite is high-res")
	_check(BrDrop.prop_angle(1.0) > BrDrop.prop_angle(0.5) + 10.0,
		"propeller spins fast as a separate part")
	_check(BrDrop.strobe_on(0.03) and not BrDrop.strobe_on(0.6),
		"tail strobe double-flashes, then rests")
	_check(BrDrop.beacon_level(0.37) > 0.9 and BrDrop.beacon_level(1.12) < 0.1,
		"red beacon pulses")
	_check(BrDrop.cutscene_plane_width(1706.0) >= 800.0
		and BrDrop.cutscene_plane_width(1706.0) <= 880.0,
		"cutscene plane is large on a 20:9 phone")
	_check(BrDrop.flight_wingspan() >= 260.0 and BrDrop.flight_wingspan() <= 330.0,
		"flight plane wingspan large but map stays readable")

	# --- Stage 3: online drop sync ---
	# Replication config must carry drop state from the owning peer.
	var sync_node: MultiplayerSynchronizer = player.get_node("MovementSynchronizer")
	var replicated: Array[String] = []
	for i: int in sync_node.replication_config.get_properties().size():
		replicated.append(str(sync_node.replication_config.get_properties()[i]))
	_check(".:drop_phase" in replicated, "drop_phase replicated, got %s" % [replicated])
	_check(".:drop_height_ratio" in replicated, "drop_height_ratio replicated")

	# Online drop must not pause the shared match tree.
	var online_player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	root.add_child(online_player)
	await process_frame
	var online_drop := BrDrop.new()
	root.add_child(online_drop)
	online_drop.start(online_player, Vector2.ZERO, true)
	_check(not (Engine.get_main_loop() as SceneTree).paused, "online drop does not pause match")
	_check(online_player.drop_phase == 1 and online_player.is_airborne and not online_player.visible,
		"online plane phase: airborne + hidden")
	hud.player = online_player
	hud._process(0.016)
	_check(not hud.hud_root.visible, "HUD hidden during online drop")
	online_drop._to_flight()
	_check(online_drop._jump_button.visible, "online JUMP button visible in flight")
	online_drop.jump()
	_check(online_player.drop_phase == 2 and online_player.visible, "online parachute phase visible")
	_check(not online_player.camera.position_smoothing_enabled,
		"online camera smoothing off during drop")
	for i: int in 80:
		if online_drop.phase == BrDrop.Phase.DONE:
			break
		online_drop._process(0.1)
	_check(online_player.drop_phase == 0 and not online_player.is_airborne, "online landing clears drop state")
	_check(online_player.is_shielded(), "online landing shield granted")
	_check(online_player.camera.position_smoothing_enabled,
		"online combat camera smoothing restored after landing")
	hud._process(0.016)
	_check(hud.hud_root.visible, "HUD returns after online landing")
	_check(not (Engine.get_main_loop() as SceneTree).paused, "online landing leaves tree unpaused")

	# Remote hero under parachute shows canopy + height scale.
	var remote: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	root.add_child(remote)
	await process_frame
	remote.is_local = false
	remote.drop_height_ratio = 0.5
	remote.drop_phase = 2
	remote._update_drop_visual()
	_check(remote._canopy.visible, "remote parachute canopy visible")
	_check(remote.scale.x > 1.2 and remote.scale.x < 1.5, "remote hero scaled by height, got %s" % remote.scale)
	remote.drop_phase = 0
	remote._update_drop_visual()
	_check(not remote._canopy.visible and remote.scale == Vector2.ONE, "remote canopy hides after landing")

	# Host holds match rules while any hero is airborne (online BR).
	var game_script: GDScript = load("res://scripts/game.gd")
	remote.drop_phase = 2
	_check(game_script.drop_hold_needed([remote], 0.0), "match held while hero airborne")
	remote.drop_phase = 0
	_check(not game_script.drop_hold_needed([remote], 0.0), "match runs once everyone landed")
	remote.drop_phase = 2
	_check(not game_script.drop_hold_needed([remote], 999.0), "drop hold is capped")
	remote.drop_phase = 0

	print("br_drop_test failures: ", failures)
	quit(1 if failures > 0 else 0)
