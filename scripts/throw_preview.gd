extends Node2D
class_name ThrowPreview

## Aim preview for thrown items (owner playtest 2026-12-24: "where is
## the sight for the tar bomb? I can't see where it will go").
## While a throwable is selected the local hero sees the exact arc the
## item will fly (same lerp + 42 px hop as GameThrownItemVisual) and
## a landing ring whose radius IS the blast radius, so the throw is
## aimed, not guessed. Purely local feedback: never replicated.

const ARC_HEIGHT: float = 42.0
const DOT_COUNT: int = 9

var _start: Vector2 = Vector2.ZERO
var _landing: Vector2 = Vector2.ZERO
var _radius: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	# World-space overlay: ignore the hero transform, draw over the
	# ground but under the aim marker.
	top_level = true
	z_index = 1
	# Draw calls use world coordinates, so the node itself sits at origin.
	global_position = Vector2.ZERO
	visible = false


func show_preview(start: Vector2, landing: Vector2, radius: float) -> void:
	_start = start
	_landing = landing
	_radius = radius
	global_position = Vector2.ZERO
	visible = true
	queue_redraw()


func hide_preview() -> void:
	visible = false


func is_showing() -> bool:
	return visible


func landing_position() -> Vector2:
	return _landing


func preview_radius() -> float:
	return _radius


## Point on the flight arc, matching GameThrownItemVisual exactly:
## straight lerp plus a sin hop peaking at ARC_HEIGHT.
static func arc_point(start: Vector2, landing: Vector2, t: float) -> Vector2:
	var clamped: float = clampf(t, 0.0, 1.0)
	return start.lerp(landing, clamped) \
		+ Vector2(0.0, -sin(clamped * PI) * ARC_HEIGHT)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	if _radius <= 0.0:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
	var amber := Color(0.898, 0.659, 0.243)
	var outline := Color(0.145, 0.086, 0.043, 0.85)
	# Landing zone first, under the arc dots: translucent fill, dark
	# under-ring so it reads on bright grass, amber boundary at the
	# exact blast radius, shrinking inner ring as the eye-catcher.
	draw_circle(_landing, _radius, Color(0.863, 0.467, 0.259, 0.13 + 0.05 * pulse))
	draw_arc(_landing, _radius, 0.0, TAU, 64, outline, 9.0, true)
	draw_arc(_landing, _radius, 0.0, TAU, 64,
			Color(amber.r, amber.g, amber.b, 0.75 + 0.25 * pulse), 5.0, true)
	draw_arc(_landing, _radius * (0.30 + 0.45 * pulse), 0.0, TAU, 48,
			Color(0.98, 0.80, 0.40, 0.75), 4.0, true)
	# Centre cross: the exact landing point.
	for dir: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		draw_line(_landing + dir * 10.0, _landing + dir * 26.0, outline, 7.0, true)
		draw_line(_landing + dir * 10.0, _landing + dir * 26.0, amber, 4.0, true)
	draw_circle(_landing, 6.0, outline)
	draw_circle(_landing, 4.0, amber)
	# Arc dots, growing toward the landing point.
	for i: int in range(1, DOT_COUNT + 1):
		var t: float = float(i) / float(DOT_COUNT + 1)
		var point: Vector2 = arc_point(_start, _landing, t)
		var dot_radius: float = lerpf(4.5, 8.0, t)
		draw_circle(point, dot_radius + 2.5, outline)
		draw_circle(point, dot_radius,
				Color(0.98, 0.80, 0.40, 0.55 + 0.45 * t))
