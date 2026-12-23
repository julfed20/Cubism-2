extends Node
## Screenshot harness for online screens with the new live statuses.
## Usage: xvfb-run godot --resolution 2400x1080 res://tools/online_shot.tscn -- out_dir=/abs/dir

var _out_dir: String = "/tmp/online_frames"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
	DirAccess.make_dir_recursive_absolute(_out_dir)
	TranslationServer.set_locale("ru")
	LanguageManager.current_language = "ru"

	# Join screen: no-room-yet status while it keeps searching.
	var join: Node = load("res://scenes/JoinRoom.tscn").instantiate()
	add_child(join)
	get_tree().current_scene = join
	await get_tree().create_timer(0.6).timeout
	join.call("_on_battle_royale_pressed")
	await get_tree().create_timer(0.3).timeout
	var join_status: Label = join.get_node("Status")
	join_status.text = tr(NetworkManager.STATUS_NO_ROOMS) % [tr("Battle Royale mode"), "Island"]
	await _shot("join-searching-2400x1080.png")
	join.queue_free()
	await get_tree().process_frame

	# Lobby as host: room code, mode/map, friend instructions, 2 players.
	NetworkManager.set_mode(NetworkManager.Mode.HOST)
	NetworkManager.my_id = 1
	NetworkManager.my_match_id = "A1B2C3"
	NetworkManager.apply_game_config("battle_royale", "Island", false)
	NetworkManager.room_players = {
		1: {"id": 1, "nickname": "HostPC"},
		777: {"id": 777, "nickname": "Phone"},
	}
	var lobby: Node = load("res://scenes/Lobby.tscn").instantiate()
	add_child(lobby)
	get_tree().current_scene = lobby
	await get_tree().create_timer(0.6).timeout
	lobby.call("_on_lobby_updated", NetworkManager.room_players)
	await _shot("lobby-host-2400x1080.png")
	lobby.queue_free()
	await get_tree().process_frame

	# Create screen: server waking up status.
	var create: Node = load("res://scenes/CreateRoom.tscn").instantiate()
	add_child(create)
	get_tree().current_scene = create
	await get_tree().create_timer(0.6).timeout
	var create_status: Label = create.get_node("Status")
	create_status.text = tr(NetworkManager.STATUS_WAKING)
	await _shot("create-waking-2400x1080.png")
	get_tree().quit(0)


func _shot(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("online_shot saved ", path, " size=", img.get_size())
