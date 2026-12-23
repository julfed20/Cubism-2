extends Control
## Front door with no door: the player already waited for the browser
## build to load, so a menu would be a second wait. Every launch goes
## straight into the action scene (classic Island, zombie ring closing
## in -- staged by game.gd, controls taught in the fight by hud.gd).
## The menu is one tap away inside that scene, not before it.
## This scene draws nothing and lives for one frame.

const GAME_SCENE: String = "res://scenes/Game.tscn"
const MENU_SCENE: String = "res://scenes/MainMenu.tscn"


func _ready() -> void:
	if GameState.register_launch():
		NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
		GameState.current_mode = "classic"
		GameState.current_level = 1
		get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
	else:
		get_tree().change_scene_to_file.call_deferred(MENU_SCENE)
