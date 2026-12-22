extends Button
## Juicy menu button: soft glow pulse, optional accent tint per button and a
## springy squash while pressed. The chunky rounded look itself comes from
## scenes/MenuTheme.tres; this script only animates its own copies of the
## theme styles so the shared theme is never mutated.

@export var pulse_delay: float = 0.0
@export var cycle_duration: float = 2.4
@export var dim_brightness: float = 0.86
@export var glow_color: Color = Color(0.35, 0.82, 1.0, 1.0)
## When alpha > 0, recolor this button (hero Play, amber Contracts, ...).
## The darker 3D bottom lip and hover/pressed shades derive from it.
@export var accent_color: Color = Color(0, 0, 0, 0)

var _glow_styles: Array[StyleBoxFlat] = []
var _squash_tween: Tween


func _ready() -> void:
	# Each button gets its own styles so the animated glow does not change the
	# shared menu theme or buttons on other screens.
	for style_name in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
		var style := get_theme_stylebox(style_name)
		if style is StyleBoxFlat:
			var glow_style := style.duplicate() as StyleBoxFlat
			if accent_color.a > 0.0 and style_name != &"focus" and style_name != &"disabled":
				glow_style.bg_color = _accent_shade(style_name)
				glow_style.border_color = accent_color.darkened(0.55)
			glow_style.shadow_offset = Vector2(0, 5)
			add_theme_stylebox_override(style_name, glow_style)
			_glow_styles.append(glow_style)

	set_glow_strength(1.0)
	button_down.connect(_squash.bind(0.94))
	button_up.connect(_squash.bind(1.0))
	mouse_exited.connect(_squash.bind(1.0))

	var pulse := create_tween().set_loops()
	pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_interval(pulse_delay)
	pulse.tween_method(set_glow_strength, 1.0, 0.0, cycle_duration)
	pulse.tween_method(set_glow_strength, 0.0, 1.0, cycle_duration)


func _accent_shade(style_name: StringName) -> Color:
	match style_name:
		&"hover":
			return accent_color.lightened(0.16)
		&"pressed":
			return accent_color.darkened(0.18)
		_:
			return accent_color


func _squash(amount: float) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	pivot_offset = size * 0.5
	_squash_tween = create_tween()
	_squash_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_squash_tween.tween_property(self, "scale", Vector2.ONE * amount, 0.14)


func set_glow_strength(strength: float) -> void:
	var amount := clampf(strength, 0.0, 1.0)
	var brightness := lerpf(dim_brightness, 1.0, amount)
	modulate = Color(brightness, brightness, brightness, 1.0)

	for style in _glow_styles:
		style.shadow_color = Color(glow_color, lerpf(0.10, 0.55, amount))
		style.shadow_size = roundi(lerpf(4.0, 16.0, amount))
