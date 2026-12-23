extends Node2D
class_name PulseBeacon

## Server-only, one-shot pulse. After adding the scene to the match, call
## emit_pulse(player). Inventory consumption and spawning belong to the caller.
## The pulse does two things inside detection_radius: it reveals opponents
## hiding in stealth bushes to the owner, and it stuns zombies -- without
## the stun the item was dead weight in classic mode, where there are no
## hidden opponents at all (player report 2026-12-23).
@export var detection_radius: float = 280.0
@export var detection_duration: float = 4.0
@export var stun_duration: float = 1.8

var owner_peer_id: int = 0
var _emitted: bool = false
var _remaining: float = 0.0
var _age: float = 0.0
var _visual_only: bool = false
var _targets: Array[WeakRef] = []


func _ready() -> void:
	set_process(false)


func emit_pulse(player: GamePlayer) -> bool:
	if not is_inside_tree() or _emitted:
		return false
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return false
	if not is_instance_valid(player) or not player.is_inside_tree() or player._dead or player.hp <= 0.0:
		return false
	if not is_finite(detection_radius) or not is_finite(detection_duration) \
			or not is_finite(stun_duration):
		return false
	if detection_radius <= 0.0 or detection_duration <= 0.0 or stun_duration < 0.0:
		return false
	owner_peer_id = player.get_multiplayer_authority()
	global_position = player.global_position
	_emitted = true
	_remaining = detection_duration
	_age = 0.0
	# Sample once: walking into the area after this instant does not reveal you.
	# Keep is_hidden unchanged; it is replicated to every participant.
	for node: Node in get_tree().get_nodes_in_group("player"):
		var target: GamePlayer = node as GamePlayer
		if target == null or target == player or target.get_multiplayer_authority() == owner_peer_id:
			continue
		if target._dead or target.hp <= 0.0 or not target.is_in_stealth_bush():
			continue
		if global_position.distance_to(target.global_position) > detection_radius:
			continue
		target.grant_pulse_detection(owner_peer_id, get_instance_id(), detection_duration)
		_targets.append(weakref(target))
	# Zombies caught by the pulse are stunned where they stand: the echo
	# scrambles them, interrupting any bite windup. Sampled once, like
	# the reveal -- walking in after the pulse does not stun you.
	if stun_duration > 0.0:
		for node: Node in get_tree().get_nodes_in_group("enemy"):
			var zombie: GameZombie = node as GameZombie
			if zombie == null or zombie.dead or zombie.hp <= 0.0:
				continue
			if global_position.distance_to(zombie.global_position) > detection_radius:
				continue
			zombie.apply_echo_stun(stun_duration)
	set_process(true)
	queue_redraw()
	return true


func show_visual_only(world_position: Vector2, radius: float, duration: float = 0.8) -> void:
	global_position = world_position
	detection_radius = maxf(radius, 1.0)
	_remaining = maxf(duration, 0.1)
	_age = 0.0
	_visual_only = true
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	_remaining -= delta
	queue_redraw()
	if _remaining <= 0.0:
		queue_free()


func _draw() -> void:
	var pulse_progress: float = clampf(_age / 0.65, 0.0, 1.0)
	var fade: float = 1.0 - pulse_progress if not _visual_only else clampf(_remaining / 0.25, 0.0, 1.0)
	if fade > 0.0:
		var wave_radius: float = lerpf(16.0, detection_radius, ease(pulse_progress, 0.7))
		draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 64, Color(0.243, 0.859, 0.847, fade * 0.75), 7.0, true)
		draw_arc(Vector2.ZERO, wave_radius - 7.0, 0.0, TAU, 64, Color(0.831, 0.969, 0.953, fade), 2.0, true)
	if not _visual_only:
		draw_circle(Vector2.ZERO, 9.0, Color(0.09, 0.235, 0.369, 0.95))
		draw_circle(Vector2.ZERO, 5.0, Color(0.427, 0.894, 0.867, 1.0))


func _exit_tree() -> void:
	# Also clear detections if the match removes the beacon early.
	for reference: WeakRef in _targets:
		var target: GamePlayer = reference.get_ref() as GamePlayer
		if is_instance_valid(target) and target.is_inside_tree():
			target.revoke_pulse_detection(owner_peer_id, get_instance_id())
	_targets.clear()
