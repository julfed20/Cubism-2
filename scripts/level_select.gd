extends Control

func _ready() -> void:
	SafeArea.apply_to(self)
	preload("res://scripts/glow_button.gd").decorate_all(self)

func _on_level_1_pressed() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	_open_level(1)

func _on_level_2_pressed() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "battle_royale"
	_open_level(2)

func _on_level_3_pressed() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	_open_level(3)

func _on_level_4_pressed() -> void:
	# Same Desert map as level 3 (level -> map index), Battle Royale mode:
	# plane drop over the ruins, shrinking zone centred on the temple.
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "battle_royale"
	_open_level(3)


func _open_level(level: int) -> void:
	# A normal match never inherits the daily mutator.
	GameState.clear_daily_challenge()
	GameState.current_level = level
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
