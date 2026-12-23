extends SceneTree
## UI performance probe (needs a display, e.g. xvfb-run):
##   xvfb-run godot --path . --resolution 1366x768 \
##     --script res://tools/perf_probe.gd -- res://scenes/MainMenu.tscn
## Prints draw calls / primitives per frame and mean frame time after warmup.

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://scenes/MainMenu.tscn"
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_error("cannot load " + scene_path)
		quit(2)
		return
	root.add_child(scene.instantiate())
	for i in range(90):
		await process_frame
	var frames := 180
	var start := Time.get_ticks_usec()
	for i in range(frames):
		await process_frame
	var elapsed_ms := float(Time.get_ticks_usec() - start) / 1000.0
	print("perf_probe %s: draw_calls=%d primitives=%d frame_ms=%.2f fps=%.1f" % [
		scene_path,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		elapsed_ms / float(frames),
		float(frames) * 1000.0 / elapsed_ms,
	])
	quit(0)
