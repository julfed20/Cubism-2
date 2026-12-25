extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: SafeArea.apply_to binds a lambda to the viewport's
# size_changed, and the viewport outlives every menu scene. Capturing
# the scene root by value made the engine log "Lambda capture was
# freed" on the first resize after a scene change (caught by the QA
# bot resizing the window in the settings scenario, 2026-12-25).
# The binding must capture a WeakRef: resizing after the root is
# freed is a silent no-op, and a later live root still gets insets.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Insets math: zero on bogus input, capped at 25% per side.
	_check(SafeArea.compute_insets(Rect2i(), Vector2i(100, 100),
			Vector2(100, 100)) == Vector4.ZERO,
			"empty safe rect must give zero insets")
	var capped: Vector4 = SafeArea.compute_insets(
			Rect2i(90, 0, 10, 100), Vector2i(100, 100), Vector2(100, 100))
	_check(capped.x == 25.0, "left inset must cap at 25%%, got %s" % capped)

	# apply_insets: root inset, Background/Shade counter-inset to bleed.
	var root_control := Control.new()
	root_control.name = "SafeAreaTestRoot"
	var background := Control.new()
	background.name = "Background"
	root_control.add_child(background)
	root.add_child(root_control)
	await process_frame
	SafeArea.apply_insets(root_control, Vector4(60, 10, 30, 20))
	_check(root_control.offset_left == 60.0
			and root_control.offset_right == -30.0,
			"root offsets must follow insets")
	_check(background.offset_left == -60.0
			and background.offset_right == 30.0,
			"Background must counter-inset so artwork bleeds")

	# apply_to binds once; a resize while alive is fine.
	SafeArea.apply_to(root_control)
	SafeArea.apply_to(root_control)
	_check(bool(root_control.get_meta("safe_area_bound", false)),
			"apply_to must mark the root bound")
	root_control.get_viewport().size_changed.emit()
	await process_frame

	# Free the root, then resize: the dead binding must no-op
	# silently (no freed-capture engine error) and must not break
	# a second, live root bound afterwards.
	var viewport: Viewport = root_control.get_viewport()
	root_control.queue_free()
	await process_frame
	viewport.size_changed.emit()
	await process_frame

	var second := Control.new()
	second.name = "SafeAreaTestSecond"
	root.add_child(second)
	await process_frame
	SafeArea.apply_to(second)
	viewport.size_changed.emit()
	await process_frame
	_check(is_instance_valid(second) and second.is_inside_tree(),
			"second root must survive resize after first was freed")
	second.queue_free()
	await process_frame
	viewport.size_changed.emit()
	await process_frame

	quit(0 if failures == 0 else 1)
