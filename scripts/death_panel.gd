extends Control

@onready var title_label: Label = $VBox/TitleLabel
@onready var countdown_label: Label = $VBox/CountdownLabel
@onready var exit_button: Button = $VBox/ExitButton

var _timer: float = 0.0
var _active: bool = false
var _respawn_time: float = 5.0

signal respawn_requested


func _ready() -> void:
	preload("res://scripts/glow_button.gd").decorate_all(self)
	exit_button.pressed.connect(_on_exit_pressed)


func show_death(seconds: float = 5.0) -> void:
	_respawn_time = seconds
	_timer = _respawn_time
	_active = true
	visible = true
	title_label.text = tr("You died")
	exit_button.visible = false
	countdown_label.text = tr("Respawn in: %s") % str(int(_timer))


func show_defeat(reason: String = "You were eliminated") -> void:
	_active = false
	visible = true
	title_label.text = tr("DEFEAT")
	countdown_label.text = tr(reason)
	exit_button.text = tr("Exit")
	exit_button.visible = true
	exit_button.grab_focus()


func _on_exit_pressed() -> void:
	NetworkManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_active = false
		visible = false
		respawn_requested.emit()
	else:
		countdown_label.text = tr("Respawn in: %s") % str(int(ceil(_timer)))
