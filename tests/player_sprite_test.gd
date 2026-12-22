extends SceneTree
# godot --headless --path . --script res://tests/player_sprite_test.gd
# Regression: the hero atlas (sprites/hero_sheet.png, 8x3 frames of 96x96:
# idle 4 / walk 8 / dash 2) must load, every used frame must be a real
# readable character (not a solid square), and walk frames must actually
# differ from each other — a duplicated frame would freeze the cycle.

var failures: int = 0
const FRAME: int = 96
const USED_FRAMES: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0),
	Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1),
	Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1),
	Vector2i(0, 2), Vector2i(1, 2),
]


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _frame_stats(image: Image, col: int, row: int) -> Dictionary:
	var colors: Dictionary = {}
	var transparent: int = 0
	var bright: int = 0
	var opaque: int = 0
	for y in FRAME:
		for x in FRAME:
			var pixel: Color = image.get_pixel(col * FRAME + x, row * FRAME + y)
			if pixel.a < 0.05:
				transparent += 1
				continue
			opaque += 1
			colors[pixel] = true
			if pixel.get_luminance() > 0.55:
				bright += 1
	return {"colors": colors.size(), "transparent": transparent,
			"bright": bright, "opaque": opaque}


func _frame_difference(image: Image, a: Vector2i, b: Vector2i) -> int:
	var different: int = 0
	for y in FRAME:
		for x in FRAME:
			var pa: Color = image.get_pixel(a.x * FRAME + x, a.y * FRAME + y)
			var pb: Color = image.get_pixel(b.x * FRAME + x, b.y * FRAME + y)
			var rgb_diff: float = absf(pa.r - pb.r) + absf(pa.g - pb.g) + absf(pa.b - pb.b)
			if absf(pa.a - pb.a) > 0.1 or (pa.a > 0.1 and rgb_diff > 0.3):
				different += 1
	return different


func _run() -> void:
	var texture: Texture2D = load("res://sprites/hero_sheet.png") as Texture2D
	_check(texture != null, "Hero sheet texture failed to load")
	if texture != null:
		var image: Image = texture.get_image()
		_check(image != null and not image.is_empty(), "Hero sheet image is empty")
		if image != null and not image.is_empty():
			_check(image.get_width() == FRAME * 8 and image.get_height() == FRAME * 3,
					"Hero sheet must be 768x288 (8x3 frames of 96), got %dx%d"
					% [image.get_width(), image.get_height()])
			for cell in USED_FRAMES:
				var stats := _frame_stats(image, cell.x, cell.y)
				var where := "frame (%d,%d)" % [cell.x, cell.y]
				_check(stats["colors"] > 20,
						"Hero %s is (nearly) a single solid colour: %d colours"
						% [where, stats["colors"]])
				_check(stats["transparent"] > 2000,
						"Hero %s needs a transparent background, got %d clear pixels"
						% [where, stats["transparent"]])
				_check(stats["opaque"] > 1500 and stats["opaque"] < 6500,
						"Hero %s silhouette should fill part of the frame, got %d opaque pixels"
						% [where, stats["opaque"]])
				_check(stats["bright"] > 200,
						"Hero %s needs bright, readable accents, got %d bright pixels"
						% [where, stats["bright"]])
			# Consecutive walk frames must visibly differ (legs/arms move),
			# and opposite contact poses must not be identical copies.
			for col in 8:
				var next_col: int = (col + 1) % 8
				var diff := _frame_difference(image, Vector2i(col, 1), Vector2i(next_col, 1))
				_check(diff > 150,
						"Walk frames %d and %d barely differ (%d px)" % [col, next_col, diff])
			_check(_frame_difference(image, Vector2i(0, 0), Vector2i(2, 0)) > 40,
					"Idle breathing frames are identical")
			_check(_frame_difference(image, Vector2i(0, 2), Vector2i(1, 2)) > 150,
					"Dash poses are identical")
	print("Player sprite regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
