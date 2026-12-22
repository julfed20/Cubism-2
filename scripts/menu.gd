extends Control

func _ready() -> void:
	SafeArea.apply_to(self)
	_layout_buttons()
	get_viewport().size_changed.connect(_layout_buttons)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")


func _on_compaign_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")

func _on_join_room_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/JoinRoom.tscn")

func _on_create_room_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/CreateRoom.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings.tscn")

func _on_contracts_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Contracts.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")


## Menu buttons were a fixed 440 wide: on a 20:9 phone that is barely a
## quarter of the screen, a narrow column floating in empty space.
## Scale the column with the viewport instead (440 at 16:9 design
## width, up to 600 on wide phones), and give buttons an 80 px tall
## touch target.
func _layout_buttons() -> void:
	var viewport_width: float = get_viewport_rect().size.x
	var button_width: float = clampf(viewport_width * 0.36, 440.0, 600.0)
	for child: Node in $Center/Buttons.get_children():
		if child is Button:
			(child as Button).custom_minimum_size = Vector2(button_width, 80.0)
