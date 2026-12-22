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


## The menu column scales with the viewport instead of sitting as a
## narrow fixed column on wide phones, but the big-readable hierarchy
## is preserved at every width: Play is the huge primary action
## (>= 640x112), Find Match/Create Room and Contracts/Shop are pairs
## (>= 312x88), Settings stays a quiet secondary (300x76).
func _layout_buttons() -> void:
	var viewport_width: float = get_viewport_rect().size.x
	var column_width: float = clampf(viewport_width * 0.42, 640.0, 820.0)
	for child: Node in $Center/Buttons.get_children():
		if child is Button:
			var button: Button = child as Button
			if button.name == "Settings":
				button.custom_minimum_size = Vector2(300.0, 76.0)
			else:
				button.custom_minimum_size = Vector2(column_width, 112.0)
		elif child is HBoxContainer:
			var pair_width: float = (column_width - 16.0) * 0.5
			for pair_child: Node in child.get_children():
				if pair_child is Button:
					(pair_child as Button).custom_minimum_size = Vector2(pair_width, 88.0)
