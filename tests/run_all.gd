extends Node
## Runs every regression test in tests/ in one headless command:
##   godot --headless --path . res://tests/run_all.tscn
## The individual tests extend SceneTree and cannot resolve autoload
## identifiers when launched directly with --script, so this runner
## loads them inside a normal scene (autoloads present) and adapts
## the SceneTree-only calls to the running tree.

const TESTS: Array[String] = [
	"res://tests/inventory_action_regression_test.gd",
	"res://tests/noise_lure_test.gd",
	"res://tests/noise_lure_use_test.gd",
	"res://tests/portal_match_test.gd",
	"res://tests/portal_pair_scene_test.gd",
	"res://tests/portal_pair_test.gd",
	"res://tests/pulse_beacon_test.gd",
	"res://tests/dash_test.gd",
	"res://tests/grass_coverage_test.gd",
	"res://tests/camera_zoom_test.gd",
	"res://tests/br_drop_test.gd",
	"res://tests/city_map_test.gd",
	"res://tests/hero_animation_test.gd",
	"res://tests/bullet_juice_test.gd",
	"res://tests/match_rules_test.gd",
	"res://tests/hud_pause_test.gd",
	"res://tests/coin_economy_test.gd",
	"res://tests/zone_respawn_test.gd",
	"res://tests/upgrade_shop_test.gd",
	"res://tests/aim_marker_test.gd",
	"res://tests/mobile_layout_test.gd",
	# Older tests that existed on disk but never ran in this suite
	# (backlog QA task, 2026-12-23): waves, tap-to-fire, HUD guard,
	# menu/theme/death screens, hero sprite, audio, publisher basics.
	"res://tests/wave_system_test.gd",
	"res://tests/tap_shoot_test.gd",
	"res://tests/tap_fire_hud_guard_test.gd",
	"res://tests/main_menu_test.gd",
	"res://tests/ui_theme_test.gd",
	"res://tests/death_panel_test.gd",
	"res://tests/player_sprite_test.gd",
	"res://tests/audio_assets_test.gd",
	"res://tests/publisher_readiness_test.gd",
]

var _finished_code: int = -1


func _ready() -> void:
	add_to_group("test_runner")
	_run_all.call_deferred()


func _finish(code: int) -> void:
	_finished_code = code


func _adapt(source: String) -> String:
	var code: String = source.replace("extends SceneTree", "extends Node")
	code = code.replace("func _initialize() -> void:\n\t_run.call_deferred()\n", "")
	# A test may define its own _finish(...) helper (tap_fire_hud_guard);
	# rename it so it is not rewritten into the runner's _finish(code).
	if code.contains("func _finish("):
		code = code.replace("func _finish(", "func _finish_test(")
		code = code.replace("\t_finish(", "\t_finish_test(")
	code = code.replace("\tquit(", "\t_finish(")
	code = code.replace("\troot.add_child(", "\tget_tree().root.add_child(")
	# SceneTree.root / SceneTree.paused used directly by some tests.
	code = code.replace("root.get_node_or_null(", "get_tree().root.get_node_or_null(")
	code = code.replace("root.push_input(", "get_tree().root.push_input(")
	code = code.replace("root.size", "get_tree().root.size")
	code = code.replace("(paused,", "(get_tree().paused,")
	code = code.replace("(not paused,", "(not get_tree().paused,")
	code = code.replace("get_root()", "get_tree().root")
	code = code.replace("current_scene = ", "get_tree().current_scene = ")
	code = code.replace("get_nodes_in_group(", "get_tree().get_nodes_in_group(")
	code = code.replace("await process_frame", "await get_tree().process_frame")
	code = code.replace("await physics_frame", "await get_tree().physics_frame")
	code = code.replace("await create_timer(", "await get_tree().create_timer(")
	# _finish lives on the runner; test nodes call it through the tree.
	code = code.replace("\t_finish(", "\tget_tree().get_first_node_in_group(\"test_runner\")._finish(")
	return code


## Guard against silent coverage loss: every tests/*_test.gd on disk
## must be listed in TESTS, otherwise nine tests sat unrun for days.
func _unlisted_tests() -> Array[String]:
	var missing: Array[String] = []
	var dir: DirAccess = DirAccess.open("res://tests")
	if dir == null:
		return missing
	for file_name in dir.get_files():
		if file_name.ends_with("_test.gd"):
			var path: String = "res://tests/" + file_name
			if path not in TESTS:
				missing.append(path)
	return missing


func _run_all() -> void:
	var total_failures: int = 0
	for path in _unlisted_tests():
		push_error("Test file not listed in run_all TESTS: %s" % path)
		print("%s: FAIL (not listed in run_all)" % path.get_file())
		total_failures += 1
	for path in TESTS:
		_finished_code = -1
		var source: String = FileAccess.get_file_as_string(path)
		var script := GDScript.new()
		script.source_code = _adapt(source)
		var err: Error = script.reload()
		if err != OK:
			push_error("Cannot compile %s (error %d)" % [path, err])
			total_failures += 1
			continue
		var test: Node = script.new()
		add_child(test)
		await test._run()
		var failures: int = int(test.get("failures"))
		if _finished_code != 0:
			failures = maxi(failures, 1)
		print("%s: %s (%d failures)" % [path.get_file(), "PASS" if failures == 0 else "FAIL", failures])
		total_failures += failures
		# A test that pauses the tree (pause overlay) must not freeze
		# the rest of the suite if its own resume check failed.
		get_tree().paused = false
		test.queue_free()
		await get_tree().process_frame
	print("ALL TESTS: %s" % ("PASS" if total_failures == 0 else "FAIL (%d)" % total_failures))
	get_tree().quit(0 if total_failures == 0 else 1)
