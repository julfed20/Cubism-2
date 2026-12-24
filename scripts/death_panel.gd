extends Control
## Death / defeat / victory screen: the big title over the open game
## view, HUD hidden, respawn countdown under it. Dying in the ring
## test means newcomer: countdown, then the safe task tutorial.
## Victory (ring won) smoothly fades to the menu on its own;
## tutorial done fades straight into a Classic run instead (owner
## 2026-12-24: let them play, no menu in between). Defeat exits on
## any tap/click/key after a short grace period, so the fire tap
## held at death cannot exit by accident.

const EXIT_GRACE_SECONDS: float = 1.2

@onready var title_label: Label = $TitleLabel

var _timer: float = 0.0
var _active: bool = false
var _respawn_time: float = 5.0
var _defeat: bool = false
var _defeat_elapsed: float = 0.0
var _subtitle_label: Label
var _to_tutorial: bool = false
var _victory: bool = false
var _fade: ColorRect
var _fade_destination: String = "menu"

signal respawn_requested


func _ready() -> void:
	_subtitle_label = Label.new()
	_subtitle_label.name = "SubtitleLabel"
	_subtitle_label.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	_subtitle_label.offset_top = 110.0
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_label.add_theme_font_size_override("font_size", 44)
	_subtitle_label.add_theme_color_override("font_color", Color.WHITE)
	_subtitle_label.add_theme_color_override("font_outline_color",
			Color(0.08, 0.05, 0.1))
	_subtitle_label.add_theme_constant_override("outline_size", 10)
	_subtitle_label.visible = false
	add_child(_subtitle_label)
	_fade = ColorRect.new()
	_fade.name = "MenuFade"
	_fade.color = Color(0.02, 0.04, 0.09, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.visible = false
	add_child(_fade)


func show_death(seconds: float = 5.0) -> void:
	# Ring test lost: no respawn in the ring -- countdown, then the
	# safe tutorial teaches, then Classic starts right away.
	var game: Node = get_node_or_null("../..")
	_to_tutorial = NetworkManager.is_single \
			and GameState.launch_stage() == GameState.STAGE_RING \
			and game != null \
			and game.get("opening_action_active") == true
	_respawn_time = 3.0 if _to_tutorial else seconds
	_timer = _respawn_time
	_active = true
	_defeat = false
	_victory = false
	visible = true
	_reset_title(tr("You died"), Color(1, 0.42, 0.36))
	_subtitle_label.visible = true
	_update_countdown_text()
	_set_hud_hidden(true)


func show_defeat(_reason: String = "You were eliminated") -> void:
	_active = false
	_defeat = true
	_victory = false
	_defeat_elapsed = 0.0
	visible = true
	_reset_title(tr("DEFEAT"), Color(1, 0.42, 0.36))
	_subtitle_label.visible = false
	_set_hud_hidden(true)


## Victory: NO title, no reward ceremony (owner playtest
## 2026-12-23: after the VICTORY inscription and the coin shower
## the player feels done and sees no reason to keep playing).
## The last kill lands, then the game simply, smoothly fades
## into the menu with no warning.
func show_victory(_reason: String = "") -> void:
	_fade_destination = "menu"
	_active = false
	_defeat = true
	_victory = true
	_defeat_elapsed = 0.0
	visible = true
	title_label.visible = false
	_subtitle_label.visible = false
	_set_hud_hidden(true)
	var tween: Tween = create_tween()
	tween.tween_interval(0.35)
	tween.tween_callback(_fade_to_menu)


## Tutorial done: same wordless fade, but into Classic, not the
## menu (owner 2026-12-24).
func fade_to_classic() -> void:
	_fade_destination = "classic"
	_active = false
	_defeat = true
	_victory = true
	_defeat_elapsed = 0.0
	visible = true
	title_label.visible = false
	_subtitle_label.visible = false
	_set_hud_hidden(true)
	var tween: Tween = create_tween()
	tween.tween_interval(0.35)
	tween.tween_callback(_fade_to_classic)


func fade_destination() -> String:
	return _fade_destination


func hide_panel() -> void:
	_active = false
	_defeat = false
	visible = false
	_set_hud_hidden(false)


func is_exit_ready() -> bool:
	return _defeat and visible and _defeat_elapsed >= EXIT_GRACE_SECONDS


func respawn_seconds_left() -> float:
	return maxf(0.0, _timer)


func _reset_title(text: String, color: Color) -> void:
	title_label.visible = true
	title_label.text = text
	title_label.add_theme_color_override("font_color", color)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.offset_top = 0.0


func _update_countdown_text() -> void:
	if _to_tutorial:
		_subtitle_label.text = tr("Now we will teach you — in %d") \
				% ceili(_timer)
	else:
		_subtitle_label.text = tr("Respawn in %d") % ceili(_timer)


func _set_hud_hidden(hidden: bool) -> void:
	var hud: Node = get_node_or_null("../../HUD")
	if hud != null and hud.has_method("set_death_mode"):
		hud.call("set_death_mode", hidden)


func _exit_to_menu() -> void:
	if _victory:
		_fade_to_menu()
		return
	_defeat = false
	NetworkManager.leave_game()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _fade_to_menu() -> void:
	_fade_to_scene("menu", "res://scenes/MainMenu.tscn", true)


func _fade_to_classic() -> void:
	_fade_to_scene("classic", "res://scenes/Game.tscn", false)


func _fade_to_scene(destination: String, scene: String,
		leave: bool) -> void:
	if _fade.visible:
		return
	_fade_destination = destination
	_defeat = false
	_fade.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.7)
	tween.tween_callback(func() -> void:
			if leave:
				NetworkManager.leave_game()
			get_tree().change_scene_to_file(scene))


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
	_update_countdown_text()
	if _timer <= 0.0:
		if _to_tutorial:
			_to_tutorial = false
			_active = false
			GameState.advance_onboarding(false)
			GameState.arm_tutorial_launch()
			GameState.current_mode = "classic"
			GameState.current_level = 1
			get_tree().change_scene_to_file("res://scenes/Game.tscn")
			return
		hide_panel()
		respawn_requested.emit()
