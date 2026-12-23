extends Control
## Death / defeat screen: ONLY the big title over the open game
## view. No full-screen dim, no countdown or reason text, no Exit
## button, and the whole HUD (health, coins, timer, slots, buttons,
## joystick, pause/shop) hides until respawn.
##
## Leaving after a defeat needs no visible button: once a short
## grace period has passed (so the fire tap held at the moment of
## death cannot throw the player into the menu), any tap, click or
## key press exits to the main menu. Respawnable death ignores
## input and returns on its own timer as before.

const EXIT_GRACE_SECONDS: float = 1.2

@onready var title_label: Label = $TitleLabel

var _timer: float = 0.0
var _active: bool = false
var _respawn_time: float = 5.0
var _defeat: bool = false
var _defeat_elapsed: float = 0.0

signal respawn_requested


func show_death(seconds: float = 5.0) -> void:
	_respawn_time = seconds
	_timer = _respawn_time
	_active = true
	_defeat = false
	visible = true
	title_label.text = tr("You died")
	_set_hud_hidden(true)


func show_defeat(_reason: String = "You were eliminated") -> void:
	# The reason/countdown is intentionally not shown any more:
	# the screen is the title over the open game, nothing else.
	_active = false
	_defeat = true
	_defeat_elapsed = 0.0
	visible = true
	title_label.text = tr("DEFEAT")
	_set_hud_hidden(true)


func hide_panel() -> void:
	_active = false
	_defeat = false
	visible = false
	_set_hud_hidden(false)


func is_exit_ready() -> bool:
	return _defeat and visible and _defeat_elapsed >= EXIT_GRACE_SECONDS


func _set_hud_hidden(hidden: bool) -> void:
	var hud: Node = get_node_or_null("../../HUD")
	if hud != null and hud.has_method("set_death_mode"):
		hud.call("set_death_mode", hidden)


func _exit_to_menu() -> void:
	_defeat = false
	NetworkManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _input(event: InputEvent) -> void:
	if not is_exit_ready():
		return
	var pressed: bool = false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	elif event is InputEventKey:
		var key := event as InputEventKey
		pressed = key.pressed and not key.echo
	if pressed:
		get_viewport().set_input_as_handled()
		_exit_to_menu()


func _process(delta: float) -> void:
	if _defeat:
		_defeat_elapsed += delta
		return
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		hide_panel()
		respawn_requested.emit()
