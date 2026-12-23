extends Area2D
class_name ResinPatch

@export var radius: float = 92.0
@export var duration: float = 6.0
@export var slow_multiplier: float = 0.55
var _remaining: float = 0.0
var _affected: Dictionary = {}
var _phase: float = 0.0
var _age: float = 0.0
var _entered_bodies: Dictionary = {}
var _fade_started: bool = false
var _blob_points: PackedVector2Array = PackedVector2Array()
var _bubbles: Array[Vector3] = []

func _ready() -> void:
	_remaining = duration
	_age = 0.0
	# The detonation owns the landing sound; the puddle itself is silent.
	add_to_group("resin_patch")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = true
	_build_blob()
	queue_redraw()

func _build_blob() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(1, absi(hash("resin:%s" % global_position)))
	_blob_points.clear()
	var phase: float = rng.randf_range(0.0, TAU)
	for index: int in range(24):
		var angle: float = phase + TAU * float(index) / 24.0
		var point: Vector2 = Vector2.from_angle(angle) * rng.randf_range(0.82, 1.03)
		point.y *= 0.88
		_blob_points.append(point)
	_bubbles.clear()
	for index: int in range(9):
		var angle: float = rng.randf_range(0.0, TAU)
		var point: Vector2 = Vector2.from_angle(angle) * sqrt(rng.randf()) * 0.72
		point.y *= 0.88
		_bubbles.append(Vector3(point.x, point.y, rng.randf_range(2.5, 6.0)))


func remaining_seconds() -> float:
	return maxf(0.0, _remaining)


func _process(delta: float) -> void:
	_remaining -= delta
	_age += delta
	if _remaining <= 0.65 and not _fade_started:
		_fade_started = true
		UISoundManager.play_ui_sound("menu_close.wav")
	_phase += delta
	queue_redraw()
	if _remaining <= 0.0:
		queue_free()

func _draw() -> void:
	var intro: float = clampf(_age / 0.32, 0.0, 1.0)
	var fade: float = clampf(_remaining / 0.65, 0.0, 1.0)
	var pulse: float = 1.0 + sin(_phase * 3.0) * 0.018
	var draw_scale: float = lerpf(0.35, 1.0, ease(intro, 0.65))
	var alpha: float = fade * (0.78 + intro * 0.22)
	var patch_radius: float = radius * pulse * draw_scale
	if _blob_points.is_empty():
		_build_blob()
	var shadow := PackedVector2Array()
	var blob := PackedVector2Array()
	var inner := PackedVector2Array()
	for point: Vector2 in _blob_points:
		shadow.append(point * patch_radius + Vector2(0, 7))
		blob.append(point * patch_radius)
		inner.append(point * patch_radius * 0.72)
	draw_colored_polygon(shadow, Color(0.039, 0.02, 0.012, 0.30 * alpha))
	draw_colored_polygon(blob, Color(0.275, 0.114, 0.059, 0.88 * alpha))
	draw_colored_polygon(inner, Color(0.38, 0.169, 0.082, 0.55 * alpha))
	var rim := PackedVector2Array(blob)
	rim.append(blob[0])
	draw_polyline(rim, Color(0.855, 0.463, 0.224, 0.75 * alpha), 3.0, true)
	for bubble: Vector3 in _bubbles:
		var center := Vector2(bubble.x, bubble.y) * patch_radius
		var bubble_radius: float = bubble.z * (0.85 + 0.15 * sin(_phase * 2.4 + bubble.x * 9.0))
		draw_circle(center, bubble_radius, Color(0.863, 0.58, 0.259, 0.72 * alpha))
		draw_circle(center + Vector2(-bubble_radius * 0.3, -bubble_radius * 0.3),
			bubble_radius * 0.34, Color(0.902, 0.816, 0.478, 0.82 * alpha))
	if _age < 0.55:
		var ring: float = lerpf(18.0, radius * 0.92, clampf(_age / 0.55, 0.0, 1.0))
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 40, Color(0.886, 0.753, 0.392, (1.0 - _age / 0.55) * 0.9), 4.0, true)
	if not _entered_bodies.is_empty() and fade > 0.0:
		draw_arc(Vector2.ZERO, patch_radius * 0.72, -_phase, -_phase + PI * 0.7, 24, Color(0.561, 0.906, 0.918, 0.85 * fade), 3.0, true)

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("add_resin_slow") and not _affected.has(body.get_instance_id()):
		var id: int = get_instance_id()
		_affected[body.get_instance_id()] = weakref(body)
		body.call("add_resin_slow", id, slow_multiplier)
		_entered_bodies[body.get_instance_id()] = true
		UISoundManager.play_ui_sound("hit.wav")

func _on_body_exited(body: Node2D) -> void:
	_remove_affected(body.get_instance_id())

func _remove_affected(instance_id: int) -> void:
	if not _affected.has(instance_id):
		return
	var ref: WeakRef = _affected[instance_id]
	var body: Object = ref.get_ref()
	if body != null and is_instance_valid(body) and body.has_method("remove_resin_slow"):
		body.call("remove_resin_slow", get_instance_id())
	_affected.erase(instance_id)
	_entered_bodies.erase(instance_id)

func _exit_tree() -> void:
	for instance_id: int in _affected.keys():
		_remove_affected(int(instance_id))
