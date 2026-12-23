extends Control
class_name TutorialOverlay
## Spotlight tutorial dimmer (owner request 2026-12-23): the whole
## screen darkens except the one control the player must learn now.
## The hole stays fully bright, a pulsing ring and an arrow point at
## it, and the aim step draws a crosshair the finger must tap.
## Mouse filter is IGNORE: the highlighted button underneath still
## receives its real press, and tap-to-fire is never eaten by the dim.

var hole_rect: Rect2 = Rect2()
var hole_center: Vector2 = Vector2.ZERO
var arrow_from: Vector2 = Vector2.ZERO
var show_crosshair: bool = false
var dim_alpha: float = 0.74

const DIM_COLOR := Color(0.01, 0.02, 0.05, 0.74)
const RING_COLOR := Color(1.0, 0.82, 0.25)
const ARROW_COLOR := Color(1.0, 0.85, 0.35)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# keep_offsets=false: a code-created Control starts at size zero,
	# and full-rect anchors alone would leave it zero-sized.
	set_anchors_preset(Control.PRESET_FULL_RECT, false)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func set_hole(rect: Rect2, crosshair: bool) -> void:
	hole_rect = rect
	hole_center = rect.get_center()
	show_crosshair = crosshair
	queue_redraw()


func _draw() -> void:
	# Dim the WHOLE physical screen: wide screens expand past the
	# HUD's logical width and the overlay sits inside the safe-area
	# inset, so local (0,0) is not the screen corner -- the notch /
	# edge strips stayed bright on phones (owner playtest).
	var view: Vector2 = get_viewport_rect().size
	var origin: Vector2 = -global_position
	var dim := Color(DIM_COLOR.r, DIM_COLOR.g, DIM_COLOR.b, dim_alpha)
	if hole_rect.size.x <= 0.0:
		draw_rect(Rect2(origin, view), dim)
		return
	var hole := hole_rect.intersection(Rect2(origin, view))
	# Dim everything except the hole: four rects around it.
	draw_rect(Rect2(origin.x, origin.y, view.x,
			hole.position.y - origin.y), dim)
	draw_rect(Rect2(origin.x, hole.end.y, view.x,
			origin.y + view.y - hole.end.y), dim)
	draw_rect(Rect2(origin.x, hole.position.y,
			hole.position.x - origin.x, hole.size.y), dim)
	draw_rect(Rect2(hole.end.x, hole.position.y,
			origin.x + view.x - hole.end.x, hole.size.y), dim)
	# Round the bright hole into an ellipse: dim its four corners.
	var radii := Vector2(hole.size.x, hole.size.y) * 0.5
	for quadrant: int in 4:
		var corner := Vector2(
				hole.position.x if quadrant % 2 == 0 else hole.end.x,
				hole.position.y if quadrant < 2 else hole.end.y)
		var points := PackedVector2Array([corner])
		# Walk the ellipse arc facing this corner.
		var angles: Array[float] = []
		match quadrant:
			0: angles = [PI, PI * 1.5]
			1: angles = [PI * 1.5, TAU]
			2: angles = [PI * 0.5, PI]
			3: angles = [0.0, PI * 0.5]
		for i: int in 13:
			var angle: float = lerpf(angles[0], angles[1], float(i) / 12.0)
			points.append(hole_center + Vector2(
					cos(angle) * radii.x, sin(angle) * radii.y))
		draw_colored_polygon(points, dim)
	var pulse: float = 0.5 + 0.5 * sin(
			float(Time.get_ticks_msec()) / 1000.0 * 5.0)
	var ring_radius: float = maxf(hole.size.x, hole.size.y) * 0.5 \
			+ 6.0 + pulse * 7.0
	draw_arc(hole_center, ring_radius, 0.0, TAU, 64,
			Color(RING_COLOR, 0.75 + pulse * 0.25), 6.0, true)
	if show_crosshair:
		_draw_crosshair(pulse)
	_draw_arrow(pulse)


func _draw_crosshair(pulse: float) -> void:
	var radius: float = 52.0 + pulse * 8.0
	draw_arc(hole_center, radius, 0.0, TAU, 48, Color.WHITE, 6.0, true)
	draw_arc(hole_center, radius * 0.45, 0.0, TAU, 32,
			Color(1.0, 0.45, 0.35), 5.0, true)
	draw_circle(hole_center, 8.0, Color(1.0, 0.45, 0.35))
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN,
			Vector2.LEFT, Vector2.RIGHT]:
		draw_line(hole_center + direction * (radius + 6.0),
				hole_center + direction * (radius + 34.0),
				Color.WHITE, 7.0, true)


func _draw_arrow(pulse: float) -> void:
	if arrow_from == Vector2.ZERO:
		return
	var to: Vector2 = hole_center
	var direction: Vector2 = (to - arrow_from).normalized()
	if direction == Vector2.ZERO:
		return
	# Stop the arrow at the ring, bobbing toward the target.
	var ring_radius: float = maxf(hole_rect.size.x, hole_rect.size.y) \
			* 0.5 + 16.0
	var tip: Vector2 = to - direction * (ring_radius + 10.0 - pulse * 12.0)
	var start: Vector2 = arrow_from
	if start.distance_to(tip) < 60.0:
		return
	draw_line(start, tip, ARROW_COLOR, 12.0, true)
	var side: Vector2 = direction.orthogonal()
	var head_base: Vector2 = tip - direction * 42.0
	draw_colored_polygon(PackedVector2Array([
		tip, head_base + side * 26.0, head_base - side * 26.0]),
		ARROW_COLOR)
