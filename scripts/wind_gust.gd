extends Node2D
class_name GameWindGust

## One gust of the windstorm event (roadmap layer 2, seventh
## random match event): big cyan arrows telegraph the push
## direction across the arena, then the gust itself streaks
## leaves and white wind lines the same way. Visual only; the
## host applies the push, clients watch the same arrows.

var telegraph_seconds: float = 1.0
var gust_seconds: float = 1.4

var _age: float = 0.0
var _leaves: Array[Vector2] = []


func configure(p_telegraph: float, p_gust: float) -> void:
	telegraph_seconds = clampf(p_telegraph, 0.2, 3.0)
	gust_seconds = clampf(p_gust, 0.2, 4.0)
	z_index = 9
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	for i: int in range(26):
		_leaves.append(Vector2(rng.randf_range(-760.0, 760.0),
				rng.randf_range(-420.0, 420.0)))


func _process(delta: float) -> void:
	_age += delta
	if _age >= telegraph_seconds + gust_seconds:
		queue_free()
		return
	queue_redraw()


func _arrow(at: Vector2, size: float, color: Color,
		filled: bool) -> void:
	var points := PackedVector2Array([
		at + Vector2(size, 0.0),
		at + Vector2(size * 0.25, -size * 0.55),
		at + Vector2(size * 0.25, -size * 0.22),
		at + Vector2(-size, -size * 0.22),
		at + Vector2(-size, size * 0.22),
		at + Vector2(size * 0.25, size * 0.22),
		at + Vector2(size * 0.25, size * 0.55),
	])
	if filled:
		draw_colored_polygon(points, color)
	else:
		var outline := points.duplicate()
		outline.append(points[0])
		draw_polyline(outline, color, 7.0, true)


func _draw() -> void:
	var gusting: bool = _age >= telegraph_seconds
	var pulse: float = 0.65 + 0.35 * sin(_age * 10.0)
	var drift: float = fmod(_age * (520.0 if gusting else 120.0),
			420.0)
	for row: int in range(5):
		var y: float = -420.0 + float(row) * 210.0
		for col: int in range(6):
			var x: float = -1050.0 + float(col) * 420.0 + drift
			if gusting:
				_arrow(Vector2(x, y), 52.0,
						Color(0.55, 0.95, 1.0, 0.55), true)
				draw_line(Vector2(x - 190.0, y + 52.0),
						Vector2(x - 40.0, y + 52.0),
						Color(1.0, 1.0, 1.0, 0.75), 6.0, true)
			else:
				_arrow(Vector2(x, y), 52.0,
						Color(0.35, 0.9, 1.0, pulse), false)
	if gusting:
		var gust_age: float = _age - telegraph_seconds
		for leaf: Vector2 in _leaves:
			var at: Vector2 = leaf + Vector2(
					fmod(gust_age * 620.0 + leaf.y, 300.0), 
					sin(gust_age * 7.0 + leaf.x * 0.01) * 26.0)
			draw_circle(at, 7.0, Color(0.35, 0.8, 0.3, 0.9))
			draw_circle(at + Vector2(5.0, -4.0), 5.0,
					Color(0.55, 0.95, 0.4, 0.9))
