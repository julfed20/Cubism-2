extends Node2D
class_name GameSupplyDrop

## Supply-drop event crate (roadmap layer 2, fifth random match
## event): a parachute crate drifts down to a telegraphed landing
## ring, then waits on the ground with a shrinking timer arc while
## the horde closes in. Visual only; the host decides the claim
## (hero reaches it) and the expiry, clients watch the same crate.

const FALL_SECONDS: float = 4.0
const FALL_HEIGHT: float = 440.0
## Tenth secret window: claim within this many seconds of landing
## (First to the Crate). The gold ring below shows it closing.
const SECRET_WINDOW_SECONDS: float = 6.0

var wait_seconds: float = 35.0
var landed: bool = false

var _age: float = 0.0
var _sway_phase: float = 0.0


func configure(p_wait_seconds: float) -> void:
	wait_seconds = clampf(p_wait_seconds, 5.0, 120.0)
	z_index = 9
	_sway_phase = randf() * TAU


func age() -> float:
	return _age


func time_left() -> float:
	return maxf(0.0, FALL_SECONDS + wait_seconds - _age)


func _process(delta: float) -> void:
	_age += delta
	if not landed and _age >= FALL_SECONDS:
		landed = true
		UISoundManager.play_ui_sound("chest_open.wav")
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_age * 6.0)
	# Landing ring + light column: readable across the arena, so
	# the race target reads in one glance even off-centre.
	draw_circle(Vector2.ZERO, 86.0, Color(0.25, 0.95, 0.55, 0.14 + 0.07 * pulse))
	draw_arc(Vector2.ZERO, 86.0, 0.0, TAU, 56, Color(0.05, 0.25, 0.12, 0.55), 14.0)
	draw_arc(Vector2.ZERO, 86.0, 0.0, TAU, 56, Color(0.35, 1.0, 0.60), 8.0)
	draw_rect(Rect2(-26.0, -520.0, 52.0, 520.0),
			Color(0.45, 1.0, 0.65, 0.10 + 0.05 * pulse))
	if landed:
		# Gold secret-window ring: grab the crate while it lasts.
		var secret_left: float = clampf(
				(FALL_SECONDS + SECRET_WINDOW_SECONDS - _age)
				/ SECRET_WINDOW_SECONDS, 0.0, 1.0)
		if secret_left > 0.0:
			draw_arc(Vector2.ZERO, 124.0, -PI / 2.0,
					-PI / 2.0 + TAU * secret_left, 64,
					Color(1.0, 0.78, 0.15, 0.55 + 0.45 * pulse), 14.0)
		# Shrinking timer arc: when it closes, the crate is gone.
		var left: float = clampf(time_left() / wait_seconds, 0.0, 1.0)
		draw_arc(Vector2.ZERO, 104.0, -PI / 2.0,
				-PI / 2.0 + TAU * left, 56,
				Color(1.0, 0.85, 0.25), 10.0)
	var fall_t: float = clampf(_age / FALL_SECONDS, 0.0, 1.0)
	var ease: float = 1.0 - pow(1.0 - fall_t, 2.0)
	var crate_y: float = -FALL_HEIGHT * (1.0 - ease)
	var sway: float = sin(_age * 2.2 + _sway_phase) * 26.0 * (1.0 - fall_t)
	var c := Vector2(sway, crate_y)
	# Shadow grows as the crate nears the ground.
	draw_circle(Vector2.ZERO, lerpf(26.0, 58.0, ease),
			Color(0.0, 0.0, 0.0, lerpf(0.12, 0.30, ease)))
	if not landed:
		# Parachute canopy + lines.
		var canopy := PackedVector2Array()
		for i: int in range(13):
			var t: float = float(i) / 12.0
			var angle: float = PI * t
			canopy.append(c + Vector2(cos(angle) * 92.0,
					-118.0 - sin(angle) * 54.0))
		draw_polyline(canopy, Color(0.12, 0.10, 0.08), 15.0)
		draw_polyline(canopy, Color(1.0, 0.55, 0.15), 9.0)
		for side: float in [-1.0, 1.0]:
			draw_line(c + Vector2(side * 88.0, -118.0),
					c + Vector2(side * 34.0, -34.0),
					Color(0.15, 0.12, 0.10), 4.0)
	# Crate: chunky box, dark outline, green cross, gold latch.
	var box := Rect2(c + Vector2(-46.0, -42.0), Vector2(92.0, 84.0))
	draw_rect(box.grow(5.0), Color(0.10, 0.08, 0.06))
	draw_rect(box, Color(0.72, 0.48, 0.24))
	draw_rect(Rect2(box.position, Vector2(92.0, 20.0)), Color(0.84, 0.60, 0.32))
	draw_line(box.position + Vector2(0.0, 20.0),
			box.position + Vector2(92.0, 20.0), Color(0.35, 0.22, 0.10), 5.0)
	draw_rect(Rect2(c + Vector2(-9.0, -30.0), Vector2(18.0, 56.0)),
			Color(0.25, 0.90, 0.50))
	draw_rect(Rect2(c + Vector2(-28.0, -11.0), Vector2(56.0, 18.0)),
			Color(0.25, 0.90, 0.50))
	draw_circle(c + Vector2(0.0, 34.0), 9.0 + 2.0 * pulse, Color(1.0, 0.82, 0.20))
