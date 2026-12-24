extends Node2D
class_name GameStormStrike

## One lightning strike of the storm event (roadmap layer 2): a
## shrinking telegraph ring warns where the bolt will land -- step
## out, or lure the horde in -- then the bolt cracks down with a
## ground flash and fades. Visual only; the host applies damage on
## the `struck` signal, clients just watch the same sky.

signal struck(at: Vector2)

const BOLT_SECONDS: float = 0.42
const BOLT_TOP: float = -760.0

var blast_radius: float = 150.0
var telegraph_seconds: float = 0.9

var _age: float = 0.0
var _has_struck: bool = false
var _bolt_points: PackedVector2Array = PackedVector2Array()
var _branch_points: Array[PackedVector2Array] = []


func configure(radius: float, telegraph: float) -> void:
	blast_radius = clampf(radius, 40.0, 420.0)
	telegraph_seconds = clampf(telegraph, 0.2, 3.0)
	z_index = 12


func _process(delta: float) -> void:
	_age += delta
	if not _has_struck and _age >= telegraph_seconds:
		_has_struck = true
		_make_bolt()
		UISoundManager.play_ui_sound("thunder_strike.wav")
		struck.emit(global_position)
	if _age >= telegraph_seconds + BOLT_SECONDS:
		queue_free()
		return
	queue_redraw()


func _make_bolt() -> void:
	# Jagged main channel from the sky to the ring centre, plus two
	# thinner branches forking off the lower half.
	_bolt_points.clear()
	_branch_points.clear()
	var segments: int = 9
	var x: float = randf_range(-90.0, 90.0)
	for i: int in range(segments + 1):
		var t: float = float(i) / float(segments)
		var y: float = lerpf(BOLT_TOP, 0.0, t)
		x = lerpf(x, 0.0, 0.34) + randf_range(-46.0, 46.0) * (1.0 - t)
		_bolt_points.append(Vector2(x, y))
	_bolt_points[segments] = Vector2.ZERO
	for branch: int in 2:
		var from: int = randi_range(4, 7)
		var points := PackedVector2Array()
		var p: Vector2 = _bolt_points[from]
		var dir: float = -1.0 if branch == 0 else 1.0
		points.append(p)
		for step: int in 3:
			p += Vector2(dir * randf_range(40.0, 95.0),
					randf_range(55.0, 115.0))
			points.append(p)
		_branch_points.append(points)


func _draw() -> void:
	if not _has_struck:
		var t: float = clampf(_age / telegraph_seconds, 0.0, 1.0)
		var pulse: float = 0.5 + 0.5 * sin(_age * 18.0)
		# Ground disc + rim: the danger zone, readable at a glance.
		draw_circle(Vector2.ZERO, blast_radius,
				Color(0.98, 0.80, 0.18, 0.16 + 0.08 * pulse))
		# Dark under-rim so the ring reads on snow and sand alike.
		draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 64,
				Color(0.10, 0.08, 0.02, 0.55), 15.0)
		draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 64,
				Color(1.0, 0.80, 0.15, 1.0), 9.0)
		# Shrinking ring: when it closes, the bolt lands.
		draw_arc(Vector2.ZERO, blast_radius * (1.0 - t) + 8.0,
				0.0, TAU, 64, Color(1.0, 0.97, 0.85, 1.0), 7.0)
		# Centre spark so the exact landing spot reads too.
		draw_circle(Vector2.ZERO, 7.0 + 4.0 * pulse,
				Color(1.0, 0.95, 0.70, 0.9))
		return
	var fade: float = 1.0 - clampf(
			(_age - telegraph_seconds) / BOLT_SECONDS, 0.0, 1.0)
	# Ground flash first, bolt over it: wide glow, white-hot core.
	# Colours run past 1.0 on purpose: the storm CanvasModulate
	# dims the world layer, and the bolt must punch through it.
	draw_circle(Vector2.ZERO, blast_radius,
			Color(1.5, 1.4, 1.1, 0.42 * fade))
	draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 64,
			Color(1.6, 1.4, 0.6, 0.95 * fade), 9.0)
	for points: PackedVector2Array in _branch_points:
		draw_polyline(points, Color(1.1, 1.25, 1.6, 0.70 * fade), 6.0)
	draw_polyline(_bolt_points, Color(0.9, 1.15, 1.7, 0.55 * fade), 27.0)
	draw_polyline(_bolt_points, Color(1.7, 1.55, 0.7, 0.95 * fade), 13.0)
	draw_polyline(_bolt_points, Color(2.2, 2.2, 2.2, fade), 5.5)
	draw_circle(Vector2.ZERO, 34.0 * fade + 8.0,
			Color(2.0, 2.0, 1.9, 0.9 * fade))
