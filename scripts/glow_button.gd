extends Button
## Candy button (design v2): gradient + gloss + thick outline + 3D bottom
## face + chunky icon, drawn by a CandyFace child behind the text.
## Only the primary Play button breathes; every other button stays calm
## until hover/focus/press. Press = springy squash with overshoot release,
## entrance = staggered bounce-in.
##
## Other screens reuse the same look without changing their scene scripts'
## node types:  GlowButton.decorate_all(self)  in _ready().

const CandyFace := preload("res://scripts/candy_face.gd")
const INK := Color(0.098, 0.165, 0.235)

@export var accent_color: Color = Color(0, 0, 0, 0) # gradient bottom
@export var gradient_top: Color = Color(0, 0, 0, 0)
@export var face_color: Color = Color(0, 0, 0, 0) # dark 3D bottom face
@export var glow_color: Color = Color(0.451, 0.847, 0.898, 1.0)
@export var icon_kind: String = ""
@export var breathing: bool = false
@export var entrance_delay: float = 0.0
## Legacy v1 export kept so old scenes do not break; now the entrance delay.
@export var pulse_delay: float = 0.0


func _ready() -> void:
	var bottom := accent_color if accent_color.a > 0.0 else Color("8a5f36")
	var top := gradient_top if gradient_top.a > 0.0 else bottom.lightened(0.28)
	var face := face_color if face_color.a > 0.0 else bottom.darkened(0.42)
	decorate(self, top, bottom, face, glow_color, icon_kind, breathing,
		maxf(entrance_delay, pulse_delay))


func set_glow_strength(strength: float) -> void:
	var face := get_node_or_null("CandyFace")
	if face != null:
		face.call("set_glow_strength", strength)


static func decorate(button: Button, top: Color, bottom: Color, face_col: Color,
		glow: Color, icon: String = "", breathe: bool = false,
		delay: float = 0.0) -> void:
	if button.has_node("CandyFace"):
		return
	var face: Control = CandyFace.new()
	face.name = "CandyFace"
	face.set("top_color", top)
	face.set("bottom_color", bottom)
	face.set("face_color", face_col)
	face.set("glow_color", glow)
	face.set("icon_kind", icon)
	face.show_behind_parent = true
	button.add_child(face)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.offset_left = 0.0
	face.offset_top = 0.0
	face.offset_right = 0.0
	face.offset_bottom = 0.0

	# The button itself draws only text (+ focus ring); the face is candy.
	var icon_margin := 92.0 if not icon.is_empty() else 24.0
	# Centre the text truly when it fits between symmetric icon margins
	# (Play, Settings); long labels keep the extra room on the right.
	var right_margin := 24.0
	if not icon.is_empty():
		var font := button.get_theme_font(&"font")
		var font_size := button.get_theme_font_size(&"font_size")
		var text_width := font.get_string_size(button.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if button.custom_minimum_size.x - icon_margin * 2.0 >= text_width + 12.0:
			right_margin = icon_margin
	for state in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		style.content_margin_left = icon_margin
		style.content_margin_right = right_margin
		style.content_margin_top = 6.0
		style.content_margin_bottom = 15.0
		button.add_theme_stylebox_override(state, style)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.set_border_width_all(4)
	focus.border_color = Color(1, 1, 1, 0.95)
	focus.set_corner_radius_all(20)
	focus.content_margin_left = icon_margin
	focus.content_margin_right = right_margin
	focus.content_margin_top = 6.0
	focus.content_margin_bottom = 15.0
	button.add_theme_stylebox_override(&"focus", focus)
	button.add_theme_color_override(&"font_color", Color.WHITE)
	button.add_theme_color_override(&"font_hover_color", Color.WHITE)
	button.add_theme_color_override(&"font_pressed_color", Color.WHITE)
	button.add_theme_color_override(&"font_focus_color", Color.WHITE)
	button.add_theme_color_override(&"font_disabled_color", Color(0.824, 0.871, 0.918))
	button.add_theme_color_override(&"font_outline_color", INK)
	button.add_theme_constant_override(&"outline_size", 7)
	button.set_meta("candy_breathing", breathe)

	button.mouse_entered.connect(func() -> void: _set_hover(button, true))
	button.mouse_exited.connect(func() -> void: _set_hover(button, false))
	button.focus_entered.connect(func() -> void: _set_hover(button, true))
	button.focus_exited.connect(func() -> void: _set_hover(button, false))
	button.button_down.connect(func() -> void: _set_pressed(button, true))
	button.button_up.connect(func() -> void: _set_pressed(button, false))

	# Staggered bounce-in entrance. Never invisible: the fade starts at
	# 0.65 alpha (owner rule: interface big and immediately visible), and
	# the tween runs even if the tree is paused, so a pause leaked from a
	# match can never leave menu buttons faded out forever (QA bot found
	# Settings nearly invisible on the menu screenshot).
	button.pivot_offset = button.size * 0.5
	button.resized.connect(func() -> void: button.pivot_offset = button.size * 0.5)
	button.scale = Vector2.ONE * 0.88
	button.modulate.a = 0.65
	var entrance := button.create_tween()
	entrance.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	entrance.tween_interval(delay)
	entrance.tween_property(button, "modulate:a", 1.0, 0.12)
	entrance.parallel().tween_property(button, "scale", Vector2.ONE * 1.04, 0.20) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrance.tween_property(button, "scale", Vector2.ONE, 0.10) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if breathe:
		entrance.tween_callback(func() -> void: _start_breathing(button))


static func _face(button: Button) -> Control:
	return button.get_node_or_null("CandyFace") as Control


static func _kill_scale_tween(button: Button) -> void:
	if button.has_meta("candy_scale_tween"):
		var tween := button.get_meta("candy_scale_tween") as Tween
		if tween != null and tween.is_valid():
			tween.kill()


static func _scale_to(button: Button, target: float, duration: float,
		trans: Tween.TransitionType = Tween.TRANS_BACK) -> void:
	_kill_scale_tween(button)
	button.pivot_offset = button.size * 0.5
	var tween := button.create_tween()
	tween.set_trans(trans).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * target, duration)
	button.set_meta("candy_scale_tween", tween)


static func _start_breathing(button: Button) -> void:
	if not button.is_inside_tree():
		return
	_kill_scale_tween(button)
	var face := _face(button)
	var tween := button.create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * 1.025, 1.3)
	if face != null:
		tween.parallel().tween_method(
			func(v: float) -> void:
				face.call("set_glow_strength", v), 0.0, 1.0, 1.3)
	tween.tween_property(button, "scale", Vector2.ONE, 1.3)
	if face != null:
		tween.parallel().tween_method(
			func(v: float) -> void:
				face.call("set_glow_strength", v), 1.0, 0.0, 1.3)
	button.set_meta("candy_scale_tween", tween)


static func _set_hover(button: Button, on: bool) -> void:
	var face := _face(button)
	if face != null:
		face.set("hovered", on)
		face.queue_redraw()
	if button.disabled or bool(button.get_meta("candy_breathing", false)):
		return
	if on:
		_scale_to(button, 1.02, 0.14)
	elif not button.button_pressed:
		_scale_to(button, 1.0, 0.14)


static func _set_pressed(button: Button, down: bool) -> void:
	var face := _face(button)
	if face != null:
		face.set("pressed_down", down)
		face.queue_redraw()
	if down:
		_scale_to(button, 0.96, 0.07, Tween.TRANS_SINE)
	else:
		_kill_scale_tween(button)
		button.pivot_offset = button.size * 0.5
		var tween := button.create_tween()
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(button, "scale", Vector2.ONE * 1.035, 0.09)
		tween.tween_property(button, "scale", Vector2.ONE, 0.09)
		if bool(button.get_meta("candy_breathing", false)):
			tween.tween_callback(func() -> void: _start_breathing(button))
		button.set_meta("candy_scale_tween", tween)


## Decorate every plain Button under root (not OptionButton/CheckBox) with
## the candy look, palette picked from the button name/text.
static func decorate_all(root: Node) -> void:
	var buttons: Array[Button] = []
	_collect_buttons(root, buttons)
	var cycle: Array[Array] = [
		[Color("c79a5b"), Color("8a5f36"), Color("5f3f22")],
		[Color("8fbf5a"), Color("5d9440"), Color("3d6629")],
		[Color("e2b773"), Color("c98a3d"), Color("96621f")],
	]
	for i in range(buttons.size()):
		var button := buttons[i]
		if button.has_node("CandyFace") or button.get_script() != null:
			continue
		var key := (button.name + " " + button.text).to_lower()
		var palette: Array
		var breathe := false
		if key.contains("back") or key.contains("exit") or key.contains("close") \
				or key.contains("cancel") or key.contains("settings"):
			palette = [Color("a08a6d"), Color("7d6750"), Color("574636")]
		elif key.contains("start") or key.contains("create") or key.contains("play") \
				or key.contains("resume") or key.contains("claim") or key.contains("buy"):
			palette = [Color("80bf69"), Color("5ea450"), Color("427738")]
			breathe = key.contains("start") or key.contains("play")
		elif key.contains("shop"):
			palette = [Color("e59e87"), Color("d47057"), Color("9f4e3c")]
		elif key.contains("contract"):
			palette = [Color("e2b773"), Color("d59445"), Color("a46b2d")]
		else:
			palette = cycle[i % cycle.size()]
		decorate(button, palette[0], palette[1], palette[2],
			(palette[0] as Color).lightened(0.15), "", breathe,
			minf(float(i) * 0.045, 0.3))


static func _collect_buttons(node: Node, out: Array[Button]) -> void:
	for child in node.get_children():
		if child is Button and not child is OptionButton \
				and not child is CheckBox and not child is CheckButton:
			out.append(child as Button)
		_collect_buttons(child, out)
