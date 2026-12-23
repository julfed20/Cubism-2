extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (included in run_all)
# Guards the 2026-12-23 lag fixes: City TileMapLayer quadrant must stay
# small (64-tile quadrants drew ~12.6k primitives on a street at combat
# zoom, most of them off-screen), the BR flight must scroll the ground
# fast enough to read as flight (was ~48 screen px/s = felt like lag),
# and the zone ring must not rebuild its arcs every frame.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var city: Node = load("res://scenes/maps/City.tscn").instantiate()
	root.add_child(city)
	await process_frame
	var tm := city.get_node_or_null("TileMapLayer") as TileMapLayer
	_check(tm != null, "City TileMapLayer missing")
	if tm != null:
		_check(tm.rendering_quadrant_size <= 16,
				"City quadrant %d too big: off-screen tiles drawn every frame"
				% tm.rendering_quadrant_size)
	city.queue_free()

	# Flight ground speed on screen: route length / seconds * zoom.
	var half_span := 1300.0
	var route := 2.0 * Vector2(half_span, half_span * 0.34).length()
	var screen_speed := route / BrDrop.FLIGHT_SECONDS * BrDrop.MAP_ZOOM
	_check(screen_speed >= 85.0,
			"BR flight scrolls at %.0f screen px/s, reads as lag" % screen_speed)
	# Route must stay inside the landing clamp and keep borders hidden.
	_check(half_span < 1650.0, "flight route escapes the City landing clamp")
	var visible := Vector2(1707, 768) / BrDrop.MAP_ZOOM
	_check(7200.0 > 2.0 * (half_span + visible.x * 0.5),
			"City borders would show from the plane on the wide route")
	_check(3400.0 > 2.0 * (half_span * 0.34 + visible.y * 0.5),
			"City borders would show vertically from the plane")

	# Flight smoothness guards (owner still saw lag in the 1.0.30
	# clip): tiles big enough not to shimmer under the plane, and a
	# propeller that does not strobe backwards at 60 fps.
	_check(BrDrop.MAP_ZOOM >= 0.42,
			"MAP_ZOOM %.2f: tiles shimmer under the plane, reads as lag"
			% BrDrop.MAP_ZOOM)
	_check(BrDrop.PROP_SPEED <= 40.0,
			"propeller %.0f rad/s strobes at 60 fps" % BrDrop.PROP_SPEED)
	_check(BrDrop.PROP_GHOSTS >= 2 and BrDrop.PLANE_GHOSTS >= 2,
			"motion-blur ghosts removed: fast plane will strobe")

	# Zone ring: sub-pixel radius changes must not queue a redraw.
	var overlay := MatchOverlay.new()
	root.add_child(overlay)
	overlay.configure(Vector2.ZERO, 1000.0, true)
	overlay.configure(Vector2.ZERO, 999.6, true)
	_check(is_equal_approx(overlay.zone_radius, 1000.0),
			"zone ring accepted a sub-pixel redraw")
	overlay.configure(Vector2.ZERO, 990.0, true)
	_check(is_equal_approx(overlay.zone_radius, 990.0),
			"zone ring ignored a real radius change")
	overlay.queue_free()

	# HUD label guard: identical text is a no-op, new text applies.
	var label := Label.new()
	root.add_child(label)
	GameHUD._set_text(label, "12:34")
	GameHUD._set_text(label, "12:34")
	_check(label.text == "12:34", "HUD _set_text lost the value")
	GameHUD._set_text(label, "12:33")
	_check(label.text == "12:33", "HUD _set_text ignored a change")
	label.queue_free()

	print("Perf city/flight failures: %d" % failures)
	quit(0 if failures == 0 else 1)
