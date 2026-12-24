extends Node2D
class_name GameQuakeCrack

## One ground crack of the earthquake event (roadmap layer 2,
## sixth random match event): a wide orange telegraph band with a
## dashed centre line warns where the earth will split -- step off
## the line, let the horde stay on it -- then the crack ruptures
## with a dark jagged fissure, lava glow and thrown rocks, and
## fades. Visual only; the host applies damage on `ruptured`,
## clients just watch the same ground.

signal ruptured(at: Vector2, angle: float)

const RUPTURE_SECONDS: float = 0.75

var length: float = 920.0
var half_width: float = 62.0
var telegraph_seconds: float = 1.0

var _age: float = 0.0
var _has_ruptured: bool = false
var _points: PackedVector2Array = PackedVector2Array()
var _branches: Array[PackedVector2Array] = []
var _rocks: Array[Vector2] = []


func configure(p_length: float, p_half_width: float,
		p_telegraph: float) -> void:
	length = clampf(p_length, 300.0, 1600.0)
	half_width = clampf(p_half_width, 24.0, 160.0)
	telegraph_seconds = clampf(p_telegraph, 0.2, 3.0)
	z_index = 8
	_make_crack()


func _make_crack() -> void:
	_points.clear()
	_branches.clear()
	_rocks.clear()
	var segments: int = 14
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var x: float = lerpf(-length * 0.5, length * 0.5, t)
		var y: float = randf_range(-26.0, 26.0) \
				* sin(t * PI)
		_points.append(Vector2(x, y))
	_points[0].y = 0.0
	_points[segments].y = 0.0
	for branch: int in 5:
		var from: int = randi_range(2, segments - 2)
		var points := PackedVector2Array()
		var p: Vector2 = _points[from]
		var dir: float = -1.0 if branch % 2 == 0 else 1.0
		points.append(p)
		for step: int in 3:
			p += Vector2(randf_range(-46.0, 46.0),
					dir * randf_range(34.0, 72.0))
			points.append(p)
		_branches.append(points)
	for rock: int in 16:
		var t: float = randf()
		_rocks.append(Vector2(
				lerpf(-length * 0.48, length * 0.48, t),
				randf_range(-half_width, half_width)))


func _process(delta: float) -> void:
	_age += delta
	if not _has_ruptured and _age >= telegraph_seconds:
		_has_ruptured = true
		UISoundManager.play_ui_sound("quake_rumble.wav")
		ruptured.emit(global_position, rotation)
	if _age >= telegraph_seconds + RUPTURE_SECONDS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	if not _has_ruptured:
		var t: float = clampf(_age / telegraph_seconds, 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_age * 16.0)
		# Danger band: exactly the damage strip, readable at a
		# glance on grass, snow and sand alike.
		draw_rect(Rect2(-length * 0.5, -half_width,
				length, half_width * 2.0),
				Color(0.98, 0.45, 0.10, 0.16 + 0.08 * pulse))
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(-length * 0.5, side * half_width),
					Vector2(length * 0.5, side * half_width),
					Color(0.12, 0.05, 0.02, 0.55), 13.0)
			draw_line(Vector2(-length * 0.5, side * half_width),
					Vector2(length * 0.5, side * half_width),
					Color(1.0, 0.52, 0.12), 7.0)
		# Dashed centre line closes in as the rupture nears: the
		# dashes grow with t, so the timing reads without a timer.
		var dash: float = lerpf(18.0, 54.0, t)
		var x: float = -length * 0.5
		while x < length * 0.5:
			draw_line(Vector2(x, 0.0),
					Vector2(minf(x + dash, length * 0.5), 0.0),
					Color(1.0, 0.92, 0.70), 6.0)
			x += dash + 26.0
		# Hairline cracks already spidering along the band.
		draw_polyline(_points, Color(0.16, 0.10, 0.06, 0.65), 4.0)
		return
	var fade: float = 1.0 - clampf(
			(_age - telegraph_seconds) / RUPTURE_SECONDS, 0.0, 1.0)
	# Rupture: scorched band, lava glow in the fissure, dark core.
	draw_rect(Rect2(-length * 0.5, -half_width,
			length, half_width * 2.0),
			Color(0.20, 0.10, 0.05, 0.38 * fade))
	for points: PackedVector2Array in _branches:
		draw_polyline(points, Color(0.10, 0.06, 0.04, 0.85 * fade), 9.0)
		draw_polyline(points, Color(1.0, 0.45, 0.08, 0.75 * fade), 4.0)
	draw_polyline(_points, Color(0.08, 0.05, 0.03, 0.95 * fade), 30.0)
	draw_polyline(_points, Color(1.25, 0.50, 0.10, 0.95 * fade), 15.0)
	draw_polyline(_points, Color(1.6, 1.05, 0.35, fade), 6.0)
	for rock: Vector2 in _rocks:
		var lift: float = sin(clampf(
				(_age - telegraph_seconds) / RUPTURE_SECONDS,
				0.0, 1.0) * PI) * 34.0
		draw_circle(rock + Vector2(0.0, 8.0),
				8.0, Color(0.0, 0.0, 0.0, 0.28 * fade))
		draw_circle(rock - Vector2(0.0, lift),
				9.0, Color(0.36, 0.28, 0.20, fade))
		draw_circle(rock - Vector2(4.0, lift + 5.0),
				4.0, Color(0.55, 0.44, 0.32, fade))
