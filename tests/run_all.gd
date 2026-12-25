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
	"res://tests/map_variety_test.gd",
	"res://tests/hero_animation_test.gd",
	"res://tests/bullet_juice_test.gd",
	"res://tests/match_rules_test.gd",
	"res://tests/hud_pause_test.gd",
	"res://tests/coin_economy_test.gd",
	"res://tests/zone_respawn_test.gd",
	"res://tests/upgrade_shop_test.gd",
	"res://tests/aim_marker_test.gd",
	"res://tests/mobile_layout_test.gd",
	"res://tests/ui_readability_test.gd",
	"res://tests/main_menu_test.gd",
	"res://tests/ui_theme_test.gd",
	"res://tests/tap_fire_hud_guard_test.gd",
	"res://tests/death_panel_test.gd",
	"res://tests/ui_perf_settings_scroll_test.gd",
	"res://tests/last_stand_test.gd",
	"res://tests/threat_tuning_test.gd",
	"res://tests/zombie_animation_test.gd",
	"res://tests/ammo_economy_test.gd",
	"res://tests/weapon_melee_test.gd",
	"res://tests/perf_city_flight_test.gd",
	"res://tests/bomb_explosion_test.gd",
	"res://tests/armor_equipment_test.gd",
	"res://tests/endless_classic_test.gd",
	"res://tests/wave_system_test.gd",
	"res://tests/tap_shoot_test.gd",
	"res://tests/audio_assets_test.gd",
	"res://tests/music_variety_test.gd",
	"res://tests/publisher_readiness_test.gd",
	"res://tests/wave_spawn_validation_test.gd",
	"res://tests/zombie_boss_test.gd",
	"res://tests/zombie_pathfinding_test.gd",
	"res://tests/online_reliability_test.gd",
	"res://tests/supply_economy_test.gd",
	"res://tests/weapon_ground_size_test.gd",
	"res://tests/chest_loot_map_loading_test.gd",
	"res://tests/dash_threats_test.gd",
	"res://tests/perf_assets_test.gd",
	"res://tests/hook_instant_start_test.gd",
	"res://tests/spotlight_tutorial_test.gd",
	"res://tests/onboarding_chain_test.gd",
	"res://tests/context_tips_test.gd",
	"res://tests/winter_event_test.gd",
	"res://tests/online_fairness_perf_test.gd",
	"res://tests/solid_outline_weapon_test.gd",
	"res://tests/cartoon_palette_test.gd",
	"res://tests/desert_map_test.gd",
	"res://tests/desert_br_test.gd",
	"res://tests/br_loot_zone_test.gd",
	"res://tests/analytics_test.gd",
	"res://tests/perks_test.gd",
	"res://tests/daily_challenge_test.gd",
	"res://tests/localization_completeness_test.gd",
	"res://tests/safe_area_test.gd",
	"res://tests/local_records_test.gd",
	"res://tests/elite_exploder_test.gd",
	"res://tests/no_zombie_calls_test.gd",
	"res://tests/elite_shieldbearer_test.gd",
	"res://tests/elite_splitter_test.gd",
	"res://tests/elite_charger_test.gd",
	"res://tests/elite_mender_test.gd",
	"res://tests/elite_burrower_test.gd",
	"res://tests/elite_leaper_test.gd",
	"res://tests/elite_hooker_test.gd",
	"res://tests/elite_blinker_test.gd",
	"res://tests/elite_thief_test.gd",
	"res://tests/elite_planter_test.gd",
	"res://tests/elite_freezer_test.gd",
	"res://tests/elite_lobber_test.gd",
	"res://tests/elite_shocker_test.gd",
	"res://tests/elite_vortex_test.gd",
	"res://tests/elite_ember_test.gd",
	"res://tests/loot_caravan_test.gd",
	"res://tests/secret_boss_test.gd",
	"res://tests/secrets_shelf_test.gd",
	"res://tests/aim_telegraphs_test.gd",
	"res://tests/adaptive_horde_test.gd",
	"res://tests/loot_lifetime_test.gd",
	"res://tests/eclipse_event_test.gd",
	"res://tests/br_zone_zombies_test.gd",
	"res://tests/perception_medkit_test.gd",
	"res://tests/unstable_portals_test.gd",
	"res://tests/storm_event_test.gd",
	"res://tests/supply_drop_event_test.gd",
	"res://tests/quake_event_test.gd",
	"res://tests/wind_event_test.gd",
	"res://tests/tutorial_hud_reveal_test.gd",
	"res://tests/medkit_full_inventory_test.gd",
	"res://tests/tutorial_damage_test.gd",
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
	code = code.replace("\tquit(", "\t_finish(")
	code = code.replace("\troot.add_child(", "\tget_tree().root.add_child(")
	code = code.replace("= root.", "= get_tree().root.")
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


func _run_all() -> void:
	var total_failures: int = 0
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
		test.queue_free()
		await get_tree().process_frame
	print("ALL TESTS: %s" % ("PASS" if total_failures == 0 else "FAIL (%d)" % total_failures))
	get_tree().quit(0 if total_failures == 0 else 1)
