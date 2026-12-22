extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: camera zoom keeps the hero/zombies readable (father's feedback:
# characters looked like dots) without shrinking the visible arena so much
# that zombies appear on top of the player without warning.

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
	await process_frame

	var zoom: Vector2 = player.camera.zoom
	_check(zoom.x == zoom.y, "camera zoom must be uniform, got %s" % zoom)
	_check(zoom.x >= 1.35, "camera zoom %.2f too small: characters read as dots" % zoom.x)
	_check(zoom.x <= 1.7, "camera zoom %.2f too large: arena overview suffers" % zoom.x)

	# Visible world height at the base 1366x768 viewport: at zoom 1.5 the
	# player sees 512 px vertically, so even the fastest wave zombie
	# (85 px/s) needs ~3 s to cross from the top/bottom edge to the hero.
	var viewport_h: float = float(ProjectSettings.get_setting("display/window/size/viewport_height"))
	var visible_h: float = viewport_h / zoom.y
	_check(visible_h >= 450.0, "visible height %.0f px too small for combat" % visible_h)
	var warning_seconds: float = (visible_h * 0.5) / 85.0
	_check(warning_seconds >= 2.5, "zombie warning time %.1f s too short" % warning_seconds)

	# Hero sprite on screen: one 96 px atlas frame at sprite scale 0.66
	# times zoom must be a clearly readable size.
	var sprite: Sprite2D = player.get_node("Sprite2D") as Sprite2D
	var frame_w: float = float(sprite.texture.get_width()) / float(sprite.hframes)
	var on_screen: float = frame_w * sprite.scale.x * zoom.x
	_check(on_screen >= 65.0, "hero only %.0f px on screen" % on_screen)

	print("camera_zoom_test failures: ", failures)
	quit(1 if failures > 0 else 0)
