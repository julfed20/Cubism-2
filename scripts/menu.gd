extends Control
## Main menu (ROOTRING): living forest background scene, extruded amber
## ROOTRING title over the root ring drawn by menu_background, moss ribbon
## subtitle (the winter event swaps it for the New Year ribbon), candy
## buttons (glow_button).

const INK := Color(0.227, 0.145, 0.078) # dark bark

@onready var title: Label = $Center/Buttons/Title
@onready var subtitle: Label = $Center/Buttons/Subtitle

func _ready() -> void:
	# Version label always matches the build: CI bumps
	# application/config/version on every push, the scene text is only a
	# placeholder (it sat at 1.0.36 while the game was already 1.0.39).
	var version_label := get_node_or_null("Version") as Label
	if version_label != null:
		version_label.text = "ROOTRING " + str(
			ProjectSettings.get_setting("application/config/version", ""))
	SafeArea.apply_to(self)
	_layout_buttons()
	get_viewport().size_changed.connect(_layout_buttons)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")
	_build_title_extrude()
	# The painted ROOTRING root-ring logo (menu_background) is the
	# title now; the Label stays as its layout spacer (and keeps the
	# text for tests/accessibility), just not drawn twice.
	title.modulate.a = 0.0
	# Spacer height for the painted logo above the ribbon/buttons.
	title.custom_minimum_size.y = 200.0
	# Gentle title sway + ribbon pop; buttons bounce in via glow_button.
	title.pivot_offset = title.size * 0.5
	title.resized.connect(func() -> void:
		title.pivot_offset = title.size * 0.5)
	var sway := create_tween().set_loops()
	sway.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(title, "rotation", deg_to_rad(0.7), 1.7)
	sway.tween_property(title, "rotation", deg_to_rad(-0.7), 1.7)
	subtitle.pivot_offset = subtitle.size * 0.5
	subtitle.resized.connect(func() -> void:
		subtitle.pivot_offset = subtitle.size * 0.5)
	subtitle.rotation = deg_to_rad(-1.6)
	subtitle.scale = Vector2.ONE * 0.7
	subtitle.modulate.a = 0.0
	var pop := create_tween()
	pop.tween_interval(0.16)
	pop.tween_property(subtitle, "modulate:a", 1.0, 0.1)
	pop.parallel().tween_property(subtitle, "scale", Vector2.ONE * 1.06, 0.18) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(subtitle, "scale", Vector2.ONE, 0.09)
	_apply_online_availability(NetworkManager.online_supported())


func _build_title_extrude() -> void:
	# Bark-brown extrude layers + soft shadow behind the amber face.
	for i in range(2, 0, -1): # shadow + bark extrude; more layers cost FPS
		var layer := Label.new()
		layer.text = title.text
		layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		layer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.show_behind_parent = true
		layer.add_theme_font_size_override("font_size",
			title.get_theme_font_size("font_size"))
		layer.add_theme_color_override("font_color",
			Color(0, 0, 0, 0.35) if i == 2 else Color("7a4a21"))
		layer.add_theme_color_override("font_outline_color", INK)
		layer.add_theme_constant_override("outline_size", 10)
		title.add_child(layer)
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.offset_left = 0.0
		layer.offset_right = 0.0
		layer.offset_top = float(i) * 5.5
		layer.offset_bottom = float(i) * 5.5


func _on_compaign_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")

## Browser build has no online transport (ENet/UDP do not exist in a
## Godot web export): say so right in the menu instead of letting the
## player tap Find Match / Create Room into a dead screen. The note
## label carries the same translated string the room screens use.
func _apply_online_availability(supported: bool) -> void:
	for button_name: String in ["JoinRoom", "CreateRoom"]:
		var button := get_node_or_null(
			"Center/Buttons/RowOnline/" + button_name) as Button
		if button != null:
			button.disabled = not supported
			button.tooltip_text = "" if supported else tr(
				NetworkManager.STATUS_WEB_UNSUPPORTED)
			# CandyFace ignores the disabled state, so dim the whole
			# button (rgb only -- the entrance tween owns alpha).
			button.modulate = Color.WHITE if supported \
				else Color(0.52, 0.55, 0.6)
	var note := get_node_or_null("Center/Buttons/OnlineNote") as Label
	if note != null:
		note.visible = not supported
	# The note row must not push Settings off the bottom on a
	# 1080-tall screen: give its height back from the logo spacer.
	title.custom_minimum_size.y = 200.0 if supported else 165.0


func _on_join_room_pressed() -> void:
	if not NetworkManager.online_supported():
		return
	get_tree().change_scene_to_file("res://scenes/JoinRoom.tscn")

func _on_create_room_pressed() -> void:
	if not NetworkManager.online_supported():
		return
	get_tree().change_scene_to_file("res://scenes/CreateRoom.tscn")

func _on_settings_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Settings.tscn")

func _on_contracts_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Contracts.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")


## The menu column scales with the viewport instead of sitting as a
## narrow fixed column on wide phones, but the design-v2 hierarchy is
## preserved at every width: Play is the huge primary action
## (>= 700x128), Find Match/Create Room and Contracts/Shop are pairs
## (>= 342x100), Settings stays a quiet secondary (320x88).
func _layout_buttons() -> void:
	var viewport_width: float = get_viewport_rect().size.x
	var column_width: float = clampf(viewport_width * 0.42, 700.0, 820.0)
	for child: Node in $Center/Buttons.get_children():
		if child is Button:
			var button: Button = child as Button
			if button.name == "Settings":
				button.custom_minimum_size = Vector2(320.0, 88.0)
			else:
				button.custom_minimum_size = Vector2(column_width, 128.0)
		elif child is HBoxContainer:
			var pair_width: float = (column_width - 16.0) * 0.5
			for pair_child: Node in child.get_children():
				if pair_child is Button:
					(pair_child as Button).custom_minimum_size = Vector2(pair_width, 100.0)
