extends SceneTree
# godot --headless --path . --script res://tests/player_sprite_test.gd
# Regression: the player sprite must not be a solid dark square again.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var texture: Texture2D = load("res://sprites/player.png") as Texture2D
	_check(texture != null, "Player sprite texture failed to load")
	if texture != null:
		var image: Image = texture.get_image()
		_check(image != null and not image.is_empty(), "Player sprite image is empty")
		if image != null and not image.is_empty():
			_check(image.get_width() == 50 and image.get_height() == 50,
					"Player sprite must stay 50x50 to match the 40x40 collision")
			var colors: Dictionary = {}
			var transparent: int = 0
			var bright: int = 0
			var opaque: int = 0
			for y: int in image.get_height():
				for x: int in image.get_width():
					var pixel: Color = image.get_pixel(x, y)
					if pixel.a < 0.05:
						transparent += 1
						continue
					opaque += 1
					colors[pixel] = true
					if pixel.get_luminance() > 0.55:
						bright += 1
			_check(colors.size() > 20,
					"Player sprite is (nearly) a single solid colour: %d colours" % colors.size())
			_check(transparent > 200,
					"Player sprite needs a transparent background, got %d clear pixels" % transparent)
			_check(opaque > 400 and opaque < 2000,
					"Player silhouette should fill part of the tile, got %d opaque pixels" % opaque)
			_check(bright > 100,
					"Player sprite needs bright, readable accents, got %d bright pixels" % bright)
	print("Player sprite regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
