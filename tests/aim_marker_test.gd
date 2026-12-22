extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: tap-to-fire must show an aim point marker (cyan ring on the
# tapped ground, orange brackets locked/tracking on an enemy, fade-out on
# release), and the HUD must respect display safe-area insets (notch).

var failures: int = 0


class FakeEnemy:
	extends Node2D
	var dead: bool = false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# --- Marker unit behaviour ---
	var marker_script: GDScript = load("res://scripts/aim_marker.gd")
	_check(marker_script != null, "aim_marker.gd missing")
	if marker_script == null:
		print("aim_marker_test failures: %d" % failures)
		quit(1)
		return
	_check(marker_script.call("color_for", true) != marker_script.call("color_for", false),
		"locked and ground marker colours are identical")
	_check(float(marker_script.call("radius_for", true, 0.0)) >
		float(marker_script.call("radius_for", false, 0.0)),
		"locked marker is not bigger than ground marker")
	var marker: Node2D = marker_script.new()
	root.add_child(marker)
	await process_frame
	_check(not bool(marker.call("is_showing")), "marker visible before first tap")
	marker.call("show_at", Vector2(300, 200), false)
	_check(bool(marker.call("is_showing")) and marker.global_position == Vector2(300, 200),
		"marker does not show at tap point")
	marker.call("release")
	marker.call("_process", 0.1)
	_check(bool(marker.call("is_showing")) and float(marker.call("current_alpha")) < 1.0,
		"marker does not fade after release")
	marker.call("_process", 1.0)
	_check(not bool(marker.call("is_showing")), "marker never hides after fade")
	marker.queue_free()

	# --- Player wiring: lock, tracking, unlock on death, ground tap ---
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(500, 500)
	await process_frame
	var aim_marker: Node2D = player.get_node_or_null("AimMarker") as Node2D
	_check(aim_marker != null, "local player has no AimMarker")
	if aim_marker == null:
		print("aim_marker_test failures: %d" % failures)
		quit(1)
		return
	var enemy := FakeEnemy.new()
	enemy.add_to_group("enemy")
	arena.add_child(enemy)
	enemy.global_position = Vector2(700, 500)
	var to_screen := func(world: Vector2) -> Vector2:
		return player.get_viewport().get_canvas_transform() * world
	player.call("_on_aim_fire_changed", true, to_screen.call(Vector2(712, 508)))
	await process_frame
	_check(bool(aim_marker.call("is_showing")), "marker hidden while tap held on enemy")
	_check(bool(aim_marker.get("locked")), "tap near enemy did not lock marker")
	_check(aim_marker.global_position.distance_to(enemy.global_position) < 1.0,
		"locked marker not on enemy: %s vs %s" % [aim_marker.global_position, enemy.global_position])
	# Enemy strafes up: held lock must track it (marker + aim direction).
	enemy.global_position = Vector2(700, 300)
	await process_frame
	await process_frame
	_check(aim_marker.global_position.distance_to(enemy.global_position) < 1.0,
		"locked marker does not track moving enemy")
	var aim_dir: Vector2 = player.get("_mobile_aim_direction")
	_check(aim_dir.y < -0.5, "aim direction does not track locked enemy: %s" % aim_dir)
	# Enemy dies under the finger: lock drops, marker back to ground ring.
	enemy.dead = true
	await process_frame
	await process_frame
	_check(not bool(aim_marker.get("locked")), "marker stays locked on dead enemy")
	player.call("_on_aim_fire_changed", false, to_screen.call(enemy.global_position))
	_check(not bool(player.get("_tap_fire_held")), "tap-fire still held after release")
	# Ground tap far from any enemy: cyan unlocked ring at the point.
	enemy.queue_free()
	player.call("_on_aim_fire_changed", true, to_screen.call(Vector2(300, 700)))
	await process_frame
	_check(bool(aim_marker.call("is_showing")) and not bool(aim_marker.get("locked")),
		"ground tap marker missing or wrongly locked")
	_check(aim_marker.global_position.distance_to(Vector2(300, 700)) < 2.0,
		"ground marker not at tap point: %s" % aim_marker.global_position)
	player.call("_on_aim_fire_changed", false, to_screen.call(Vector2(300, 700)))
	arena.queue_free()
	await process_frame

	# --- Safe-area insets ---
	var hud_script: GDScript = load("res://scripts/hud.gd")
	var full: Vector4 = hud_script.call("compute_safe_insets",
		Rect2i(0, 0, 2400, 1080), Vector2i(2400, 1080), Vector2(1366, 768))
	_check(full == Vector4.ZERO, "full safe area produced insets: %s" % full)
	var notch: Vector4 = hud_script.call("compute_safe_insets",
		Rect2i(100, 0, 2300, 1080), Vector2i(2400, 1080), Vector2(1366, 768))
	_check(absf(notch.x - 100.0 * 1366.0 / 2400.0) < 0.5 and notch.z == 0.0,
		"notch inset wrong: %s" % notch)
	var capped: Vector4 = hud_script.call("compute_safe_insets",
		Rect2i(2000, 900, 100, 100), Vector2i(2400, 1080), Vector2(1366, 768))
	_check(capped.x <= 1366.0 * 0.25 and capped.y <= 768.0 * 0.25,
		"absurd safe area not capped: %s" % capped)
	var invalid: Vector4 = hud_script.call("compute_safe_insets",
		Rect2i(0, 0, 0, 0), Vector2i(0, 0), Vector2.ZERO)
	_check(invalid == Vector4.ZERO, "invalid safe area produced insets: %s" % invalid)
	var hud: Node = load("res://scenes/ui/HUD.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	await process_frame
	hud.call("apply_safe_area_insets", Vector4(60, 10, 30, 20))
	var hud_root: Control = hud.get_node("HUDRoot") as Control
	_check(hud_root.offset_left == 60.0 and hud_root.offset_top == 10.0
		and hud_root.offset_right == -30.0 and hud_root.offset_bottom == -20.0,
		"HUDRoot not inset by safe area")
	var vignette: Control = hud.get_node_or_null("HUDRoot/LowHpVignette") as Control
	_check(vignette != null and vignette.offset_left == -60.0
		and vignette.offset_right == 30.0,
		"low-HP vignette does not counter-inset to screen edge")
	hud.queue_free()

	print("aim_marker_test failures: %d" % failures)
	quit(1 if failures > 0 else 0)
