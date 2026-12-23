extends Node2D
class_name AimMarker

## Aim point marker for tap-to-fire: while the aiming finger is down the
## player sees exactly where shots go. A cyan ring means "firing at the
## tapped ground point"; an orange pulsing bracket ring means aim assist
## locked onto an enemy and shots track it. On release the marker fades
## out instead of vanishing, so a quick tap still leaves readable feedback.
## Purely local feedback: never replicated, never blocks input.

const FADE_DURATION: float = 0.35
const BASE_RADIUS: float = 26.0
const LOCKED_RADIUS: float = 34.0

var locked: bool = false
var _alpha: float = 0.0
var _held: bool = false
var _pulse_time: float = 0.0


func _ready() -> void:
	# World-space marker: ignore the hero transform, draw above the field.
	top_level = true
	z_index = 90
	visible = false


static func color_for(is_locked: bool) -> Color:
	return Color(0.867, 0.537, 0.282) if is_locked else Color(0.451, 0.894, 0.898)


static func radius_for(is_locked: bool, pulse_time: float) -> float:
	if not is_locked:
		return BASE_RADIUS
	return LOCKED_RADIUS + 3.0 * sin(pulse_time * 9.0)


func show_at(world_position: Vector2, is_locked: bool) -> void:
	global_position = world_position
	locked = is_locked
	_held = true
	_alpha = 1.0
	visible = true
	queue_redraw()


## Finger lifted: keep the last point briefly, fading out.
func release() -> void:
	_held = false


func hide_now() -> void:
	_held = false
	_alpha = 0.0
	visible = false


func is_showing() -> bool:
	return visible and _alpha > 0.0


func current_alpha() -> float:
	return _alpha


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_time += delta
	if not _held:
		_alpha = maxf(0.0, _alpha - delta / FADE_DURATION)
		if _alpha <= 0.0:
			visible = false
			return
	queue_redraw()


func _draw() -> void:
	if _alpha <= 0.0:
		return
	var color: Color = color_for(locked)
	color.a = _alpha
	var outline := Color(0.024, 0.059, 0.086, 0.75 * _alpha)
	var radius: float = radius_for(locked, _pulse_time)
	# Dark under-ring first so the marker reads on bright grass and roofs.
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, outline, 7.0, true)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, 3.5, true)
	# Four ticks pointing inward, crosshair style.
	for i: int in 4:
		var dir: Vector2 = Vector2.RIGHT.rotated(float(i) * PI * 0.5)
		draw_line(dir * (radius + 9.0), dir * (radius - 7.0), outline, 6.0, true)
		draw_line(dir * (radius + 9.0), dir * (radius - 7.0), color, 3.0, true)
	if locked:
		# Corner brackets: unmistakable "locked on this enemy" read.
		var bracket: float = radius + 14.0
		var arm: float = 13.0
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var corner := Vector2(sx * bracket, sy * bracket)
				draw_line(corner, corner - Vector2(sx * arm, 0.0), outline, 6.0, true)
				draw_line(corner, corner - Vector2(0.0, sy * arm), outline, 6.0, true)
				draw_line(corner, corner - Vector2(sx * arm, 0.0), color, 3.0, true)
				draw_line(corner, corner - Vector2(0.0, sy * arm), color, 3.0, true)
	draw_circle(Vector2.ZERO, 4.5, outline)
	draw_circle(Vector2.ZERO, 3.0, color)
