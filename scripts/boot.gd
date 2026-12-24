extends Control
## Front door of the onboarding chain (owner design 2026-12-23):
## ring fight with no help -> win earns the menu; lose and the safe
## tutorial teaches, then Classic starts immediately (2026-12-24).
## Boot only reads
## the persisted stage and goes straight there; it draws nothing and
## lives for one frame. The menu is earned, not a first wait.

const GAME_SCENE: String = "res://scenes/Game.tscn"
const MENU_SCENE: String = "res://scenes/MainMenu.tscn"


func _ready() -> void:
	if GameState.register_launch():
		var plan: Dictionary = GameState.launch_plan()
		NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
		GameState.current_mode = str(plan.get("mode", "classic"))
		GameState.current_level = int(plan.get("level", 1))
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
	else:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
