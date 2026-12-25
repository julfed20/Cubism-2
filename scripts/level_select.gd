extends Control

func _ready() -> void:
	SafeArea.apply_to(self)
	preload("res://scripts/glow_button.gd").decorate_all(self)
	_equalize_mode_cards()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_equalize_mode_cards()


## Mode cards stay one size in every language: a long RU/SAH card
## title used to widen only its grid column (564 vs 636), so the
## 2x2 grid read crooked. Every card takes the widest minimum.
func _equalize_mode_cards() -> void:
	var cards: Array[Button] = []
	for card_name: String in ["Level1", "Level2", "Level3", "Level4"]:
		var card: Button = get_node_or_null(
				"Center/Levels/" + card_name) as Button
		if card != null:
			card.custom_minimum_size.x = 560.0
			cards.append(card)
	var widest: float = 560.0
	for card: Button in cards:
		widest = maxf(widest, card.get_combined_minimum_size().x)
	for card: Button in cards:
		card.custom_minimum_size.x = widest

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
