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
## Movement lesson (owner spec 2026-12-23): while the player has not
## started moving toward the target, the joystick itself is lit and
## an animated ghost knob + arrow show WHICH WAY to push it (the
## direction is the real hero->target direction, updated per frame
## by the HUD). Once movement starts the guide goes away and only
## the target marker stays, so the goal remains visible in the fight.
var move_guide_active: bool = false
var guide_center: Vector2 = Vector2.ZERO
var guide_radius: float = 92.0
var guide_direction: Vector2 = Vector2.RIGHT
var target_marker_active: bool = false
var target_center: Vector2 = Vector2.ZERO
## Guided path (owner 2026-12-24): animated dashed line from the
## hero to a goal (medkit chest / golden caravan). The goal may be
## off-screen: the line then ends in a big arrow + badge clamped to
## the screen edge, so the player always knows which way to run.
var path_active: bool = false
var path_from: Vector2 = Vector2.ZERO
var path_to: Vector2 = Vector2.ZERO
var path_color: Color = Color(0.45, 0.95, 0.45)
var path_badge: String = ""
## Second spotlight hole (hero stays bright while the goal hole is
## lit too during the medkit lesson).
var hole2_rect: Rect2 = Rect2()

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
	var pulse: float = 0.5 + 0.5 * sin(
			float(Time.get_ticks_msec()) / 1000.0 * 5.0)
	if dim_alpha <= 0.01 or hole_rect.size.x <= 0.0:
		# No dim (movement already started): only the markers below.
		if dim_alpha > 0.01:
			draw_rect(Rect2(origin, view), dim)
		if target_marker_active:
			_draw_target_marker(pulse)
		if move_guide_active:
			_draw_move_guide(pulse)
		if path_active:
			_draw_guided_path(pulse)
		return
	var hole := hole_rect.intersection(Rect2(origin, view))
	# Dim everything except the hole(s): subtract hole rects from the
	# screen rect (rect splitting), so hero + goal can both stay lit.
	var dim_rects: Array[Rect2] = [Rect2(origin, view)]
	for cut: Rect2 in [hole, hole2_rect.intersection(Rect2(origin, view))]:
		if cut.size.x <= 0.0 or cut.size.y <= 0.0:
			continue
		var next_rects: Array[Rect2] = []
		for rect: Rect2 in dim_rects:
			var inter := rect.intersection(cut)
			if inter.size.x <= 0.0 or inter.size.y <= 0.0:
				next_rects.append(rect)
				continue
			if inter.position.y > rect.position.y:
				next_rects.append(Rect2(rect.position,
						Vector2(rect.size.x, inter.position.y - rect.position.y)))
			if inter.end.y < rect.end.y:
				next_rects.append(Rect2(Vector2(rect.position.x, inter.end.y),
						Vector2(rect.size.x, rect.end.y - inter.end.y)))
			if inter.position.x > rect.position.x:
				next_rects.append(Rect2(Vector2(rect.position.x, inter.position.y),
						Vector2(inter.position.x - rect.position.x, inter.size.y)))
			if inter.end.x < rect.end.x:
				next_rects.append(Rect2(Vector2(inter.end.x, inter.position.y),
						Vector2(rect.end.x - inter.end.x, inter.size.y)))
		dim_rects = next_rects
	for rect: Rect2 in dim_rects:
		if rect.size.x > 0.0 and rect.size.y > 0.0:
			draw_rect(rect, dim)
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
	var ring_radius: float = maxf(hole.size.x, hole.size.y) * 0.5 \
			+ 6.0 + pulse * 7.0
	draw_arc(hole_center, ring_radius, 0.0, TAU, 64,
			Color(RING_COLOR, 0.75 + pulse * 0.25), 6.0, true)
	if show_crosshair:
		_draw_crosshair(pulse)
	_draw_arrow(pulse)
	if target_marker_active:
		_draw_target_marker(pulse)
	if move_guide_active:
		_draw_move_guide(pulse)
	if path_active:
		_draw_guided_path(pulse)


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
	_draw_arrow_between(start, tip)


## One clean arrow: the shaft stops AT the head's base. It used to
## run all the way to the tip, so the 12 px stick poked through the
## narrowing triangle and out of its point (owner playtest video).
func _draw_arrow_between(start: Vector2, tip: Vector2,
		width: float = 12.0) -> void:
	var direction: Vector2 = (tip - start).normalized()
	if direction == Vector2.ZERO:
		return
	var head_length: float = 42.0
	var head_base: Vector2 = tip - direction * head_length
	# Dark under-stroke first, so the arrow reads over snow and grass.
	draw_line(start, head_base, Color(0.02, 0.04, 0.08, 0.55),
			width + 7.0, true)
	draw_line(start, head_base, ARROW_COLOR, width, true)
	var side: Vector2 = direction.orthogonal()
	var head_points := PackedVector2Array([
		tip, head_base + side * 26.0, head_base - side * 26.0])
	draw_colored_polygon(head_points, ARROW_COLOR)
	draw_polyline(PackedVector2Array([
		head_points[0], head_points[1], head_points[2], head_points[0]]),
		Color(0.02, 0.04, 0.08, 0.55), 4.0, true)


## The joystick lesson: a bright ring on the joystick ghost, a ghost
## knob repeatedly sliding from the centre toward guide_direction
## (the real direction of the target), and an arrow pointing the
## same way out of the base. The player sees not just WHERE to go
## but exactly how far and which way to push the stick.
func _draw_move_guide(pulse: float) -> void:
	var direction: Vector2 = guide_direction.normalized()
	if direction == Vector2.ZERO:
		return
	# Lit joystick base over the dim.
	draw_circle(guide_center, guide_radius,
			Color(0.04, 0.07, 0.10, 0.45))
	draw_arc(guide_center, guide_radius + 6.0 + pulse * 6.0, 0.0, TAU,
			64, Color(RING_COLOR, 0.8 + pulse * 0.2), 7.0, true)
	draw_arc(guide_center, guide_radius, 0.0, TAU, 64,
			Color(0.75, 0.90, 0.97, 0.9), 4.0, true)
	# Ghost knob: slides out toward the target direction, fades,
	# repeats -- a pantomime of the thumb movement itself.
	var phase: float = fmod(float(Time.get_ticks_msec()) / 1000.0, 1.1) / 1.1
	var slide: float = sin(phase * PI * 0.5)
	var knob_at: Vector2 = guide_center \
			+ direction * guide_radius * 0.62 * slide
	var knob_alpha: float = 0.95 - phase * 0.45
	draw_circle(knob_at, 36.0, Color(1.0, 0.92, 0.55, knob_alpha))
	draw_arc(knob_at, 36.0, 0.0, TAU, 48,
			Color(0.10, 0.16, 0.22, knob_alpha), 5.0, true)
	# Direction arrow out of the base, bobbing toward the target.
	var tip: Vector2 = guide_center + direction \
			* (guide_radius + 58.0 + pulse * 14.0)
	_draw_arrow_between(guide_center + direction * (guide_radius * 0.35),
			tip, 14.0)


## Persistent goal marker after movement starts: pulsing ring on the
## target plus a bouncing pointer above it. No dim, no joystick
## guide -- just "the chest is here" while the player walks/fights.
func _draw_target_marker(pulse: float) -> void:
	draw_arc(target_center, 62.0 + pulse * 8.0, 0.0, TAU, 56,
			Color(RING_COLOR, 0.85), 6.0, true)
	var bounce: float = pulse * 12.0
	var tip: Vector2 = target_center + Vector2(0.0, -78.0 - bounce)
	_draw_arrow_between(tip + Vector2(0.0, -52.0), tip, 12.0)


## Animated dashed guide line hero -> goal. Dashes march toward the
## goal; off-screen goals clamp to the edge with a big arrow and a
## badge (medkit cross / coin), never leaving the player guessing.
func _draw_guided_path(pulse: float) -> void:
	var view: Vector2 = get_viewport_rect().size
	var origin: Vector2 = -global_position
	var margin: float = 96.0
	var bounds := Rect2(origin + Vector2(margin, margin),
			view - Vector2(margin, margin) * 2.0)
	var to: Vector2 = path_to
	var offscreen: bool = not bounds.has_point(to)
	if offscreen:
		to = Vector2(clampf(to.x, bounds.position.x, bounds.end.x),
				clampf(to.y, bounds.position.y, bounds.end.y))
	var direction: Vector2 = (to - path_from).normalized()
	if direction == Vector2.ZERO:
		return
	var total: float = path_from.distance_to(to)
	var dash: float = 34.0
	var gap: float = 24.0
	var phase: float = fmod(float(Time.get_ticks_msec()) / 1000.0 * 160.0,
			dash + gap)
	var travelled: float = -phase
	while travelled < total - 70.0:
		var a: Vector2 = path_from + direction * maxf(travelled, 0.0)
		var b: Vector2 = path_from + direction \
				* minf(travelled + dash, total - 64.0)
		if travelled + dash > 0.0:
			draw_line(a, b, Color(0.02, 0.04, 0.08, 0.55), 13.0, true)
			draw_line(a, b, path_color, 8.0, true)
		travelled += dash + gap
	# Big arrow head at the (possibly edge-clamped) goal.
	var tip: Vector2 = to - direction * (6.0 - pulse * 10.0)
	_draw_arrow_between(tip - direction * 58.0, tip, 16.0)
	if not path_badge.is_empty():
		var badge_at: Vector2 = to - direction * 92.0 \
				+ direction.orthogonal() * 0.0
		draw_circle(badge_at, 40.0 + pulse * 4.0,
				Color(0.05, 0.10, 0.16, 0.92))
		draw_arc(badge_at, 40.0 + pulse * 4.0, 0.0, TAU, 48,
				path_color, 6.0, true)
		var font: Font = get_theme_default_font()
		if font != null:
			var text_size: Vector2 = font.get_string_size(path_badge,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 44)
			draw_string(font, badge_at - Vector2(text_size.x * 0.5,
						-text_size.y * 0.32), path_badge,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 44, path_color)
