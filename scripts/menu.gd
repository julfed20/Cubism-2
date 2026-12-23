extends Control
## Main menu (design v2): living background scene, extruded 3D title —
## white "CUBISM" plus a single golden tilted "2" (no white "2" under it) —
## orange ribbon subtitle, candy buttons (glow_button).

const INK := Color(0.094, 0.141, 0.239)
const TITLE_WORD := "CUBISM"
const TITLE_FULL := "CUBISM 2" # only for measuring the whole logo width

@onready var title: Label = $Center/Buttons/Title
@onready var subtitle: Label = $Center/Buttons/Subtitle

var _gold_two: Label


func _ready() -> void:
	SafeArea.apply_to(self)
	_layout_buttons()
	get_viewport().size_changed.connect(_layout_buttons)
	UISoundManager.bind_buttons(self)
	UISoundManager.play_ui_sound("menu_open.wav")
	_build_title_extrude()
	# Gentle title sway + ribbon pop; buttons bounce in via glow_button.
	title.pivot_offset = title.size * 0.5
	title.resized.connect(func() -> void:
		title.pivot_offset = title.size * 0.5
		_place_gold_two())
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


func _build_title_extrude() -> void:
	# The white face is only "CUBISM": the "2" exists once, in gold.
	# (It used to be drawn white under the tilted gold one and peeked out
	# from behind it, reading as two digits.) The title box is exactly as
	# wide as the full "CUBISM 2" logo and centred in the menu column, so
	# the word sits left and the gold "2" takes the right end.
	title.text = TITLE_WORD
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var font := title.get_theme_font("font")
	var font_size := title.get_theme_font_size("font_size")
	title.custom_minimum_size.x = font.get_string_size(TITLE_FULL,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	# Blue extrude layers + soft shadow behind the white title face.
	for i in range(2, 0, -1): # shadow + blue extrude; more layers cost FPS
		var layer := Label.new()
		layer.text = TITLE_WORD
		layer.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		layer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		layer.show_behind_parent = true
		layer.add_theme_font_size_override("font_size",
			title.get_theme_font_size("font_size"))
		layer.add_theme_color_override("font_color",
			Color(0, 0, 0, 0.35) if i == 2 else Color("3d6db3"))
		layer.add_theme_color_override("font_outline_color", INK)
		layer.add_theme_constant_override("outline_size", 10)
		title.add_child(layer)
		layer.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.offset_left = 0.0
		layer.offset_right = 0.0
		layer.offset_top = float(i) * 5.5
		layer.offset_bottom = float(i) * 5.5
	# The one and only "2": golden and tilted.
	_gold_two = Label.new()
	_gold_two.name = "GoldTwo"
	_gold_two.text = "2"
	_gold_two.mouse_filter = MOUSE_FILTER_IGNORE
	_gold_two.add_theme_font_size_override("font_size",
		title.get_theme_font_size("font_size"))
	_gold_two.add_theme_color_override("font_color", Color("ffd455"))
	_gold_two.add_theme_color_override("font_outline_color", INK)
	_gold_two.add_theme_constant_override("outline_size", 10)
	title.add_child(_gold_two)
	_place_gold_two.call_deferred()


func _place_gold_two() -> void:
	if _gold_two == null or title.size.x <= 0.0:
		return
	var font := title.get_theme_font("font")
	var font_size := title.get_theme_font_size("font_size")
	var two_width := font.get_string_size("2",
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var two_height := font.get_height(font_size)
	_gold_two.size = Vector2(two_width, two_height)
	# Right end of the logo box: same spot the white "2" used to occupy.
	_gold_two.position = Vector2(
		title.size.x - two_width,
		(title.size.y - two_height) * 0.5)
	_gold_two.pivot_offset = _gold_two.size * 0.5
	_gold_two.rotation = deg_to_rad(-6.0)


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
## narrow fixed column on wide phones, but the design-v2 hierarchy is
## preserved at every width: Play is the huge primary action
## (>= 700x128), Find Match/Create Room and Contracts/Shop are pairs
## (>= 342x100), Settings stays a quiet secondary (320x84).
func _layout_buttons() -> void:
	var viewport_width: float = get_viewport_rect().size.x
	var column_width: float = clampf(viewport_width * 0.42, 700.0, 820.0)
	for child: Node in $Center/Buttons.get_children():
		if child is Button:
			var button: Button = child as Button
			if button.name == "Settings":
				button.custom_minimum_size = Vector2(320.0, 84.0)
			else:
				button.custom_minimum_size = Vector2(column_width, 128.0)
		elif child is HBoxContainer:
			var pair_width: float = (column_width - 16.0) * 0.5
			for pair_child: Node in child.get_children():
				if pair_child is Button:
					(pair_child as Button).custom_minimum_size = Vector2(pair_width, 100.0)
