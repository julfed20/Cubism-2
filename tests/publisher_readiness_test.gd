extends SceneTree
# godot --headless --path . --script res://tests/publisher_readiness_test.gd
# Regression: publisher basics — app icon configured, project/export versions
# in sync, pause overlay opens/resumes, matchmaker has a connect timeout.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	# Icon + version sync between project.godot and export_presets.cfg.
	var icon_path: String = str(ProjectSettings.get_setting("application/config/icon", ""))
	_check(icon_path == "res://icon.png", "application icon is not configured")
	_check(ResourceLoader.exists(icon_path), "application icon file is missing")
	var project_version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var presets: String = FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(presets.contains("version/name=\"%s\"" % project_version),
		"export version/name does not match project version %s" % project_version)
	_check(presets.contains("launcher_icons/main_192x192=\"res://icon_192.png\""),
		"Android launcher icon is not configured")
	_check(presets.contains("package/name=\"ROOTRING\""), "Android package name is empty")

	# Pause overlay: opens, freezes the tree offline, resumes cleanly.
	var hud_scene: PackedScene = load("res://scenes/ui/HUD.tscn") as PackedScene
	_check(hud_scene != null, "HUD scene failed to load")
	if hud_scene != null:
		var hud: Node = hud_scene.instantiate()
		root.add_child(hud)
		await process_frame
		_check(hud.has_method("toggle_pause"), "HUD has no pause toggle")
		hud.call("toggle_pause")
		await process_frame
		_check(bool(hud.call("is_pause_open")), "pause overlay did not open")
		_check(paused, "tree is not paused in single player")
		var overlay: Control = hud.get_node_or_null("PauseOverlay") as Control
		_check(overlay != null and overlay.visible, "pause overlay is not visible")
		hud.call("resume_game")
		await process_frame
		_check(not paused, "tree stayed paused after resume")
		_check(not bool(hud.call("is_pause_open")), "pause overlay stayed open after resume")
		hud.queue_free()
		await process_frame

	# Matchmaker must not hang forever on "Connecting...".
	var network_script: GDScript = load("res://autoloads/NetworkManager.gd") as GDScript
	_check(network_script != null, "NetworkManager script failed to load")
	if network_script != null:
		var constants: Dictionary = network_script.get_script_constant_map()
		_check(constants.has("MATCHMAKER_CONNECT_TIMEOUT"),
			"matchmaker connect timeout constant is missing")

	print("Publisher readiness failures: %d" % failures)
	quit(0 if failures == 0 else 1)
