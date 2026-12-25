extends Control

@onready var room_name_input: LineEdit = $Center/Form/RoomNameInput
@onready var mode_option: OptionButton = $Center/Form/ModeOption
@onready var map_option: OptionButton = $Center/Form/MapOption
@onready var create_button: Button = $Center/Form/Create
@onready var status_label: Label = $Status


func _ready() -> void:
	SafeArea.apply_to(self)
	preload("res://scripts/glow_button.gd").decorate_all(self)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")
	mode_option.clear()
	mode_option.add_item(tr("Classic mode"))
	mode_option.add_item(tr("Battle Royale mode"))
	mode_option.select(1)
	map_option.clear()
	map_option.add_item("Island")
	map_option.add_item("City")
	map_option.add_item("Desert")
	map_option.select(0)
	NetworkManager.queued.connect(_on_queued)
	NetworkManager.waiting_for_host.connect(_on_waiting_for_host)
	NetworkManager.match_found.connect(_on_match_found)
	NetworkManager.network_error.connect(_on_network_error)
	NetworkManager.status_changed.connect(_on_status_changed)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_apply_online_gate(NetworkManager.online_supported())
	LanguageManager.language_changed.connect(_on_language_changed)


## Browser build: the whole form is off (Back stays live) and the
## status line says why. _on_network_error must never re-enable
## Create here -- it used to, resurrecting a dead button on web.
func _apply_online_gate(supported: bool) -> void:
	if supported:
		return
	create_button.disabled = true
	room_name_input.editable = false
	mode_option.disabled = true
	map_option.disabled = true
	status_label.text = tr(NetworkManager.STATUS_WEB_UNSUPPORTED)


func _on_create_pressed() -> void:
	if not NetworkManager.online_supported():
		_apply_online_gate(false)
		return
	create_button.disabled = true
	NetworkManager.room_name = room_name_input.text.strip_edges()
	var selected_map: String = map_option.get_item_text(map_option.selected)
	status_label.text = tr("Creating room…")
	var selected_mode: String = "classic" if mode_option.selected == 0 else "battle_royale"
	NetworkManager.create_room(selected_mode, selected_map, 20)


func _on_queued() -> void:
	status_label.text = tr("Searching for opponents…")


func _on_waiting_for_host(host_nickname: String) -> void:
	status_label.text = tr("Waiting for host: %s") % host_nickname


func _on_match_found() -> void:
	get_tree().change_scene_to_file("res://scenes/Lobby.tscn")


func _on_status_changed(key: String, args: Array) -> void:
	if key.is_empty():
		return
	status_label.text = tr(key) % args if not args.is_empty() else tr(key)


func _on_network_error(message: String) -> void:
	status_label.text = LanguageManager.translate_message(message)
	# Retry only where online can work at all; on web the gate wins.
	create_button.disabled = not NetworkManager.online_supported()
	_apply_online_gate(NetworkManager.online_supported())


func _on_language_changed(_language_code: String) -> void:
	var previous_selection: int = mode_option.selected
	mode_option.clear()
	mode_option.add_item(tr("Classic mode"))
	mode_option.add_item(tr("Battle Royale mode"))
	mode_option.select(clampi(previous_selection, 0, 1))
	_apply_online_gate(NetworkManager.online_supported())


func _on_back_pressed() -> void:
	UISoundManager.play_ui_sound("menu_close.wav")
	NetworkManager.reset()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
