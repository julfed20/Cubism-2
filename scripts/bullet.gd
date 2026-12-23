extends Area2D
class_name GameBullet

const BULLET_LAYER: int = 8
const WALL_LAYER: int = 1
const PLAYER_LAYER: int = 2
const ENEMY_LAYER: int = 4

@export var lifetime: float = 5.0
var network_position: Vector2 = Vector2.ZERO
var local_direction: Vector2 = Vector2.RIGHT
var local_speed: float = 700.0
var local_damage: float = 10.0
var owner_id: int = 0
var _lifetime_left: float = 0.0
var _spent: bool = false
var _trail: Line2D
var _trail_points: Array[Vector2] = []

const TRAIL_MAX_POINTS: int = 9
const TRAIL_MIN_STEP: float = 7.0
const TRAIL_MAX_LENGTH: float = 110.0


func _ready() -> void:
	collision_layer = BULLET_LAYER
	collision_mask = WALL_LAYER | PLAYER_LAYER | ENEMY_LAYER
	_lifetime_left = lifetime
	if network_position != Vector2.ZERO:
		global_position = network_position
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_setup_trail()


# Bright tapered tracer behind the bullet so shots read at a glance
# (and clip well). Purely visual: top_level Line2D fed from the bullet's
# recent positions, so it also works on clients lerping network_position.
func _setup_trail() -> void:
	_trail = Line2D.new()
	_trail.name = "Tracer"
	_trail.top_level = true
	_trail.width = 5.0
	_trail.z_index = 3
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.05))
	taper.add_point(Vector2(1.0, 1.0))
	_trail.width_curve = taper
	var fade := Gradient.new()
	fade.set_color(0, Color(0.859, 0.529, 0.243, 0.0))
	fade.set_color(1, Color(0.914, 0.847, 0.537, 0.9))
	_trail.gradient = fade
	add_child(_trail)
	_trail_points = [global_position]
	_trail.points = PackedVector2Array(_trail_points)


func _process(_delta: float) -> void:
	if _trail == null or _spent:
		return
	if _trail_points.is_empty() or global_position.distance_to(_trail_points[-1]) >= TRAIL_MIN_STEP:
		_trail_points.append(global_position)
		while _trail_points.size() > TRAIL_MAX_POINTS:
			_trail_points.pop_front()
		while _trail_points.size() > 2 and _trail_points[0].distance_to(_trail_points[-1]) > TRAIL_MAX_LENGTH:
			_trail_points.pop_front()
		_trail.points = PackedVector2Array(_trail_points)


# One-shot CPU particle burst at the impact point (Android-friendly, no
# GPU particles). Colour tells what was hit: zombie splat, player hit,
# or orange wall sparks. Frees itself when finished.
func _spawn_hit_burst(at: Vector2, collider: Object) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var burst := CPUParticles2D.new()
	burst.name = "HitBurst"
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.amount = 14 if collider is GameZombie else 10
	burst.lifetime = 0.38
	burst.direction = -local_direction.normalized()
	burst.spread = 55.0
	burst.gravity = Vector2(0, 260)
	burst.initial_velocity_min = 70.0
	burst.initial_velocity_max = 210.0
	burst.damping_min = 140.0
	burst.damping_max = 260.0
	burst.scale_amount_min = 2.2
	burst.scale_amount_max = 4.2
	burst.z_index = 6
	if collider is GameZombie:
		burst.color = Color(0.565, 0.871, 0.376)
	elif collider is GamePlayer:
		burst.color = Color(0.882, 0.424, 0.369)
	else:
		burst.color = Color(0.882, 0.675, 0.369)
	parent.add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _physics_process(delta: float) -> void:
	if NetworkManager.is_client:
		global_position = global_position.lerp(network_position, clampf(delta * 24.0, 0.0, 1.0))
		return
	if _spent:
		return
	_lifetime_left -= delta
	if _lifetime_left <= 0.0:
		queue_free()
		return
	var previous_position: Vector2 = global_position
	var next_position: Vector2 = previous_position + local_direction.normalized() * local_speed * delta
	var query := PhysicsRayQueryParameters2D.create(previous_position, next_position, collision_mask)
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider") as Object
		if _is_owner(collider):
			global_position = next_position
			network_position = global_position
			return
		_resolve_hit(collider, hit.get("position", next_position))
		return
	global_position = next_position
	network_position = global_position


func _on_body_entered(body: Node2D) -> void:
	if NetworkManager.is_client or _spent:
		return
	if body is GameBullet:
		return
	if body is GamePlayer and body.get_multiplayer_authority() == owner_id:
		return
	if body is GameZombie and (body as GameZombie).dead:
		return
	_resolve_hit(body)


func _is_owner(collider: Object) -> bool:
	return collider is GamePlayer and (collider as GamePlayer).get_multiplayer_authority() == owner_id


func _resolve_hit(collider: Object, at: Vector2 = Vector2.INF) -> void:
	if _spent:
		return
	if collider is GameZombie and (collider as GameZombie).dead:
		return
	if collider is GamePlayer and (collider as GamePlayer).get_multiplayer_authority() == owner_id:
		return
	var impact: Vector2 = global_position if at == Vector2.INF else at
	if collider != null and collider.has_method("take_damage"):
		var damage: float = local_damage
		var shooter: GamePlayer = _owner_player()
		if collider is GameZombie:
			(collider as GameZombie).last_attacker_id = owner_id
			# Resonance: echo-stunned zombies take +35% bullet damage.
			if shooter != null and shooter.has_perk("echo_amp") \
					and (collider as GameZombie).is_echo_stunned():
				damage *= 1.35
		collider.call("take_damage", damage, impact, 100.0)
		UISoundManager.play_ui_sound("hit.wav")
		if collider is GameZombie and shooter != null \
				and shooter.has_perk("ricochet"):
			_ricochet(collider as GameZombie, damage)
	_spawn_hit_burst(impact, collider)
	_spent = true
	set_deferred("monitoring", false)
	$CollisionShape2D.set_deferred("disabled", true)
	queue_free()


func _owner_player() -> GamePlayer:
	for node: Node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer \
				and (node as GamePlayer).get_multiplayer_authority() == owner_id:
			return node as GamePlayer
	return null


## Ricochet perk: one bounce to the nearest other zombie within
## 220 px of the hit zombie, 60% damage -- full damage into slowed
## or stunned targets, so control builds get paid. The boss never
## donates a bounce. Host/single only (bullets resolve there).
func _ricochet(from_zombie: GameZombie, damage: float) -> void:
	if from_zombie.is_boss:
		return
	var best: GameZombie = null
	var best_distance: float = 220.0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and node != from_zombie:
			var candidate := node as GameZombie
			if candidate.dead or candidate.hp <= 0.0:
				continue
			var distance: float = from_zombie.global_position \
					.distance_to(candidate.global_position)
			if distance < best_distance:
				best_distance = distance
				best = candidate
	if best == null:
		return
	var factor: float = 1.0 if best.is_echo_stunned() or best.is_slowed() \
			else 0.6
	best.last_attacker_id = owner_id
	_spawn_ricochet_arc(from_zombie.global_position, best.global_position)
	best.take_damage(damage * factor, from_zombie.global_position, 80.0)


func _spawn_ricochet_arc(from_pos: Vector2, to_pos: Vector2) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var arc := Line2D.new()
	arc.width = 4.0
	arc.z_index = 6
	arc.default_color = Color(0.98, 0.80, 0.35, 0.95)
	arc.begin_cap_mode = Line2D.LINE_CAP_ROUND
	arc.end_cap_mode = Line2D.LINE_CAP_ROUND
	var mid: Vector2 = (from_pos + to_pos) * 0.5 \
			+ Vector2(0.0, -26.0)
	arc.points = PackedVector2Array([from_pos, mid, to_pos])
	parent.add_child(arc)
	var tween: Tween = arc.create_tween()
	tween.tween_property(arc, "modulate:a", 0.0, 0.22)
	tween.tween_callback(arc.queue_free)
