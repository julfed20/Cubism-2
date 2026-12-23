extends Node2D
class_name GameBombExplosion

## Tar-bomb detonation: a readable blast zone, a short fire/shockwave
## animation, and a scorched crater that stays on the ground after the
## resin puddle has faded. The parent node draws the ground mark below
## characters; a child layer draws the fire above them. Redraws are
## throttled once the animation settles so a long-lived scorch mark does
## not cost a full redraw every frame on a phone.

const ANIMATION_SECONDS: float = 0.95
const DEFAULT_BLAST_RADIUS: float = 118.0
const DEFAULT_SCORCH_SECONDS: float = 18.0
const SCORCH_FADE_SECONDS: float = 3.0

var blast_radius: float = DEFAULT_BLAST_RADIUS
var scorch_duration: float = DEFAULT_SCORCH_SECONDS
var explosion_id: String = ""

var _age: float = 0.0
var _play_effects: bool = true
var _seed_value: int = 1
var _redraw_accumulator: float = 0.0
var _blast_layer: BlastLayer
var _scorch_layers: Array[PackedVector2Array] = []
var _cracks: Array[PackedVector2Array] = []
var _debris: Array[Vector3] = []
var _fire_blobs: Array[Vector3] = []
var _smoke_puffs: Array[Vector3] = []


class BlastLayer extends Node2D:
	var effect: GameBombExplosion

	func _draw() -> void:
		if effect != null:
			effect._draw_blast(self)


func configure(radius: float, scorch_seconds: float, p_explosion_id: String = "",
		start_age: float = 0.0, play_effects: bool = true) -> void:
	blast_radius = clampf(radius, 24.0, 420.0) if is_finite(radius) else DEFAULT_BLAST_RADIUS
	scorch_duration = clampf(scorch_seconds, 1.0, 60.0) \
		if is_finite(scorch_seconds) else DEFAULT_SCORCH_SECONDS
	explosion_id = p_explosion_id
	_age = clampf(start_age, 0.0, scorch_duration) if is_finite(start_age) else 0.0
	_play_effects = play_effects and _age < ANIMATION_SECONDS
	_seed_value = maxi(1, absi(hash("%s:%s:%s" % [explosion_id, global_position, blast_radius])))
	_build_deterministic_shapes()
	queue_redraw()
	if _blast_layer != null:
		_blast_layer.queue_redraw()


func _ready() -> void:
	z_index = -2
	add_to_group("bomb_explosion")
	add_to_group("scorch_mark")
	if _scorch_layers.is_empty():
		_seed_value = maxi(1, absi(hash("%s:%s" % [explosion_id, global_position])))
		_build_deterministic_shapes()
	_blast_layer = BlastLayer.new()
	_blast_layer.name = "BlastLayer"
	_blast_layer.effect = self
	_blast_layer.z_index = 8
	add_child(_blast_layer)
	if _play_effects:
		_spawn_particles()
	queue_redraw()
	_blast_layer.queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= scorch_duration:
		queue_free()
		return
	_redraw_accumulator += delta
	var interval: float = _redraw_interval()
	if interval <= 0.0 or _redraw_accumulator >= interval:
		_redraw_accumulator = 0.0
		queue_redraw()
		if _blast_layer != null:
			_blast_layer.queue_redraw()


func _redraw_interval() -> float:
	if _age < 1.15:
		return 0.0
	if _age < 3.0:
		return 0.08
	if _age < scorch_duration - SCORCH_FADE_SECONDS:
		return 999.0
	return 0.05


func age() -> float:
	return _age


func remaining_scorch_seconds() -> float:
	return maxf(0.0, scorch_duration - _age)


func is_animation_playing() -> bool:
	return _age < ANIMATION_SECONDS


func scorch_alpha() -> float:
	var intro: float = clampf(_age / 0.14, 0.0, 1.0)
	var fade: float = clampf(remaining_scorch_seconds() / SCORCH_FADE_SECONDS, 0.0, 1.0)
	return intro * fade


func _build_deterministic_shapes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_value
	_scorch_layers.clear()
	for layer_scale: float in [0.88, 0.69, 0.47]:
		var points := PackedVector2Array()
		var point_count: int = 26
		var phase: float = rng.randf_range(0.0, TAU)
		for index: int in range(point_count):
			var angle: float = phase + TAU * float(index) / float(point_count)
			var wobble: float = rng.randf_range(0.84, 1.04)
			var point: Vector2 = Vector2.from_angle(angle) \
				* blast_radius * layer_scale * wobble
			point.y *= 0.82
			points.append(point)
		_scorch_layers.append(points)
	_cracks.clear()
	for index: int in range(11):
		var angle: float = rng.randf_range(0.0, TAU)
		var crack := PackedVector2Array()
		var crack_length: float = rng.randf_range(0.58, 0.84)
		for step: int in range(5):
			var ratio: float = lerpf(0.16, 1.0, float(step) / 4.0)
			var point_angle: float = angle + rng.randf_range(-0.16, 0.16) * ratio
			var point: Vector2 = Vector2.from_angle(point_angle) \
				* blast_radius * crack_length * ratio
			point.y *= 0.82
			crack.append(point)
		_cracks.append(crack)
	_debris.clear()
	for index: int in range(26):
		var angle: float = rng.randf_range(0.0, TAU)
		var distance: float = blast_radius * sqrt(rng.randf()) * 0.96
		var point: Vector2 = Vector2.from_angle(angle) * distance
		point.y *= 0.82
		_debris.append(Vector3(point.x, point.y, rng.randf_range(2.0, 5.5)))
	_fire_blobs.clear()
	for index: int in range(10):
		var angle: float = TAU * float(index) / 10.0 + rng.randf_range(-0.2, 0.2)
		_fire_blobs.append(Vector3(angle, rng.randf_range(0.28, 0.72),
			rng.randf_range(0.34, 0.58)))
	_smoke_puffs.clear()
	for index: int in range(8):
		_smoke_puffs.append(Vector3(rng.randf_range(-0.55, 0.55),
			rng.randf_range(-0.25, 0.25), rng.randf_range(0.75, 1.25)))


func _draw() -> void:
	var alpha: float = scorch_alpha()
	if alpha <= 0.0:
		return
	# The exact damage boundary stays readable while the shockwave crosses it.
	if _age < 0.58:
		var ring_t: float = clampf(_age / 0.42, 0.0, 1.0)
		var ring_radius: float = blast_radius * (1.0 - pow(1.0 - ring_t, 3.0))
		var ring_alpha: float = (1.0 - clampf(_age / 0.58, 0.0, 1.0)) * 0.9
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 72,
			Color(0.855, 0.475, 0.224, ring_alpha), 7.0, true)
		draw_arc(Vector2.ZERO, blast_radius, 0.0, TAU, 72,
			Color(0.878, 0.714, 0.341, ring_alpha * 0.45), 2.5, true)
	if _scorch_layers.size() >= 3:
		draw_colored_polygon(_scorch_layers[0], Color(0.098, 0.09, 0.039, 0.30 * alpha))
		draw_colored_polygon(_scorch_layers[1], Color(0.075, 0.043, 0.035, 0.58 * alpha))
		draw_colored_polygon(_scorch_layers[2], Color(0.024, 0.024, 0.024, 0.72 * alpha))
	var ember_alpha: float = exp(-_age / 1.35) * alpha
	for crack: PackedVector2Array in _cracks:
		draw_polyline(crack, Color(0.051, 0.024, 0.012, 0.45 * alpha), 2.0, true)
		if ember_alpha > 0.03:
			draw_polyline(crack, Color(0.851, 0.38, 0.188, 0.62 * ember_alpha), 1.2, true)
	for debris: Vector3 in _debris:
		var point := Vector2(debris.x, debris.y)
		draw_circle(point + Vector2(1.5, 2.0), debris.z,
			Color(0.02, 0.016, 0.012, 0.42 * alpha))
		draw_circle(point, debris.z * 0.78,
			Color(0.216, 0.157, 0.125, 0.78 * alpha))
	if ember_alpha > 0.03:
		for index: int in range(mini(10, _debris.size())):
			var debris: Vector3 = _debris[index * 2]
			draw_circle(Vector2(debris.x, debris.y), 2.4,
				Color(0.855, 0.525, 0.224, ember_alpha))


func _draw_blast(layer: CanvasItem) -> void:
	if _age >= ANIMATION_SECONDS:
		return
	# Smoke rises behind the fireball and lingers after the flash.
	if _age > 0.16:
		var smoke_t: float = clampf((_age - 0.16) / 0.79, 0.0, 1.0)
		for puff: Vector3 in _smoke_puffs:
			var center := Vector2(puff.x * blast_radius * (0.35 + smoke_t * 0.45),
				puff.y * blast_radius - smoke_t * 58.0)
			var radius: float = blast_radius * (0.16 + smoke_t * 0.22) * puff.z
			layer.draw_circle(center, radius,
				Color(0.161, 0.149, 0.161, 0.30 * (1.0 - smoke_t)))
	# Layered fireball: red body, orange lobes, yellow-white core.
	if _age < 0.62:
		var fire_t: float = clampf(_age / 0.62, 0.0, 1.0)
		var grow: float = 1.0 - pow(1.0 - clampf(_age / 0.34, 0.0, 1.0), 3.0)
		var shrink: float = 1.0 - 0.38 * smoothstep(0.55, 1.0, fire_t)
		var fire_radius: float = blast_radius * (0.22 + 0.66 * grow) * shrink
		var fire_alpha: float = 1.0 - smoothstep(0.58, 1.0, fire_t)
		layer.draw_circle(Vector2.ZERO, fire_radius,
			Color(0.678, 0.216, 0.133, 0.82 * fire_alpha))
		for blob: Vector3 in _fire_blobs:
			var center: Vector2 = Vector2.from_angle(blob.x) * fire_radius * blob.y
			center.y *= 0.88
			layer.draw_circle(center, fire_radius * blob.z,
				Color(0.851, 0.404, 0.188, 0.68 * fire_alpha))
			layer.draw_circle(center * 0.72, fire_radius * blob.z * 0.58,
				Color(0.863, 0.655, 0.259, 0.82 * fire_alpha))
		layer.draw_circle(Vector2.ZERO, fire_radius * 0.42,
			Color(0.894, 0.808, 0.427, 0.92 * fire_alpha))
	# First-frame flash sells the detonation before the fireball expands.
	if _age < 0.17:
		var flash_t: float = clampf(_age / 0.17, 0.0, 1.0)
		layer.draw_circle(Vector2.ZERO, blast_radius * (0.28 + 0.62 * flash_t),
			Color(0.957, 0.929, 0.765, 0.88 * (1.0 - flash_t)))
		layer.draw_arc(Vector2.ZERO, blast_radius * (0.35 + 0.65 * flash_t),
			0.0, TAU, 64, Color(1, 1, 1, 0.75 * (1.0 - flash_t)), 5.0, true)


func _spawn_particles() -> void:
	var sparks := CPUParticles2D.new()
	sparks.name = "ExplosionSparks"
	sparks.one_shot = true
	sparks.explosiveness = 0.96
	sparks.amount = 52
	sparks.lifetime = 0.58
	sparks.direction = Vector2.RIGHT
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, 520)
	sparks.initial_velocity_min = blast_radius * 1.45
	sparks.initial_velocity_max = blast_radius * 3.55
	sparks.damping_min = 260.0
	sparks.damping_max = 520.0
	sparks.scale_amount_min = 2.8
	sparks.scale_amount_max = 5.5
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = blast_radius * 0.16
	sparks.z_index = 9
	var spark_ramp := Gradient.new()
	spark_ramp.set_color(0, Color(0.886, 0.788, 0.392, 1.0))
	spark_ramp.set_color(1, Color(0.729, 0.251, 0.141, 0.0))
	sparks.color_ramp = spark_ramp
	add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)

	var smoke := CPUParticles2D.new()
	smoke.name = "ExplosionSmoke"
	smoke.one_shot = true
	smoke.explosiveness = 0.88
	smoke.amount = 18
	smoke.lifetime = 0.92
	smoke.direction = Vector2.UP
	smoke.spread = 72.0
	smoke.gravity = Vector2(0, -34)
	smoke.initial_velocity_min = 34.0
	smoke.initial_velocity_max = 96.0
	smoke.damping_min = 45.0
	smoke.damping_max = 90.0
	smoke.scale_amount_min = 6.0
	smoke.scale_amount_max = 12.0
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = blast_radius * 0.28
	smoke.z_index = 7
	var smoke_ramp := Gradient.new()
	smoke_ramp.set_color(0, Color(0.18, 0.169, 0.18, 0.34))
	smoke_ramp.set_color(1, Color(0.18, 0.169, 0.18, 0.0))
	smoke.color_ramp = smoke_ramp
	add_child(smoke)
	smoke.emitting = true
	smoke.finished.connect(smoke.queue_free)
