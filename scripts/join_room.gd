extends Control

var searching: bool = false
var selected_mode: String = ""

@onready var title_label: Label = $Title
@onready var mode_screen: VBoxContainer = $Center/ModeScreen
@onready var map_screen: VBoxContainer = $Center/MapScreen
@onready var map_option: OptionButton = $Center/MapScreen/MapOption
@onready var status_label: Label = $Status


func _ready() -> void:
	SafeArea.apply_to(self)
	preload("res://scripts/glow_button.gd").decorate_all(self)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")
	NetworkManager.nickname = SettingsManager.nickname
	NetworkManager.queued.connect(_on_queued)
	NetworkManager.waiting_for_host.connect(_on_waiting_for_host)
	NetworkManager.match_found.connect(_on_match_found)
	NetworkManager.network_error.connect(_on_network_error)
	NetworkManager.status_changed.connect(_on_status_changed)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LanguageManager.language_changed.connect(_on_language_changed)
	map_option.clear()
	map_option.add_item("Island")
	map_option.add_item("City")
	map_option.add_item("Desert")
	map_option.select(0)
	_show_modes()
	_apply_online_gate(NetworkManager.online_supported())


## Browser build: online cannot work at all, so the mode/map cards
## and Play must be visibly off (Back stays live) and the status
## line must keep saying why -- _show_modes/_show_maps used to wipe
## the explanation and leave tappable cards leading to a dead Play.
func _apply_online_gate(supported: bool) -> void:
	if supported:
		return
	for node: Node in find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.name != "Back":
			button.disabled = true
	map_option.disabled = true
	status_label.text = tr(NetworkManager.STATUS_WEB_UNSUPPORTED)


func _on_island_pressed() -> void:
	map_option.select(0)


func _on_city_pressed() -> void:
	map_option.select(1)


func _on_desert_pressed() -> void:
	map_option.select(2)


func _on_classic_pressed() -> void:
	selected_mode = "classic"
	_show_maps()


func _on_battle_royale_pressed() -> void:
	selected_mode = "battle_royale"
	_show_maps()


func _on_play_pressed() -> void:
	if not NetworkManager.online_supported():
		_apply_online_gate(false)
		return
	var selected_map: String = map_option.get_item_text(map_option.selected)
	print("[JoinRoom] Play pressed. mode=", selected_mode, " map=", selected_map)
	if selected_mode.is_empty():
		return
	if searching:
		return
	searching = true
	status_label.text = tr("Connecting to matchmaker…")
	NetworkManager.find_match(selected_mode, selected_map)


func _show_modes() -> void:
	mode_screen.visible = true
	map_screen.visible = false
	title_label.text = tr("Choose a mode").to_upper()
	status_label.text = ""


func _show_maps() -> void:
	mode_screen.visible = false
	map_screen.visible = true
	title_label.text = tr("Choose a map").to_upper()
	status_label.text = tr("Mode: %s") % tr("Classic mode" if selected_mode == "classic" else "Battle Royale mode")


func _on_back_to_modes_pressed() -> void:
	_show_modes()


func _on_back_pressed() -> void:
	UISoundManager.play_ui_sound("menu_close.wav")
	NetworkManager.reset()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _on_queued() -> void:
	status_label.text = tr("Searching for players…")


func _on_waiting_for_host(host_nickname: String) -> void:
	status_label.text = tr("Waiting for host: %s") % host_nickname


func _on_match_found() -> void:
	UISoundManager.play_ui_sound("connect.wav")
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")


func _on_status_changed(key: String, args: Array) -> void:
	if key.is_empty() or not searching:
		return
	status_label.text = tr(key) % args if not args.is_empty() else tr(key)


func _on_network_error(message: String) -> void:
	status_label.text = LanguageManager.translate_message(message)
	searching = false


func _on_language_changed(_language_code: String) -> void:
	if map_screen.visible:
		_show_maps()
	else:
		_show_modes()
	if searching:
		status_label.text = tr("Searching for players…")
	# _show_modes/_show_maps rewrite the status line; on web the
	# unsupported explanation must win, in the new language.
	_apply_online_gate(NetworkManager.online_supported())
