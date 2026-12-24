extends Control
## Coin shop: permanent hero upgrades bought with banked match coins.
## Cards are built in code like Contracts; levels/costs live in GameState.

const INK := Color(0.027, 0.059, 0.098)
const GOLD := Color(0.863, 0.702, 0.259)
const ACCENTS: Array[Color] = [Color(0.439, 0.827, 0.322), Color(0.878, 0.463, 0.341), Color(0.243, 0.745, 0.859), Color(0.914, 0.706, 0.298), Color(0.243, 0.557, 0.541), Color(0.416, 0.478, 0.612)]
const ICONS: Dictionary = {"vitality": "♥", "power": "⚔", "speed": "⚡",
		"dash": "➤", "magnet": "◎", "toughness": "◆"}
const DESCRIPTIONS: Dictionary = {
	"vitality": "+10 max health / level",
	"power": "+5% damage / level",
	"speed": "+3% move speed / level",
	"dash": "-8% dash cooldown / level",
	"magnet": "+12% coin magnet / level",
	"toughness": "-3% damage taken / level",
}

@onready var cards: GridContainer = %Cards
@onready var coins_label: Label = %Coins
@onready var feedback: Label = %Feedback
var _rows: Dictionary = {}
var _button_tweens: Dictionary = {}
var _feedback_tween: Tween


func _ready() -> void:
	Analytics.track("shop_opened",
		{"first_time": Analytics.first_time("shop")})
	SafeArea.apply_to(self)
	var local_theme: Theme = theme.duplicate() as Theme
	local_theme.set_color("font_color", "Label", Color.WHITE)
	local_theme.set_color("font_outline_color", "Label", INK)
	local_theme.set_constant("outline_size", "Label", 4)
	theme = local_theme
	_style_button($Margin/Content/Header/Back, Color(0.325, 0.773, 0.875))
	_build_cards()
	GameState.contracts_changed.connect(_refresh)
	UISoundManager.bind_buttons(self)
	LanguageManager.language_changed.connect(_on_language_changed)
	UISoundManager.play_ui_sound("menu_open.wav")
	$Margin.modulate.a = 0.0
	create_tween().tween_property($Margin, "modulate:a", 1.0, 0.3)


func _box(color: Color, radius: int = 18, chunky: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(5 if chunky else 4)
	if chunky:
		# Candy 3D bottom face + colored glow shadow (design v2).
		style.border_width_bottom = 9
		style.shadow_color = Color(color, 0.45)
		style.shadow_size = 9
	style.set_corner_radius_all(radius)
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 16.0
	style.content_margin_bottom = 16.0
	if not chunky:
		style.shadow_color = Color(0, 0, 0, 0.4)
		style.shadow_size = 5
	style.shadow_offset = Vector2(0, 6 if chunky else 5)
	return style


func _label(value: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _build_cards() -> void:
	for child: Node in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	_rows.clear()
	for index: int in range(GameState.UPGRADE_DEFINITIONS.size()):
		_create_card(GameState.UPGRADE_DEFINITIONS[index], index)
	_refresh()


func _create_card(definition: Dictionary, index: int) -> void:
	var id: String = str(definition["id"])
	var accent: Color = ACCENTS[index % ACCENTS.size()]
	var panel := PanelContainer.new()
	panel.name = id
	panel.custom_minimum_size = Vector2(300, 240)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(accent.darkened(0.36)))
	cards.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 6)
	panel.add_child(content)
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 10)
	var icon_label := _label(str(ICONS.get(id, "★")), 36, accent.lightened(0.45))
	icon_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_row.add_child(icon_label)
	var title_label := _label(tr(str(definition["title"])).to_upper(), 30)
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_row.add_child(title_label)
	content.add_child(title_row)
	var description := _label(tr(str(DESCRIPTIONS.get(id, ""))), 24)
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	description.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(description)
	var pips := _label("", 26, GOLD)
	content.add_child(pips)
	var buy := Button.new()
	buy.custom_minimum_size.y = 76
	buy.add_theme_font_size_override("font_size", 28)
	_style_button(buy, GOLD)
	buy.pressed.connect(_buy.bind(id))
	content.add_child(buy)
	_rows[id] = {"pips": pips, "buy": buy}


func _style_button(button: Button, color: Color) -> void:
	button.add_theme_stylebox_override("normal", _box(color, 16, true))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.15), 16, true))
	button.add_theme_stylebox_override("pressed", _box(color.darkened(0.12), 16, true))
	button.add_theme_stylebox_override("disabled", _box(Color(0.227, 0.325, 0.424), 16, true))
	var focus := _box(Color.TRANSPARENT, 14)
	focus.border_color = Color.WHITE
	focus.shadow_size = 0
	button.add_theme_stylebox_override("focus", focus)
	var text_color := INK if color.get_luminance() > 0.55 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, text_color)
	button.add_theme_color_override("font_outline_color", INK)
	button.add_theme_constant_override("outline_size", 5)
	button.add_theme_color_override("font_disabled_color", Color(0.769, 0.855, 0.933))
	button.button_down.connect(_animate_button.bind(button, 0.95))
	button.button_up.connect(_animate_button.bind(button, 1.0))


func _animate_button(button: Button, amount: float) -> void:
	if _button_tweens.has(button):
		var previous: Tween = _button_tweens[button]
		previous.kill()
	button.pivot_offset = button.size * 0.5
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE * amount, 0.18)
	_button_tweens[button] = tween


func _refresh() -> void:
	for definition: Dictionary in GameState.UPGRADE_DEFINITIONS:
		var id: String = str(definition["id"])
		if not _rows.has(id):
			continue
		var row: Dictionary = _rows[id]
		var level: int = GameState.get_upgrade_level(id)
		var max_level: int = int(definition["max_level"])
		var cost: int = GameState.upgrade_cost(id)
		(row["pips"] as Label).text = "●".repeat(level) \
				+ "○".repeat(max_level - level) + "  " \
				+ tr("Level %d / %d") % [level, max_level]
		var buy: Button = row["buy"]
		if cost < 0:
			buy.text = tr("MAX LEVEL")
			buy.disabled = true
		else:
			buy.text = tr("UPGRADE • %d COINS") % cost
			buy.disabled = GameState.coins < cost
	coins_label.text = tr("COINS: %d") % GameState.coins


func _buy(upgrade_id: String) -> void:
	if GameState.buy_upgrade(upgrade_id):
		Analytics.track("upgrade_bought", {"upgrade": upgrade_id,
			"first_time": Analytics.first_time("upgrade")})
		UISoundManager.play_ui_sound("pickup.wav")
		_show_feedback(tr("Upgrade bought! It works in every match."))
	else:
		_show_feedback(tr("Not enough coins yet — koryagi drop them!"))
	_refresh()


func _show_feedback(message: String) -> void:
	if _feedback_tween != null:
		_feedback_tween.kill()
	feedback.text = message
	feedback.modulate.a = 1.0
	_feedback_tween = create_tween()
	_feedback_tween.tween_interval(3.0)
	_feedback_tween.tween_property(feedback, "modulate:a", 0.0, 0.4)


func _on_language_changed(_language_code: String) -> void:
	_build_cards()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_pressed()
