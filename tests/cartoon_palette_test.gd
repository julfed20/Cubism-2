extends SceneTree
# godot --headless --path . --script res://tests/cartoon_palette_test.gd
# Regression (owner 2026-12-23: «графика кислотная, цвета не подходят
# друг к другу»): the unified cartoon palette must stay non-acid —
# large surfaces capped in saturation, no simultaneous lime/cyan/
# magenta/violet button rainbow, and lightness contrast between
# ground, characters and panels (readability by value, not neon).

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _lum(c: Color) -> float:
	return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b


func _run() -> void:
	# Большие поверхности: насыщенность ограничена.
	for c: Color in [CartoonPalette.GRASS, CartoonPalette.SKY_TOP,
			CartoonPalette.WATER, CartoonPalette.ASPHALT,
			CartoonPalette.SIDEWALK, CartoonPalette.PANEL]:
		_check(c.s <= 0.62, "Large surface too saturated: %s" % c)
	# Кнопки: ни одного кислотного оттенка (лайм/циан/маджента/фиолет
	# на высокой насыщенности).
	for ramp: Array in [CartoonPalette.UI_PRIMARY, CartoonPalette.UI_BLUE,
			CartoonPalette.UI_TEAL, CartoonPalette.UI_GOLD,
			CartoonPalette.UI_CORAL, CartoonPalette.UI_SLATE]:
		for c: Color in ramp:
			_check(c.s <= 0.78, "Button color too saturated: %s" % c)
			_check(not (c.h > 0.72 and c.h < 0.95 and c.s > 0.35),
				"Violet/magenta button crept back: %s" % c)
	# Контраст светлотой: земля светлее зомби и чернил, панель темнее
	# белого текста, герой теплее/ярче асфальта.
	_check(_lum(CartoonPalette.GRASS) > _lum(CartoonPalette.ZOMBIE_SKIN),
		"Grass must stay lighter than zombie skin")
	_check(_lum(CartoonPalette.SNOW) > _lum(CartoonPalette.SPRUCE) + 0.3,
		"Snow/spruce value contrast lost")
	_check(_lum(CartoonPalette.PAPER) > _lum(CartoonPalette.PANEL) + 0.5,
		"Text/panel value contrast lost")
	_check(_lum(CartoonPalette.HERO_JACKET) > _lum(CartoonPalette.ASPHALT),
		"Hero jacket must pop on asphalt by value")
	_check(_lum(CartoonPalette.SIDEWALK) > _lum(CartoonPalette.ASPHALT) + 0.15,
		"Sidewalk/asphalt value contrast lost")
	# Трава тёплая (жёлто-зелёная), а не холодный изумруд.
	_check(CartoonPalette.GRASS.h > 0.22 and CartoonPalette.GRASS.h < 0.36,
		"Grass hue left the warm leaf family")
	# Снег не чисто белый, Санта не алый неон.
	_check(CartoonPalette.SNOW.v < 0.99, "Snow is pure white again")
	_check(CartoonPalette.SANTA.s <= 0.68, "Santa red is neon again")
	print("cartoon_palette_test failures: ", failures)
	quit(1 if failures > 0 else 0)
