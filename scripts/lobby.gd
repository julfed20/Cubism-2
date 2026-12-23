extends Control

@onready var room_id_label: Label = $RoomId
@onready var status_label: Label = $Status
@onready var players_list: ItemList = $Center/Panel/PlayersList
@onready var start_button: Button = $Bottom/StartButton


func _ready() -> void:
	SafeArea.apply_to(self)
	preload("res://scripts/glow_button.gd").decorate_all(self)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")
	LanguageManager.language_changed.connect(_on_language_changed)
	if NetworkManager.game_started:
		get_tree().change_scene_to_file("res://scenes/Game.tscn")
		return
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_id_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	start_button.visible = NetworkManager.is_host
	if not NetworkManager.lobby_updated.is_connected(_on_lobby_updated):
		NetworkManager.lobby_updated.connect(_on_lobby_updated)
	if not NetworkManager.status_changed.is_connected(_on_status_changed):
		NetworkManager.status_changed.connect(_on_status_changed)
	if not NetworkManager.network_error.is_connected(_on_network_error):
		NetworkManager.network_error.connect(_on_network_error)
	if not NetworkManager.room_created.is_connected(_on_room_created):
		NetworkManager.room_created.connect(_on_room_created)
	_refresh_room_label()
	_refresh_status()
	_refresh_players()


func _mode_label() -> String:
	return tr("Classic mode") if NetworkManager.game_mode == "classic" else tr("Battle Royale mode")


func _refresh_room_label() -> void:
	# Show the short room code + what the friend must pick, not the
	# raw Noray OID gibberish.
	if NetworkManager.my_match_id.is_empty():
		room_id_label.text = "%s • %s" % [_mode_label(), tr(NetworkManager.map_name)]
	else:
		room_id_label.text = tr("Room code: %s • %s • %s") % [
			NetworkManager.my_match_id, _mode_label(), tr(NetworkManager.map_name)]
	room_id_label.visible = true


func _refresh_status() -> void:
	var key: String = NetworkManager.current_status_key()
	if not key.is_empty():
		var args: Array = NetworkManager.current_status_args()
		status_label.text = tr(key) % args if not args.is_empty() else tr(key)
		return
	if NetworkManager.is_host:
		status_label.text = tr("Waiting for players… Friend: Find Match → %s → %s → Play") % [
			_mode_label(), tr(NetworkManager.map_name)]
	else:
		status_label.text = tr("Room found! Connecting to the host…")


func _on_status_changed(key: String, args: Array) -> void:
	if key.is_empty():
		return
	if key == NetworkManager.STATUS_WAITING_PLAYERS and NetworkManager.is_host:
		_refresh_room_label()
		status_label.text = tr("Waiting for players… Friend: Find Match → %s → %s → Play") % [
			_mode_label(), tr(NetworkManager.map_name)]
		return
	if key == NetworkManager.STATUS_CONNECTED:
		status_label.text = tr("Connected! Waiting for the host to start…")
		return
	status_label.text = tr(key) % args if not args.is_empty() else tr(key)


func _on_network_error(message: String) -> void:
	# A failed join must never leave the player staring at an empty
	# lobby: say what happened, Back button stays available.
	status_label.text = LanguageManager.translate_message(message)


func _on_room_created(_match_id: String) -> void:
	_refresh_room_label()


func _on_lobby_updated(_players: Dictionary) -> void:
	start_button.visible = NetworkManager.is_host
	_refresh_room_label()
	_refresh_players()
	if NetworkManager.room_players.size() >= 2:
		if NetworkManager.is_host:
			status_label.text = tr("Players ready: %d. Press Start Game!") % NetworkManager.room_players.size()
		else:
			status_label.text = tr("Connected! Waiting for the host to start…")


func _refresh_players() -> void:
	players_list.clear()
	var ids: Array = NetworkManager.room_players.keys()
	if ids.is_empty():
		players_list.add_item(tr("Waiting for connection"))
		return
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for raw_id: Variant in ids:
		var data: Dictionary = NetworkManager.room_players.get(raw_id, {}) as Dictionary
		var player_id: int = int(raw_id)
		var player_name: String = str(data.get("nickname", "Player%d" % player_id))
		var suffix: String = tr(" (Host)") if player_id == NetworkManager.room_host_id else ""
		if player_id == NetworkManager.my_id:
			suffix += tr(" (You)")
		players_list.add_item(player_name + suffix)


func _on_language_changed(_language_code: String) -> void:
	_refresh_room_label()
	_refresh_status()
	_refresh_players()


func _on_start_button_pressed() -> void:
	if NetworkManager.is_host:
		NetworkManager.start_game()


func _on_back_button_pressed() -> void:
	UISoundManager.play_ui_sound("menu_close.wav")
	NetworkManager.reset()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
