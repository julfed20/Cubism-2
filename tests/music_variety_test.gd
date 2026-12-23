extends SceneTree
# godot --headless --path . --script res://tests/music_variety_test.gd
# Regression (owner request 2026-12-23): the soundtrack must be varied.
# Every situation (menu, lobby, classic, intense classic, BR, boss,
# finished) has its own playlist of CC0 tracks, rotation never repeats
# the current track, boss/finished override gameplay music, and scene
# music players stay empty so MusicManager is the only music source.

const MusicManagerScript: GDScript = preload("res://autoloads/MusicManager.gd")

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	_check_context_mapping()
	_check_playlists()
	_check_shuffle_bag()
	await _check_manager_rotation()
	_check_scene_players_empty()
	_check_settings_controls()
	print("Music variety regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)


func _check_context_mapping() -> void:
	var menu: String = MusicManagerScript.context_for_scene(
			"res://scenes/MainMenu.tscn", "", 0, false, false)
	_check(menu == "menu", "Main menu must use the menu playlist")
	var shop: String = MusicManagerScript.context_for_scene(
			"res://scenes/Shop.tscn", "", 0, false, false)
	_check(shop == "menu", "Shop must not be silent")
	var lobby: String = MusicManagerScript.context_for_scene(
			"res://scenes/Lobby.tscn", "", 0, false, false)
	_check(lobby == "lobby", "Lobby must use the lobby playlist")
	var classic: String = MusicManagerScript.context_for_scene(
			"res://scenes/Game.tscn", "classic", 2, false, false)
	_check(classic == "classic", "Early classic waves use classic music")
	var intense: String = MusicManagerScript.context_for_scene(
			"res://scenes/Game.tscn", "classic", 8, false, false)
	_check(intense == "classic_intense",
			"Late classic waves must switch to intense music")
	var battle_royale: String = MusicManagerScript.context_for_scene(
			"res://scenes/Game.tscn", "battle_royale", 1, false, false)
	_check(battle_royale == "battle_royale", "BR must use BR music")
	var boss: String = MusicManagerScript.context_for_scene(
			"res://scenes/Game.tscn", "classic", 5, true, false)
	_check(boss == "boss", "A live boss must override gameplay music")
	var finished: String = MusicManagerScript.context_for_scene(
			"res://scenes/Game.tscn", "classic", 5, true, true)
	_check(finished == "finished",
			"Match over must override even boss music")
	var unknown: String = MusicManagerScript.context_for_scene(
			"res://scenes/Main.tscn", "", 0, false, false)
	_check(unknown == "", "Unknown scenes stay silent")


func _check_playlists() -> void:
	var minimums: Dictionary = {
		"menu": 4, "lobby": 3, "classic": 3, "classic_intense": 3,
		"battle_royale": 3, "boss": 2, "finished": 2,
	}
	for context: String in minimums:
		var playlist: Array = MusicManagerScript.playlist_for(context)
		_check(playlist.size() >= int(minimums[context]),
				"Playlist %s is too small: %d" % [context, playlist.size()])
		var seen: Array[String] = []
		for entry: Dictionary in playlist:
			var path: String = String(entry["path"])
			_check(path not in seen,
					"Duplicate track in %s: %s" % [context, path])
			seen.append(path)
			_check(String(entry["title"]) != "",
					"Track without a title: " + path)
			_check(int(entry["repeats"]) >= 1,
					"Track repeats must be >= 1: " + path)
			_check(ResourceLoader.exists(path), "Missing track: " + path)
			if ResourceLoader.exists(path):
				var stream: AudioStream = load(path) as AudioStream
				_check(stream != null, "Track does not load: " + path)
				if stream != null:
					_check(stream.get_length() >= 15.0
							and stream.get_length() <= 60.0,
							"Track length out of loop range: %s (%.1fs)"
							% [path, stream.get_length()])
	var total: Array[String] = MusicManagerScript.all_track_paths()
	_check(total.size() >= 14,
			"Soundtrack must have at least 14 tracks, has %d" % total.size())


func _check_shuffle_bag() -> void:
	for seed_value: int in [1, 7, 42, 12345, 999999]:
		for avoid: int in [0, 1, 2, 3]:
			var bag: Array[int] = MusicManagerScript.make_bag(
					4, avoid, seed_value)
			_check(bag.size() == 4, "Bag must contain every track")
			for index: int in 4:
				_check(index in bag, "Bag is missing index %d" % index)
			_check(bag[0] != avoid,
					"Bag must not start with the playing track")


func _check_manager_rotation() -> void:
	var manager: Node = get_root().get_node_or_null("MusicManager")
	_check(manager != null, "MusicManager autoload is missing")
	if manager == null:
		return
	await process_frame
	for player_name: String in ["MenuMusic", "MusicCrossfade"]:
		var player: AudioStreamPlayer = manager.get_node_or_null(player_name) \
				as AudioStreamPlayer
		_check(player != null, "MusicManager has no " + player_name)
		if player != null:
			_check(player.bus == &"Music",
					player_name + " is not on the Music bus")
	_check(manager.process_mode == Node.PROCESS_MODE_ALWAYS,
			"MusicManager must keep running while paused (ducking)")
	# Drive the manager directly; the test scene itself is not a menu.
	manager.set("_poll_timer", 999.0)
	manager.call("_switch_context", "menu")
	await process_frame
	var first: String = String(manager.call("get_current_track_path"))
	_check(first != "", "Menu context must start a track")
	var menu_paths: Array[String] = []
	for entry: Dictionary in MusicManagerScript.playlist_for("menu"):
		menu_paths.append(String(entry["path"]))
	_check(first in menu_paths, "Menu track must come from menu playlist")
	manager.call("next_track")
	await process_frame
	var second: String = String(manager.call("get_current_track_path"))
	_check(second != "" and second != first,
			"next_track must rotate to a different track")
	_check(String(manager.call("get_current_track_title")) != "",
			"Current track must have a title for Settings")
	manager.call("_switch_context", "")
	manager.set("_poll_timer", 0.0)


func _check_scene_players_empty() -> void:
	for scene_path: String in ["res://scenes/Game.tscn",
			"res://scenes/Lobby.tscn"]:
		var packed: PackedScene = load(scene_path) as PackedScene
		_check(packed != null, "Scene does not load: " + scene_path)
		if packed == null:
			continue
		var scene: Node = packed.instantiate()
		for player_name: String in ["MatchMusic", "LobbyMusic"]:
			var player: AudioStreamPlayer = scene.get_node_or_null(
					player_name) as AudioStreamPlayer
			if player != null:
				_check(player.stream == null,
						"%s in %s must stay empty (MusicManager owns music)"
						% [player_name, scene_path])
				_check(not player.autoplay,
						player_name + " must not autoplay")
		scene.free()


func _check_settings_controls() -> void:
	var packed: PackedScene = load("res://scenes/Settings.tscn") as PackedScene
	_check(packed != null, "Settings scene does not load")
	if packed == null:
		return
	var scene: Node = packed.instantiate()
	var button: Button = scene.get_node_or_null(
			"Scroll/Center/Form/NextTrack") as Button
	_check(button != null, "Settings must have a Next track button")
	if button != null:
		_check(button.custom_minimum_size.y >= 64.0,
				"Next track button is too small for a thumb")
	var label: Label = scene.get_node_or_null(
			"Scroll/Center/Form/NowPlaying") as Label
	_check(label != null, "Settings must show the current track")
	scene.free()
