extends Node
## Live two-peer online harness (manual, needs internet):
##   godot --headless --path . res://tools/online_harness.tscn -- --role=host --mode=classic --map=Island --nick=HostPC
##   godot --headless --path . res://tools/online_harness.tscn -- --role=client --mode=classic --map=Island --nick=Phone
## The monitor node lives under the tree root so it survives Lobby/Game
## scene changes and can report the whole chain.


func _ready() -> void:
	var opts: Dictionary = {
		"role": "host", "game_mode": "classic", "map_name": "Island",
		"nick": "Harness", "delay_sec": 0.0, "timeout_sec": 150.0, "mm_url": "",
	}
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			opts["role"] = arg.trim_prefix("--role=")
		elif arg.begins_with("--mode="):
			opts["game_mode"] = arg.trim_prefix("--mode=")
		elif arg.begins_with("--map="):
			opts["map_name"] = arg.trim_prefix("--map=")
		elif arg.begins_with("--nick="):
			opts["nick"] = arg.trim_prefix("--nick=")
		elif arg.begins_with("--delay="):
			opts["delay_sec"] = float(arg.trim_prefix("--delay="))
		elif arg.begins_with("--timeout="):
			opts["timeout_sec"] = float(arg.trim_prefix("--timeout="))
		elif arg.begins_with("--mm="):
			opts["mm_url"] = arg.trim_prefix("--mm=")
	var monitor := Node.new()
	monitor.name = "OnlineHarnessMonitor"
	monitor.set_script(load("res://tools/online_harness_monitor.gd"))
	for key: String in opts:
		monitor.set(key, opts[key])
	get_tree().root.add_child.call_deferred(monitor)
	get_tree().change_scene_to_file.call_deferred("res://scenes/MainMenu.tscn")
