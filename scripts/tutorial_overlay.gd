extends Control
class_name TutorialOverlay
## Spotlight tutorial dimmer (owner request 2026-12-23): the whole
## screen darkens except the one control the player must learn now.
## The hole stays fully bright, a pulsing ring and an arrow point at
## it, and the aim step draws a crosshair the finger must tap.
## Mouse filter is IGNORE: the highlighted button underneath still
## receives its real press, and tap-to-fire is never eaten by the dim.
##
## The dim itself is one shader quad (tutorial_dim.gdshader) with
## two elliptical, feather-edged holes. It used to be rect
## subtraction plus corner polygons for the main hole only, so the
## second hole (the hero, medkit lesson) stayed a sharp bright
## SQUARE -- owner 2026-12-24: «почему там в затемненном экране
## какой-то вырез квадратный?» Every hole is round and soft now.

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
## Soft edge width: bright at the hole ellipse, full dim this many
## px outside it. Big enough to read as a spotlight glow on a
## phone, small enough that the target stays unmistakable.
const FEATHER: float = 30.0
## The bright ellipse is the hole rect grown by this, so a button
## framed by hole_rect stays fully lit including its corners' arc.
const HOLE_GROW: float = 4.0
const DIM_SHADER := preload("res://scripts/tutorial_dim.gdshader")


## The dim quad lives in a child so the shader material never
## touches the ring/arrow/markers this overlay draws itself, and
## the title/skip children the HUD adds stay above the dim.
class DimLayer:
	extends Control
	var rect_origin: Vector2 = Vector2.ZERO
	var rect_size: Vector2 = Vector2.ZERO

	func _draw() -> void:
		if rect_size.x > 0.0 and rect_size.y > 0.0:
			draw_rect(Rect2(rect_origin, rect_size), Color.WHITE)


var _dim_layer: DimLayer
var _dim_material: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# keep_offsets=false: a code-created Control starts at size zero,
	# and full-rect anchors alone would leave it zero-sized.
	set_anchors_preset(Control.PRESET_FULL_RECT, false)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	_dim_material = ShaderMaterial.new()
	_dim_material.shader = DIM_SHADER
	_dim_layer = DimLayer.new()
	_dim_layer.name = "DimLayer"
	_dim_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim_layer.material = _dim_material
	_dim_layer.set_anchors_preset(Control.PRESET_FULL_RECT, false)
	_dim_layer.offset_left = 0.0
	_dim_layer.offset_top = 0.0
	_dim_layer.offset_right = 0.0
	_dim_layer.offset_bottom = 0.0
	add_child(_dim_layer)
	move_child(_dim_layer, 0)
	_sync_dim()


func _process(_delta: float) -> void:
	if visible:
		_sync_dim()
		queue_redraw()


func set_hole(rect: Rect2, crosshair: bool) -> void:
	hole_rect = rect
	hole_center = rect.get_center()
	show_crosshair = crosshair
	_sync_dim()
	queue_redraw()


static func _hole_radii(rect: Rect2) -> Vector2:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return Vector2.ZERO
	return rect.size * 0.5 + Vector2(HOLE_GROW, HOLE_GROW)


## Push the current holes into the dim shader. The quad covers the
## WHOLE physical screen: wide screens expand past the HUD's
## logical width and the overlay sits inside the safe-area inset,
## so local (0,0) is not the screen corner -- the notch / edge
## strips stayed bright on phones (owner playtest).
func _sync_dim() -> void:
	if _dim_layer == null or not is_inside_tree():
		return
	_dim_layer.rect_origin = -global_position
	_dim_layer.rect_size = get_viewport_rect().size
	_dim_layer.visible = dim_alpha > 0.01
	_dim_material.set_shader_parameter("dim_color",
			Color(DIM_COLOR.r, DIM_COLOR.g, DIM_COLOR.b, dim_alpha))
	_dim_material.set_shader_parameter("hole1_center", hole_center)
	_dim_material.set_shader_parameter("hole1_radii",
			_hole_radii(hole_rect))
	_dim_material.set_shader_parameter("hole2_center",
			hole2_rect.get_center())
	_dim_material.set_shader_parameter("hole2_radii",
			_hole_radii(hole2_rect))
	_dim_material.set_shader_parameter("feather", FEATHER)
	_dim_layer.queue_redraw()


## GDScript mirror of the dim shader's alpha at a local point, so
## regression tests can prove the spotlight is round and soft
## (bright centre, dim corners, feather between) without pixels.
func spotlight_alpha_at(pos: Vector2) -> float:
	var alpha: float = dim_alpha
	alpha = minf(alpha, _hole_alpha(pos, hole_center,
			_hole_radii(hole_rect)))
	alpha = minf(alpha, _hole_alpha(pos, hole2_rect.get_center(),
			_hole_radii(hole2_rect)))
	return alpha


func _hole_alpha(pos: Vector2, center: Vector2,
		radii: Vector2) -> float:
	if radii.x <= 0.5 or radii.y <= 0.5:
		return dim_alpha
	var q: Vector2 = (pos - center) / radii
	var px: float = (q.length() - 1.0) * minf(radii.x, radii.y)
	return dim_alpha * smoothstep(0.0, FEATHER, px)


func _draw() -> void:
	# The dim quad itself is the DimLayer child (shader ellipses);
	# here only the ring/arrow/markers over it are drawn.
	var pulse: float = 0.5 + 0.5 * sin(
			float(Time.get_ticks_msec()) / 1000.0 * 5.0)
	if dim_alpha > 0.01 and hole_rect.size.x > 0.0:
		# Pulsing ellipse ring hugging the bright hole (it used to
		# be a circle of the hole's larger side, floating far off a
		# wide slot/button hole).
		var radii: Vector2 = _hole_radii(hole_rect) \
				+ Vector2(6.0 + pulse * 7.0, 6.0 + pulse * 7.0)
		var points := PackedVector2Array()
		for i: int in 65:
			var angle: float = TAU * float(i) / 64.0
			points.append(hole_center + Vector2(
					cos(angle) * radii.x, sin(angle) * radii.y))
		draw_polyline(points, Color(RING_COLOR, 0.75 + pulse * 0.25),
				6.0, true)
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
	# Stop the arrow at the ring, bobbing toward the target. The
	# ring is an ellipse now, so measure its edge along the arrow.
	var radii: Vector2 = _hole_radii(hole_rect) + Vector2(16.0, 16.0)
	var ring_radius: float = 1.0 / sqrt(
			pow(direction.x / radii.x, 2.0)
			+ pow(direction.y / radii.y, 2.0))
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
