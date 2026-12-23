extends CharacterBody2D
class_name GameZombie

const SNAPSHOT_INTERVAL: float = 0.033
# Threat tuning 2026-12-23: zombies were 55 px/s vs the hero's 200, so
# kiting was trivial and waves took 12-24 s to arrive, yet the attack
# was an instant untelegraphed hit from 80 px. Now: faster zombies, a
# visible 0.35 s windup the hero can dash/strafe out of, map zombies
# only aggro inside AGGRO_RADIUS (wave zombies always hunt), and a
# fast orange runner variant. Numbers checked with a strong-model
# design consult (claude-opus-5-5 via Ocean API).
const ATTACK_WINDUP: float = 0.35
const ATTACK_STRIKE_TOLERANCE: float = 14.0
const AGGRO_RADIUS: float = 950.0
const RUNNER_TINT := Color(1.4, 0.72, 0.42)
const NAV_TARGET_REFRESH_INTERVAL: float = 0.15
const PLAYER_TARGET_REFRESH_INTERVAL: float = 0.2
# Hybrid pathfinding (owner playtest 2026-12-23: zombies got stuck
# on blocks and stood there dumbly). Reproduced headless: the baked
# navmesh keeps exactly the body's half-width (20 px) from walls, so
# the old square 40x40 body caught a building corner and slid at
# 0.05 px/s forever (the body is a circle now, so corners slide).
# Steering follows the owner's rule: free
# line to the target -> smooth direct ("circular") movement; blocked
# or stuck -> square + diagonal grid path over the tile cells
# (AStarGrid2D, no corner cutting) through cell centres, which keep
# 25 px clearance. A stuck detector (tried to move, barely moved)
# forces the grid route, and a zombie standing inside a solid block
# first escapes to the nearest free cell.
const GRID_DECISION_INTERVAL: float = 0.15
const GRID_REPATH_INTERVAL: float = 0.45
const GRID_WAYPOINT_REACH: float = 20.0
const BOSS_WAYPOINT_REACH: float = 26.0
const STUCK_CHECK_INTERVAL: float = 0.7
const STUCK_MIN_PROGRESS: float = 14.0
const FORCE_GRID_AFTER_STUCK: float = 1.4
const ESCAPE_TIMEOUT: float = 1.6
# Zombie boss (owner request 2026-12-23): a huge zombie with a
# backpack full of stones. Up close it swings a bat; at mid range it
# pulls a stone out of the backpack and lobs it in an arc onto a
# marked ring the hero can dash out of. Below 35% HP it enrages:
# faster, and throws three stones at once.
const BOSS_SCALE: float = 2.4
const BOSS_TINT := Color(1.18, 0.84, 0.74)
const BOSS_BAT_RANGE: float = 168.0
const BOSS_BAT_STRIKE_RANGE: float = 196.0
const BOSS_BAT_WINDUP: float = 0.55
const BOSS_THROW_MIN_RANGE: float = 270.0
const BOSS_THROW_MAX_RANGE: float = 800.0
const BOSS_THROW_WINDUP: float = 0.65
const BOSS_STONE_RADIUS: float = 88.0
const BOSS_STONE_FLIGHT: float = 0.8
const BOSS_ENRAGE_RATIO: float = 0.35
const BOSS_ACTION_NONE: int = 0
const BOSS_ACTION_BAT_WINDUP: int = 1
const BOSS_ACTION_THROW_WINDUP: int = 2
const BOSS_ACTION_BAT_SWING: int = 3


## Procedural boss gear: backpack stuffed with stones and grass
## blocks, a spiked headband, and the bat. Drawn in facing space
## (x = forward) and mirrored by facing_left, so it tracks the
## sprite flip. One boss on screen, so a redraw per frame is cheap.
class BossGear:
	extends Node2D
	var facing_left: bool = false
	var action_code: int = 0
	var action_progress: float = 0.0
	var enraged: bool = false
	var _time: float = 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _p(x: float, y: float) -> Vector2:
		return Vector2(-x if facing_left else x, y)

	func _poly(points: Array, color: Color) -> void:
		var packed := PackedVector2Array()
		for point: Vector2 in points:
			packed.append(_p(point.x, point.y))
		draw_colored_polygon(packed, color)

	func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			points.append(_p(center.x + cos(a) * radii.x,
					center.y + sin(a) * radii.y))
		draw_colored_polygon(points, color)

	func _stone(center: Vector2, radius: float, spin: float) -> void:
		var points: Array = []
		for i: int in 7:
			var a: float = spin + TAU * float(i) / 7.0
			var r: float = radius * (0.82 + 0.18 * sin(float(i) * 2.7))
			points.append(center + Vector2(cos(a), sin(a)) * r)
		_poly(points, Color(0.42, 0.45, 0.52))
		_poly([center + Vector2(-radius * 0.4, -radius * 0.5),
				center + Vector2(radius * 0.25, -radius * 0.65),
				center + Vector2(radius * 0.1, -radius * 0.05),
				center + Vector2(-radius * 0.45, radius * 0.1)],
				Color(0.62, 0.66, 0.74))

	func _draw() -> void:
		_ellipse(Vector2(0, 74), Vector2(86, 20), Color(0, 0, 0, 0.28))
		if enraged:
			var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
			draw_arc(Vector2(0, 74), 92.0 + pulse * 10.0, 0.0, TAU, 48,
					Color(1.0, 0.3, 0.15, 0.35 + 0.3 * pulse), 7.0, true)
		_stone(Vector2(-66, -62), 21.0, 0.4)
		_stone(Vector2(-46, -70), 16.0, 1.7)
		_poly([Vector2(-92, -50), Vector2(-68, -50), Vector2(-68, -30),
				Vector2(-92, -30)], Color(0.36, 0.62, 0.28))
		_poly([Vector2(-92, -50), Vector2(-68, -50), Vector2(-68, -41),
				Vector2(-92, -41)], Color(0.5, 0.85, 0.34))
		_poly([Vector2(-94, -42), Vector2(-42, -48), Vector2(-36, 30),
				Vector2(-46, 48), Vector2(-86, 48), Vector2(-98, 26)],
				Color(0.5, 0.3, 0.14))
		_poly([Vector2(-90, -38), Vector2(-46, -43), Vector2(-42, 26),
				Vector2(-50, 42), Vector2(-82, 42), Vector2(-92, 22)],
				Color(0.64, 0.4, 0.19))
		_poly([Vector2(-90, -38), Vector2(-46, -43), Vector2(-44, -16),
				Vector2(-88, -12)], Color(0.76, 0.5, 0.24))
		_poly([Vector2(-82, 4), Vector2(-54, 1), Vector2(-52, 32),
				Vector2(-79, 34)], Color(0.44, 0.27, 0.13))
		draw_line(_p(-68, -44), _p(-66, 44), Color(0.3, 0.18, 0.08), 6.0)
		draw_circle(_p(-67, -15), 7.0, Color(1.0, 0.78, 0.2))
		_poly([Vector2(-34, -64), Vector2(34, -64), Vector2(36, -48),
				Vector2(-36, -48)], Color(0.82, 0.2, 0.18))
		for spike_x: float in [-26.0, -9.0, 9.0, 26.0]:
			_poly([Vector2(spike_x - 7, -62), Vector2(spike_x + 7, -62),
					Vector2(spike_x, -84)], Color(0.85, 0.88, 0.92))
		var hand := Vector2(52, -8)
		var angle: float = -1.95 + sin(_time * 2.0) * 0.06
		if action_code == 1:
			angle = lerpf(-1.95, -2.75, action_progress)
		elif action_code == 3:
			angle = lerpf(-2.75, 0.55, action_progress)
		elif action_code == 2:
			angle = -2.2
		var dir_vec := Vector2(cos(angle), sin(angle))
		var tip: Vector2 = hand + dir_vec * 114.0
		var side := Vector2(-dir_vec.y, dir_vec.x)
		if action_code == 3:
			for i: int in 5:
				var a: float = lerpf(-2.6, angle, float(i) / 4.0)
				var from: Vector2 = hand + Vector2(cos(a), sin(a)) * 52.0
				var to: Vector2 = hand + Vector2(cos(a), sin(a)) * 132.0
				draw_line(_p(from.x, from.y), _p(to.x, to.y),
						Color(1, 1, 1, 0.10 + 0.05 * float(i)), 10.0)
		_poly([hand + side * 5.0, tip + side * 11.0, tip - side * 11.0,
				hand - side * 5.0], Color(0.82, 0.62, 0.36))
		_poly([hand + dir_vec * 72.0 + side * 9.0, tip + side * 11.0,
				tip - side * 11.0, hand + dir_vec * 72.0 - side * 9.0],
				Color(0.68, 0.47, 0.24))
		draw_line(_p(hand.x, hand.y), _p(tip.x, tip.y),
				Color(0.55, 0.36, 0.17, 0.55), 3.0)
		draw_circle(_p(hand.x, hand.y), 10.0, Color(0.45, 0.72, 0.4))
		if action_code == 2:
			var lift: float = action_progress
			var stone_pos := Vector2(lerpf(-44.0, 30.0, lift),
					lerpf(-70.0, -118.0, lift))
			_stone(stone_pos, lerpf(14.0, 27.0, lift), _time * 3.0)
			draw_circle(_p(30, -92), 12.0, Color(0.45, 0.72, 0.4))


## A stone lobbed by the boss: arcs from the backpack to a marked
## ring, then lands with a crater. Damage is host/single only;
## clients spawn the same visual from an RPC.
class BossStone:
	extends Node2D
	var from_pos: Vector2
	var to_pos: Vector2
	var damage: float = 18.0
	var authoritative: bool = false
	var _elapsed: float = 0.0

	func _ready() -> void:
		z_index = 6
		global_position = from_pos

	func _process(delta: float) -> void:
		_elapsed += delta
		var t: float = clampf(_elapsed / 0.8, 0.0, 1.0)
		global_position = from_pos.lerp(to_pos, t)
		if t >= 1.0:
			_land()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_elapsed / 0.8, 0.0, 1.0)
		var ring_center: Vector2 = to_pos - global_position
		var pulse: float = 0.5 + 0.5 * sin(_elapsed * 18.0)
		draw_circle(ring_center, 88.0, Color(1.0, 0.25, 0.12, 0.16))
		draw_arc(ring_center, 88.0, 0.0, TAU, 56,
				Color(1.0, 0.35, 0.15, 0.65 + 0.35 * pulse), 6.0, true)
		draw_arc(ring_center, 88.0 * (1.0 - t) + 10.0, 0.0, TAU, 48,
				Color(1.0, 0.85, 0.3, 0.9), 5.0, true)
		var height: float = sin(PI * t) * 88.0
		var shadow_scale: float = lerpf(0.45, 1.0, t)
		draw_circle(Vector2.ZERO, 26.0 * shadow_scale, Color(0, 0, 0, 0.3))
		var stone_center := Vector2(0, -height)
		for i: int in 3:
			var back_t: float = maxf(t - 0.05 * float(i + 1), 0.0)
			var back_pos: Vector2 = from_pos.lerp(to_pos, back_t) \
					- global_position + Vector2(0, -sin(PI * back_t) * 88.0)
			draw_circle(back_pos, 16.0 - float(i) * 4.0,
					Color(0.7, 0.72, 0.78, 0.22 - 0.06 * float(i)))
		var points := PackedVector2Array()
		for i: int in 8:
			var a: float = _elapsed * 9.0 + TAU * float(i) / 8.0
			var r: float = 30.0 * (0.85 + 0.15 * sin(float(i) * 2.3))
			points.append(stone_center + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(points, Color(0.42, 0.45, 0.52))
		draw_circle(stone_center + Vector2(-9, -10), 11.0,
				Color(0.64, 0.68, 0.76))

	func _land() -> void:
		var parent: Node = get_parent()
		if parent != null:
			var crater := BossCrater.new()
			parent.add_child(crater)
			crater.global_position = to_pos
		UISoundManager.play_ui_sound("hit.wav")
		if authoritative:
			for node: Node in get_tree().get_nodes_in_group("player"):
				if not node is GamePlayer:
					continue
				var hero := node as GamePlayer
				if hero.visible and not hero.is_hidden \
						and not hero.is_airborne and hero.hp > 0.0 \
						and hero.global_position.distance_to(to_pos) <= 88.0:
					hero.take_contact_damage(damage, to_pos, 340.0)
		queue_free()


## Fading crater + dust ring where a boss stone landed.
class BossCrater:
	extends Node2D
	var _age: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_age += delta
		if _age >= 2.6:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var fade: float = 1.0 - clampf(_age / 2.6, 0.0, 1.0)
		var points := PackedVector2Array()
		for i: int in 28:
			var a: float = TAU * float(i) / 28.0
			var r: float = 62.0 * (0.85 + 0.15 * sin(float(i) * 3.1))
			points.append(Vector2(cos(a) * r, sin(a) * r * 0.55))
		draw_colored_polygon(points, Color(0.16, 0.12, 0.09, 0.55 * fade))
		for i: int in 6:
			var a: float = TAU * float(i) / 6.0 + 0.4
			draw_line(Vector2(cos(a) * 18.0, sin(a) * 10.0),
					Vector2(cos(a) * 74.0, sin(a) * 40.0),
					Color(0.1, 0.08, 0.06, 0.6 * fade), 5.0)
		var dust_radius: float = 30.0 + _age * 130.0
		if dust_radius < 150.0:
			draw_arc(Vector2.ZERO, dust_radius, 0.0, TAU, 48,
					Color(0.78, 0.7, 0.58, 0.5 * (1.0 - dust_radius / 150.0)),
					12.0, true)

@export var speed: float = 80.0
@export var attack_range: float = 72.0
@export var attack_damage: float = 10.0
@export var attack_cooldown: float = 1.0
@export var zombie_id: String = ""

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health: Node = $Health
@onready var navigation_agent: NavigationAgent2D = $NavigationAgent2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var network_position: Vector2 = Vector2.ZERO
var network_health: float = 30.0
var trajectory_pos: Vector2 = Vector2.ZERO
var trajectory_vel: Vector2 = Vector2.ZERO
var has_trajectory: bool = false
var hp: float = 30.0
var max_hp: float = 30.0
var network_alive: bool = true
var is_attacking: bool = false
var is_winding_up: bool = false
var is_runner: bool = false
var is_boss: bool = false
## Replicated so clients animate the bat / held stone too.
var boss_action_code: int = BOSS_ACTION_NONE
var boss_stone_damage: float = 18.0
var boss_enraged: bool = false
var _boss_gear: BossGear
var _boss_base_speed: float = 0.0
var _throw_cooldown: float = 1.2
var _boss_windup_duration: float = BOSS_BAT_WINDUP
## Wave zombies hunt across the whole map; map-placed zombies wait
## until a hero comes inside AGGRO_RADIUS or hurts them.
var hunts_always: bool = false
var facing_left: bool = false
var dead: bool = false
var _can_attack: bool = true
var knockback_velocity: Vector2 = Vector2.ZERO
var _resin_slows: Dictionary = {}
var _hurt_flash_timer: float = 0.0
## Echo Beacon stun: seconds left standing scrambled in place. Set by
## the host/single game; clients only mirror it for the visual.
var _echo_stun_timer: float = 0.0
var _echo_stun_elapsed: float = 0.0
var _echo_stun_label: Label = null
var _invuln_timer: float = 0.0
var _last_network_health: float = 30.0
var _noise_lures: Dictionary = {}
var _ai_moving: bool = false
var _nav_target_refresh_timer: float = 0.0
var _player_target_refresh_timer: float = 0.0
var _current_target: GamePlayer
var _alerted: bool = false
var _windup_interrupted: bool = false
var _windup_time: float = 0.0
var _last_hit_physics_frame: int = -1
var _base_modulate: Color = Color.WHITE
var _base_sprite_scale: float = 1.0
## Hybrid steering state (see GRID_* constants). The solid-cell grid
## is shared by every zombie on the same tilemap.
static var _grid_cache: Dictionary = {}
var _tilemap_ref: WeakRef
var _grid_path: Array[Vector2] = []
var _grid_path_index: int = 0
var _grid_target_cell: Vector2i = Vector2i.ZERO
var _has_grid_target_cell: bool = false
var _use_grid_path: bool = false
var _grid_decision_timer: float = 0.0
var _grid_repath_timer: float = 0.0
var _force_grid_timer: float = 0.0
var _no_pull_timer: float = 0.0
var _escape_active: bool = false
var _escape_point: Vector2 = Vector2.ZERO
var _escape_timer: float = 0.0
var _escape_attempt: int = 0
var _stuck_anchor: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0
var _stuck_tracking: bool = false


func _ready() -> void:
	if zombie_id.is_empty():
		zombie_id = str(name)
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 2
	navigation_agent.path_desired_distance = 8.0
	navigation_agent.target_desired_distance = attack_range * 0.75
	navigation_agent.radius = 20.0
	navigation_agent.avoidance_enabled = true
	if not navigation_agent.velocity_computed.is_connected(_on_safe_velocity_computed):
		navigation_agent.velocity_computed.connect(_on_safe_velocity_computed)
	if is_boss:
		_apply_boss_look()
	elif is_runner:
		_apply_runner_look()
	# Stagger steering decisions so a whole wave does not repath on
	# the same physics frame.
	_grid_decision_timer = randf() * GRID_DECISION_INTERVAL
	_grid_repath_timer = randf() * GRID_REPATH_INTERVAL
	if network_position == Vector2.ZERO:
		network_position = global_position
	_last_network_health = float(health.get("current_health"))
	hp = _last_network_health
	max_hp = float(health.get("max_health"))


func _physics_process(delta: float) -> void:
	var was_moving: bool = _ai_moving
	_ai_moving = false
	if dead:
		return
	if NetworkManager.is_client:
		return
	_nav_target_refresh_timer = maxf(0.0, _nav_target_refresh_timer - delta)
	_player_target_refresh_timer = maxf(0.0, _player_target_refresh_timer - delta)
	_grid_decision_timer = maxf(0.0, _grid_decision_timer - delta)
	_grid_repath_timer = maxf(0.0, _grid_repath_timer - delta)
	_force_grid_timer = maxf(0.0, _force_grid_timer - delta)
	_no_pull_timer = maxf(0.0, _no_pull_timer - delta)
	_escape_timer = maxf(0.0, _escape_timer - delta)
	_update_stuck_tracking(delta, was_moving)
	_tick_echo_stun(delta)
	_process_hurt(delta)
	_throw_cooldown = maxf(0.0, _throw_cooldown - delta)
	if knockback_velocity.length_squared() > 1.0:
		velocity = knockback_velocity
		move_and_slide()
		network_position = global_position
		return
	_process_authoritative_ai()


func _process(delta: float) -> void:
	if dead:
		return
	if is_boss and _boss_gear == null:
		_apply_boss_look()
	_update_telegraph_visual(delta)
	if _boss_gear != null:
		_boss_gear.facing_left = facing_left
		_boss_gear.action_code = boss_action_code
		_boss_gear.enraged = boss_enraged
		_boss_gear.action_progress = clampf(
				_windup_time / maxf(_boss_windup_duration, 0.01), 0.0, 1.0) \
				if is_winding_up else (1.0 if boss_action_code \
				== BOSS_ACTION_BAT_SWING else 0.0)
	if NetworkManager.is_client:
		# Clients mirror the stun timer for the visual only; the host
		# ticks the authoritative one in _physics_process.
		_tick_echo_stun(delta)
		_process_hurt(delta)
	if not NetworkManager.is_client:
		return
	if not has_trajectory:
		_apply_network_state()
		_update_animation(false)
		return
	var old_position: Vector2 = global_position
	var snapshot_step: float = delta / SNAPSHOT_INTERVAL
	trajectory_pos += trajectory_vel * snapshot_step
	var damping: float = 1.0 - pow(0.9, snapshot_step)
	trajectory_vel = trajectory_vel.lerp(Vector2.ZERO, damping)
	global_position = global_position.lerp(trajectory_pos, clampf(15.0 * delta, 0.0, 1.0))
	_apply_network_state()
	_update_animation(old_position.distance_squared_to(global_position) > 0.05)


func add_resin_slow(source_id: int, multiplier: float) -> void:
	_resin_slows[source_id] = clampf(multiplier, 0.1, 1.0)


func remove_resin_slow(source_id: int) -> void:
	_resin_slows.erase(source_id)


func is_echo_stunned() -> bool:
	return _echo_stun_timer > 0.0


## Echo Beacon pulse caught this zombie: freeze it in place and cancel
## a bite that was already winding up. Host/single only; clients get
## the visual through show_echo_stun. Returns true when applied.
func apply_echo_stun(duration: float) -> bool:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return false
	if dead or hp <= 0.0 or not is_finite(duration) or duration <= 0.0:
		return false
	# The boss shrugs the echo off faster: a beacon buys a breath,
	# not a free kill window.
	var effective: float = duration * (0.45 if is_boss else 1.0)
	_echo_stun_timer = maxf(_echo_stun_timer, effective)
	_echo_stun_elapsed = 0.0
	_show_echo_stun_label()
	if is_winding_up:
		_windup_interrupted = true
	velocity = Vector2.ZERO
	if NetworkManager.is_host:
		show_echo_stun.rpc(effective)
	return true


@rpc("authority", "call_local", "reliable")
func show_echo_stun(duration: float) -> void:
	# Visual mirror for clients (call_local also lands on the host,
	# where the timer is already set -- maxf keeps it harmless).
	if dead or not is_finite(duration) or duration <= 0.0:
		return
	_echo_stun_timer = maxf(_echo_stun_timer, duration)
	_echo_stun_elapsed = 0.0
	_show_echo_stun_label()


func _show_echo_stun_label() -> void:
	if is_instance_valid(_echo_stun_label):
		return
	var label := Label.new()
	label.name = "EchoStunLabel"
	label.text = "* * *"
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.16))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 11
	add_child(label)
	label.position = Vector2(-45.0, -150.0 if is_boss else -68.0)
	_echo_stun_label = label


func _clear_echo_stun_label() -> void:
	if is_instance_valid(_echo_stun_label):
		_echo_stun_label.queue_free()
	_echo_stun_label = null


func _tick_echo_stun(delta: float) -> void:
	if _echo_stun_timer <= 0.0:
		return
	_echo_stun_timer = maxf(0.0, _echo_stun_timer - delta)
	_echo_stun_elapsed += delta
	if _echo_stun_timer <= 0.0:
		_clear_echo_stun_label()
		if animated_sprite != null:
			animated_sprite.rotation = 0.0


func _resin_speed_multiplier() -> float:
	var multiplier: float = 1.0
	for value: Variant in _resin_slows.values():
		multiplier = minf(multiplier, float(value))
	return multiplier


func set_trajectory(pos: Vector2, vel: Vector2) -> void:
	trajectory_pos = pos
	trajectory_vel = vel
	has_trajectory = true


func _process_authoritative_ai() -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if is_echo_stunned():
		# Scrambled by the Echo Beacon: no hunting, no biting, planted
		# in place until the pulse wears off. Knockback still shoves.
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	if is_attacking:
		# Winding up / recovering: planted in place so the telegraph
		# reads and the hero can step out of the strike.
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	var lure: NoiseLure = _find_noise_lure()
	if lure != null:
		# Stop attacking players while distracted, but retain the attack cooldown.
		is_attacking = false
		_move_toward_position(lure.global_position, 12.0)
		return
	if _player_target_refresh_timer <= 0.0 or not _is_current_target_valid():
		var aggro_limit: float = INF if (hunts_always or _alerted) else AGGRO_RADIUS
		_current_target = _find_nearest_alive_player(aggro_limit)
		if _current_target != null and not _alerted:
			_alert()
		_player_target_refresh_timer = PLAYER_TARGET_REFRESH_INTERVAL
	var target: GamePlayer = _current_target
	if target == null:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	var offset: Vector2 = target.global_position - global_position
	if is_boss and _can_attack:
		if offset.length() <= BOSS_BAT_RANGE:
			velocity = Vector2.ZERO
			_boss_bat_attack(target)
			_update_animation(false)
			return
		if _throw_cooldown <= 0.0 and offset.length() >= BOSS_THROW_MIN_RANGE \
				and offset.length() <= BOSS_THROW_MAX_RANGE:
			velocity = Vector2.ZERO
			_boss_throw_attack(target)
			_update_animation(false)
			return
	if offset.length() <= attack_range:
		velocity = Vector2.ZERO
		if _can_attack:
			_attack(target)
		_update_animation(false)
		return
	_move_toward_position(target.global_position,
			BOSS_BAT_RANGE * 0.8 if is_boss else attack_range * 0.75)


func hear_noise_lure(lure: NoiseLure) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if dead or hp <= 0.0 or not is_instance_valid(lure) or not lure.can_attract(global_position):
		return
	_noise_lures[lure.get_instance_id()] = weakref(lure)


func forget_noise_lure(source_id: int) -> void:
	_noise_lures.erase(source_id)


func _find_noise_lure() -> NoiseLure:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return null
	var nearest: NoiseLure = null
	var nearest_distance: float = INF
	for source_id: int in _noise_lures.keys():
		var reference: WeakRef = _noise_lures[source_id]
		var lure: NoiseLure = reference.get_ref() as NoiseLure
		if not is_instance_valid(lure) or not lure.can_attract(global_position):
			_noise_lures.erase(source_id)
			continue
		var distance: float = global_position.distance_squared_to(lure.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = lure
	return nearest


func _move_toward_position(at: Vector2, stopping_distance: float) -> void:
	var offset: Vector2 = at - global_position
	if not is_equal_approx(navigation_agent.target_desired_distance, stopping_distance):
		navigation_agent.target_desired_distance = stopping_distance
	if offset.length() <= stopping_distance:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	# Keep the agent's target current: avoidance (velocity_computed)
	# only runs while the agent has an active navigation target, and
	# the navmesh route stays warm as the fallback.
	var target_changed: bool = navigation_agent.target_position.distance_squared_to(at) >= 24.0 * 24.0
	if _nav_target_refresh_timer <= 0.0 or target_changed:
		navigation_agent.target_position = at
		_nav_target_refresh_timer = NAV_TARGET_REFRESH_INTERVAL
	var direction: Vector2 = _steering_direction(at)
	if direction == Vector2.ZERO:
		direction = offset.normalized()
	if absf(direction.x) > 0.05:
		facing_left = direction.x < 0.0
	_ai_moving = true
	# The NavigationAgent is kept for RVO avoidance between zombies;
	# the desired direction itself comes from the hybrid steering.
	navigation_agent.velocity = direction * speed * _resin_speed_multiplier()
	_update_animation(true)


## Free line -> direct smooth movement; blocked or stuck -> square +
## diagonal grid path. Falls back to the baked navmesh when there is
## no tilemap or the grid has no route (target off-map, sealed room).
func _steering_direction(at: Vector2) -> Vector2:
	var tm: TileMapLayer = _ground_tilemap()
	if tm == null:
		return _nav_agent_direction(at)
	var margin: float = 42.0 if is_boss else 20.0
	var data: Dictionary = _grid_data(tm)
	var solid: Dictionary = data["solid"]
	var my_cell: Vector2i = tm.local_to_map(tm.to_local(global_position))
	# Standing inside a solid block (knocked in, spawned in): get out
	# to the nearest free cell centre before doing anything else.
	if solid.has(my_cell) or _escape_active:
		if not _escape_active:
			_start_escape(tm, data, my_cell)
		if _escape_active:
			var reach: float = BOSS_WAYPOINT_REACH if is_boss else GRID_WAYPOINT_REACH
			if not solid.has(my_cell) \
					and global_position.distance_to(_escape_point) <= reach:
				_escape_active = false
				_escape_attempt = 0
				_force_grid_timer = maxf(_force_grid_timer, 0.6)
				_grid_repath_timer = 0.0
			elif _escape_timer > 0.0:
				return (_escape_point - global_position).normalized()
			else:
				# That exit did not work; try the next candidate.
				_escape_active = false
				_escape_attempt += 1
	if _grid_decision_timer <= 0.0:
		_grid_decision_timer = GRID_DECISION_INTERVAL
		_use_grid_path = _force_grid_timer > 0.0 \
				or not has_clear_line(tm, global_position, at, margin + 4.0)
		if not _use_grid_path:
			_grid_path.clear()
			_grid_path_index = 0
	if not _use_grid_path:
		return (at - global_position).normalized()
	var target_cell: Vector2i = tm.local_to_map(tm.to_local(at))
	if _grid_path.is_empty() or _grid_repath_timer <= 0.0 \
			or not _has_grid_target_cell \
			or _grid_target_cell.distance_squared_to(target_cell) >= 4:
		_recompute_grid_path(tm, at, target_cell, margin)
	if _grid_path.is_empty():
		return _nav_agent_direction(at)
	_advance_grid_waypoints(tm, margin)
	if _grid_path_index >= _grid_path.size():
		return (at - global_position).normalized()
	var direction: Vector2 = (_grid_path[_grid_path_index] - global_position).normalized()
	return direction if direction != Vector2.ZERO \
			else (at - global_position).normalized()


func _recompute_grid_path(tm: TileMapLayer, at: Vector2,
		target_cell: Vector2i, margin: float) -> void:
	_grid_repath_timer = GRID_REPATH_INTERVAL
	_grid_target_cell = target_cell
	_has_grid_target_cell = true
	var my_cell: Vector2i = tm.local_to_map(tm.to_local(global_position))
	var cells: Array[Vector2i] = grid_path_cells(tm, my_cell, target_cell, is_boss)
	if cells.is_empty() and is_boss:
		# No corridor wide enough for the boss body; squeeze through
		# the normal grid instead of giving up.
		cells = grid_path_cells(tm, my_cell, target_cell, false)
	_grid_path.clear()
	_grid_path_index = 0
	var solid: Dictionary = _grid_data(tm)["solid"]
	for cell: Vector2i in cells:
		# Shift waypoints away from neighbouring blocks: a cell
		# centre is only 25 px from the next cell's wall, less than
		# the boss body's 42 px radius, so unshifted centres wedge
		# the boss on building corners. Normal zombies (20 px) need
		# no shift.
		var point: Vector2 = tm.to_global(tm.map_to_local(cell)) \
				+ _clearance_offset(solid, cell, margin)
		_grid_path.append(point)
	if not _grid_path.is_empty():
		_grid_path.append(at)
		_advance_grid_waypoints(tm, margin)


static func _clearance_offset(solid: Dictionary, cell: Vector2i,
		margin: float) -> Vector2:
	var push: float = clampf(margin + 4.0 - 25.0, 0.0, 24.0)
	if push <= 0.0:
		return Vector2.ZERO
	var offset := Vector2.ZERO
	if solid.has(cell + Vector2i(0, 1)):
		offset.y -= push
	if solid.has(cell + Vector2i(0, -1)):
		offset.y += push
	if solid.has(cell + Vector2i(1, 0)):
		offset.x -= push
	if solid.has(cell + Vector2i(-1, 0)):
		offset.x += push
	return offset


## Drop waypoints already reached, and string-pull: skip ahead while
## the line to the next waypoint is clear for the whole body, so the
## square/diagonal route still reads as smooth movement.
func _advance_grid_waypoints(tm: TileMapLayer, margin: float) -> void:
	var reach: float = BOSS_WAYPOINT_REACH if is_boss else GRID_WAYPOINT_REACH
	var advanced: bool = true
	while advanced and _grid_path_index < _grid_path.size():
		advanced = false
		if global_position.distance_to(_grid_path[_grid_path_index]) <= reach:
			_grid_path_index += 1
			advanced = true
		elif _no_pull_timer <= 0.0 \
				and _grid_path_index + 1 < _grid_path.size() \
				and has_clear_line(tm, global_position,
						_grid_path[_grid_path_index + 1], margin + 6.0, 0.0):
			_grid_path_index += 1
			advanced = true


func _start_escape(tm: TileMapLayer, data: Dictionary, my_cell: Vector2i) -> void:
	var candidates: Array[Vector2i] = _escape_candidates(data, my_cell)
	if candidates.is_empty():
		return
	var cell: Vector2i = candidates[mini(_escape_attempt, candidates.size() - 1)]
	_escape_point = tm.to_global(tm.map_to_local(cell))
	_escape_active = true
	_escape_timer = ESCAPE_TIMEOUT
	_grid_path.clear()
	_grid_path_index = 0


## Tried to move but barely moved: pressed against a block corner,
## wedged in a crowd, or inside a wall. Force the grid route; if
## already on it, skip the waypoint we are pressed against.
func _update_stuck_tracking(delta: float, was_moving: bool) -> void:
	if not was_moving or is_attacking or is_echo_stunned() \
			or knockback_velocity.length_squared() > 1.0:
		_stuck_tracking = false
		_stuck_timer = 0.0
		return
	if not _stuck_tracking:
		_stuck_tracking = true
		_stuck_anchor = global_position
		_stuck_timer = 0.0
		return
	_stuck_timer += delta
	if _stuck_timer < STUCK_CHECK_INTERVAL:
		return
	var progress: float = global_position.distance_to(_stuck_anchor)
	_stuck_anchor = global_position
	_stuck_timer = 0.0
	if progress >= STUCK_MIN_PROGRESS:
		return
	_force_grid_timer = FORCE_GRID_AFTER_STUCK
	# Follow cell centres strictly for a while: string-pulling is
	# what shaved the corner we just wedged on.
	_no_pull_timer = FORCE_GRID_AFTER_STUCK
	_grid_decision_timer = 0.0
	if _escape_active:
		_escape_active = false
		_escape_attempt += 1
		_grid_path.clear()
		_grid_path_index = 0
		_grid_repath_timer = 0.0
	elif _use_grid_path and _grid_path_index < _grid_path.size() - 1:
		_grid_path_index += 1
		_grid_repath_timer = GRID_REPATH_INTERVAL
	else:
		_grid_path.clear()
		_grid_path_index = 0
		_grid_repath_timer = 0.0


func _ground_tilemap() -> TileMapLayer:
	if _tilemap_ref != null:
		var cached: Object = _tilemap_ref.get_ref()
		if cached is TileMapLayer and is_instance_valid(cached):
			return cached as TileMapLayer
	var tm: TileMapLayer = get_tree().get_first_node_in_group("ground_tiles") as TileMapLayer
	_tilemap_ref = weakref(tm) if tm != null else null
	return tm


## Old navmesh steering, kept as the fallback route.
func _nav_agent_direction(at: Vector2) -> Vector2:
	var target_changed: bool = navigation_agent.target_position.distance_squared_to(at) >= 24.0 * 24.0
	if _nav_target_refresh_timer <= 0.0 or target_changed:
		navigation_agent.target_position = at
		_nav_target_refresh_timer = NAV_TARGET_REFRESH_INTERVAL
	var next_position: Vector2 = navigation_agent.get_next_path_position()
	var direction: Vector2 = (next_position - global_position).normalized()
	return direction if direction != Vector2.ZERO \
			else (at - global_position).normalized()


## Shared solid-cell grid for a tilemap, built once per map. A cell
## is solid when it has no tile or its tile carries a collision
## polygon -- the same definition physics uses. The boss grid also
## marks cells whose clearance-shifted centre would come within the
## 84 px boss body's radius of a block, so the boss only routes
## through gaps it actually fits (a street pinched between a
## building and a prop is fine for a normal zombie, not the boss).
static func _grid_data(tm: TileMapLayer) -> Dictionary:
	var key: int = tm.get_instance_id()
	var cached: Dictionary = _grid_cache.get(key, {})
	if not cached.is_empty():
		var ref: WeakRef = cached.get("tilemap_ref")
		if ref != null and ref.get_ref() == tm:
			return cached
	var rect: Rect2i = tm.get_used_rect()
	var solid: Dictionary = {}
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			var tile_data: TileData = tm.get_cell_tile_data(cell)
			if tile_data == null or tile_data.get_collision_polygons_count(0) > 0:
				solid[cell] = true
	var built: Dictionary = {
		"tilemap_ref": weakref(tm),
		"rect": rect,
		"solid": solid,
		"astar": _make_astar(tm, rect, solid, false),
		"astar_boss": _make_astar(tm, rect, solid, true),
	}
	_grid_cache[key] = built
	return built


static func _make_astar(tm: TileMapLayer, rect: Rect2i,
		solid: Dictionary, boss_body: bool) -> AStarGrid2D:
	var astar := AStarGrid2D.new()
	astar.region = rect
	astar.cell_size = Vector2(tm.tile_set.tile_size) if tm.tile_set != null \
			else Vector2(50.0, 50.0)
	# Square + diagonal steps, but never cut a solid corner.
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for cell: Vector2i in solid.keys():
		astar.set_point_solid(cell, true)
	if boss_body:
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				if not solid.has(cell) \
						and not _boss_fits_at(solid, cell):
					astar.set_point_solid(cell, true)
	return astar


## Can the boss body (radius 42) sit at this cell's clearance-
## shifted centre without touching a neighbouring block?
static func _boss_fits_at(solid: Dictionary, cell: Vector2i) -> bool:
	var point: Vector2 = _clearance_offset(solid, cell, 42.0)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not solid.has(cell + Vector2i(dx, dy)):
				continue
			var rect_min := Vector2(float(dx) * 50.0 - 25.0,
					float(dy) * 50.0 - 25.0)
			var rect_max := rect_min + Vector2(50.0, 50.0)
			var gap := Vector2(
					maxf(maxf(rect_min.x - point.x, point.x - rect_max.x), 0.0),
					maxf(maxf(rect_min.y - point.y, point.y - rect_max.y), 0.0))
			if gap.length() < 40.0:
				return false
	return true


## Square/diagonal cell route between two cells. Start or goal
## inside a solid block resolves to the nearest free cell, so a
## zombie in a wall still gets a route out.
static func grid_path_cells(tm: TileMapLayer, from_cell: Vector2i,
		to_cell: Vector2i, wide: bool = false) -> Array[Vector2i]:
	var data: Dictionary = _grid_data(tm)
	var rect: Rect2i = data["rect"]
	if not rect.has_point(from_cell) or not rect.has_point(to_cell):
		return []
	var astar: AStarGrid2D = data["astar_boss"] if wide else data["astar"]
	var start: Variant = from_cell if not astar.is_point_solid(from_cell) \
			else _nearest_free_cell(data, from_cell, wide)
	var goal: Variant = to_cell if not astar.is_point_solid(to_cell) \
			else _nearest_free_cell(data, to_cell, wide)
	if start == null or goal == null:
		return []
	return astar.get_id_path(start, goal)


static func _nearest_free_cell(data: Dictionary, origin: Vector2i,
		wide: bool) -> Variant:
	var rect: Rect2i = data["rect"]
	var solid: Dictionary = data["solid"]
	var astar: AStarGrid2D = data["astar_boss"] if wide else data["astar"]
	for radius: int in range(0, 9):
		var best: Variant = null
		var best_distance: float = INF
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var cell: Vector2i = origin + Vector2i(dx, dy)
				if not rect.has_point(cell):
					continue
				var blocked: bool = astar.is_point_solid(cell) if wide \
						else solid.has(cell)
				if blocked:
					continue
				var distance: float = float(dx * dx + dy * dy)
				if distance < best_distance:
					best_distance = distance
					best = cell
		if best != null:
			return best
	return null


## Free cells near a point, nearest first: escape exits from inside
## a solid block, in the order to try them.
static func _escape_candidates(data: Dictionary,
		origin: Vector2i) -> Array[Vector2i]:
	var rect: Rect2i = data["rect"]
	var solid: Dictionary = data["solid"]
	var candidates: Array[Vector2i] = []
	for dy: int in range(-6, 7):
		for dx: int in range(-6, 7):
			var cell: Vector2i = origin + Vector2i(dx, dy)
			if rect.has_point(cell) and not solid.has(cell):
				candidates.append(cell)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.distance_squared_to(origin) < b.distance_squared_to(origin))
	return candidates


## Is the straight line clear for a square body of half-width
## `margin`? Samples the four body corners along the segment; the
## first/last few px are skipped so a wall right behind the zombie
## or right behind the hero does not force the grid route.
static func has_clear_line(tm: TileMapLayer, from_pos: Vector2,
		to_pos: Vector2, margin: float, endpoint_skip: float = 12.0) -> bool:
	var data: Dictionary = _grid_data(tm)
	var solid: Dictionary = data["solid"]
	var distance: float = from_pos.distance_to(to_pos)
	if distance < 1.0:
		return true
	var steps: int = maxi(1, int(ceil(distance / 12.0)))
	var corners: Array[Vector2] = [
		Vector2(-margin, -margin), Vector2(margin, -margin),
		Vector2(-margin, margin), Vector2(margin, margin),
	]
	for i: int in range(steps + 1):
		var travelled: float = distance * float(i) / float(steps)
		if travelled < endpoint_skip or travelled > distance - endpoint_skip:
			continue
		var point: Vector2 = from_pos.lerp(to_pos, float(i) / float(steps))
		for corner: Vector2 in corners:
			var cell: Vector2i = tm.local_to_map(tm.to_local(point + corner))
			if solid.has(cell):
				return false
	return true


func _on_safe_velocity_computed(safe_velocity: Vector2) -> void:
	if dead or NetworkManager.is_client or is_attacking or not _ai_moving:
		return
	velocity = safe_velocity
	move_and_slide()
	network_position = global_position


func _find_nearest_alive_player(max_distance: float = INF) -> GamePlayer:
	var nearest: GamePlayer = null
	var nearest_distance: float = max_distance * max_distance
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var candidate := node as GamePlayer
		if not candidate.visible or candidate.is_hidden or candidate.is_airborne or candidate.hp <= 0.0:
			continue
		var distance: float = global_position.distance_squared_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


func _is_current_target_valid() -> bool:
	return is_instance_valid(_current_target) and _current_target.visible and not _current_target.is_hidden and not _current_target.is_airborne and _current_target.hp > 0.0


func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> void:
	if NetworkManager.is_client or dead or hp <= 0.0 or amount <= 0.0:
		return
	# Brief i-frames stop double-taps, but pellets of one shotgun blast
	# land in the same physics frame and must all count -- before this
	# a point-blank blast dealt 12 damage instead of 96 and the SMG
	# lost half its shots into the window.
	var physics_frame: int = Engine.get_physics_frames()
	if _invuln_timer > 0.0 and physics_frame != _last_hit_physics_frame:
		return
	_last_hit_physics_frame = physics_frame
	_invuln_timer = 0.03
	_hurt_flash_timer = 0.15
	if not _alerted:
		_alert()
	if is_boss:
		knockback_force *= 0.15
	if is_winding_up and knockback_force >= (450.0 if is_boss else 200.0):
		# A solid melee shove interrupts the windup: counterplay.
		_windup_interrupted = true
	if knockback_force > 0.0 and source_pos != Vector2.ZERO:
		var direction: Vector2 = (global_position - source_pos).normalized()
		knockback_velocity = direction * knockback_force
	health.call("take_damage", amount)
	network_health = float(health.get("current_health"))
	hp = network_health
	_last_network_health = network_health
	UISoundManager.play_ui_sound("zombie_hit.wav")
	_spawn_damage_number(amount, hp <= 0.0)
	_update_boss_enrage()
	if hp <= 0.0:
		_on_death(source_pos)


func _spawn_damage_number(amount: float, killing_blow: bool) -> void:
	# Floating damage numbers make hits readable in gameplay and in Shorts;
	# before this the only hit feedback was a 0.15 s red flash.
	var parent: Node = get_parent()
	if parent == null or amount <= 0.0:
		return
	var label := Label.new()
	label.text = str(maxi(1, int(round(amount))))
	label.add_theme_font_size_override("font_size", 34 if killing_blow else 26)
	label.add_theme_color_override("font_color",
			Color(1.0, 0.45, 0.2) if killing_blow else Color(1.0, 0.9, 0.35))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.16))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	label.position = global_position + Vector2(randf_range(-14.0, 14.0), -118.0 if is_boss else -52.0)
	parent.add_child(label)
	label.global_position = global_position + Vector2(randf_range(-14.0, 14.0), -118.0 if is_boss else -52.0)
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(0.6, 0.6)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 44.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


func _process_hurt(delta: float) -> void:
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
		pass # tint is owned by _update_telegraph_visual
	if knockback_velocity.length() > 5.0:
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	else:
		knockback_velocity = Vector2.ZERO


func _on_death(_source_pos: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return
	# Authoritative death (host/single only; clients get die_network):
	# the game drops the coin reward so it replicates via the spawner.
	var game: Node = get_tree().current_scene
	if game != null and game.has_method("drop_zombie_coins"):
		game.call("drop_zombie_coins", global_position,
				70 if is_boss else (4 if is_runner else 0))
	if is_boss and game != null and game.has_method("on_boss_defeated"):
		game.call("on_boss_defeated")
	if NetworkManager.is_single:
		_die()
	else:
		die_network.rpc()


@rpc("authority", "call_local", "reliable")
func die_network() -> void:
	_die()


func _die() -> void:
	if dead:
		return
	dead = true
	boss_action_code = BOSS_ACTION_NONE
	if _boss_gear != null:
		_boss_gear.visible = false
	_noise_lures.clear()
	_echo_stun_timer = 0.0
	_clear_echo_stun_label()
	if animated_sprite != null:
		# Death must play even if the zombie died frozen mid-stun.
		animated_sprite.rotation = 0.0
		animated_sprite.speed_scale = 1.0
	network_alive = false
	hp = 0.0
	network_health = 0.0
	modulate = Color(0.5, 0.5, 0.5, 0.5)
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	navigation_agent.avoidance_enabled = false
	UISoundManager.play_ui_sound("zombie_death.wav")
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation("death"):
		animated_sprite.play("death")
		await animated_sprite.animation_finished
	if is_instance_valid(self):
		queue_free()


func _apply_network_state() -> void:
	if absf(network_health - _last_network_health) > 0.01:
		var damage_amount: float = _last_network_health - network_health
		var was_hurt: bool = network_health < _last_network_health
		_last_network_health = network_health
		hp = network_health
		if health.has_method("set_network_health"):
			health.call("set_network_health", network_health)
		if was_hurt and hp > 0.0:
			_hurt_flash_timer = 0.15
			_spawn_damage_number(damage_amount, false)
		_update_boss_enrage()
	if not network_alive:
		_die()


func _attack(target: GamePlayer) -> void:
	# Telegraph first, strike second: the zombie plants, flashes and
	# swells for ATTACK_WINDUP, then hits only if the hero is still in
	# reach -- dashing or strafing out makes it whiff.
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	# Face the hero being struck: facing was only updated while moving,
	# so a zombie could swipe away from its target.
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(ATTACK_WINDUP).timeout
	is_winding_up = false
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0 \
			and not target.is_airborne and not target.is_hidden \
			and global_position.distance_to(target.global_position) \
				<= attack_range + ATTACK_STRIKE_TOLERANCE:
		target.take_contact_damage(attack_damage, global_position, 180.0)
	await get_tree().create_timer(attack_cooldown).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _apply_runner_look() -> void:
	# Runners bite softer than the wave's normal zombie (10 -> 8 at
	# wave 1) at every wave, instead of a flat 8 forever.
	attack_damage *= 0.8
	_base_modulate = RUNNER_TINT
	_base_sprite_scale = 0.92
	modulate = _base_modulate
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		animated_sprite.speed_scale = 1.45


func _update_telegraph_visual(delta: float) -> void:
	if _hurt_flash_timer > 0.0:
		modulate = Color(1.5, 0.3, 0.3, 1.0)
	elif is_echo_stunned():
		# Cyan echo tint, frozen pose, dizzy sway: readable at a glance
		# that this zombie is out of the fight for a moment.
		var echo_pulse: float = 0.5 + 0.5 * sin(_echo_stun_elapsed * 14.0)
		modulate = _base_modulate.lerp(Color(0.2, 1.9, 2.2), 0.6 + 0.35 * echo_pulse)
		if is_instance_valid(_echo_stun_label):
			_echo_stun_label.position = Vector2(
				-45.0 + sin(_echo_stun_elapsed * 9.0) * 8.0,
				(-150.0 if is_boss else -68.0) + cos(_echo_stun_elapsed * 11.0) * 4.0)
		if animated_sprite != null:
			animated_sprite.rotation = sin(_echo_stun_elapsed * 9.0) * 0.13
			if not is_equal_approx(animated_sprite.scale.x, _base_sprite_scale):
				animated_sprite.scale = Vector2.ONE * _base_sprite_scale
		return
	elif is_winding_up:
		_windup_time += delta
		var pulse: float = 0.5 + 0.5 * sin(_windup_time * 28.0)
		modulate = _base_modulate.lerp(Color(2.0, 1.1, 0.25), 0.45 + 0.45 * pulse)
		if animated_sprite != null:
			var swell: float = _base_sprite_scale * (1.0 + 0.16 * pulse)
			animated_sprite.scale = Vector2.ONE * swell
		return
	else:
		modulate = _base_modulate
	if animated_sprite != null and not is_equal_approx(animated_sprite.scale.x, _base_sprite_scale):
		animated_sprite.scale = Vector2.ONE * _base_sprite_scale


func _alert() -> void:
	if _alerted or dead:
		return
	_alerted = true
	if NetworkManager.is_single:
		_show_alert_label()
	elif NetworkManager.is_host:
		show_alert.rpc()


@rpc("authority", "call_local", "reliable")
func show_alert() -> void:
	_alerted = true
	_show_alert_label()


func _show_alert_label() -> void:
	if get_parent() == null or get_node_or_null("AlertLabel") != null:
		return
	var label := Label.new()
	label.name = "AlertLabel"
	label.text = "!"
	label.add_theme_font_size_override("font_size", 52)
	label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.1))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.16))
	label.add_theme_constant_override("outline_size", 10)
	label.z_index = 11
	add_child(label)
	label.position = Vector2(-10.0, -168.0 if is_boss else -86.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", -196.0 if is_boss else -112.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)


func _update_animation(moving: bool) -> void:
	animated_sprite.flip_h = facing_left
	if is_echo_stunned():
		# Frozen mid-pose while scrambled; the sway in the telegraph
		# visual carries the read.
		animated_sprite.speed_scale = 0.0
		return
	# Attack frames are timed to the windup/strike/cooldown clock
	# (ZombieFrames.tres), so they always play at 1x -- the runner's
	# 1.45x cycle speed would land the swipe before the damage does.
	animated_sprite.speed_scale = 1.0 if is_attacking else \
			(1.45 if is_runner else (0.72 if is_boss else 1.0))
	if is_attacking and animated_sprite.sprite_frames.has_animation("attack"):
		if animated_sprite.animation != "attack":
			animated_sprite.play("attack")
	elif moving and animated_sprite.sprite_frames.has_animation("walk"):
		if animated_sprite.animation != "walk":
			animated_sprite.play("walk")
	elif animated_sprite.sprite_frames.has_animation("idle") and animated_sprite.animation != "idle":
		animated_sprite.play("idle")


## Huge boss look: 2.4x sprite, fat collision, backpack + bat gear,
## and a name plate. Idempotent; safe on host, single and clients.
func _apply_boss_look() -> void:
	if _boss_gear != null:
		return
	_base_modulate = BOSS_TINT
	_base_sprite_scale = BOSS_SCALE
	modulate = _base_modulate
	attack_range = BOSS_BAT_RANGE
	if _boss_base_speed <= 0.0:
		_boss_base_speed = speed
	if animated_sprite != null:
		animated_sprite.scale = Vector2.ONE * BOSS_SCALE
	if collision_shape != null:
		collision_shape.scale = Vector2(2.1, 2.1)
	if navigation_agent != null:
		navigation_agent.radius = 46.0
		navigation_agent.target_desired_distance = BOSS_BAT_RANGE * 0.8
	_boss_gear = BossGear.new()
	_boss_gear.name = "BossGear"
	_boss_gear.z_index = 2
	add_child(_boss_gear)
	var plate := Label.new()
	plate.name = "BossPlate"
	plate.text = tr("ZOMBIE BOSS")
	plate.add_theme_font_size_override("font_size", 27)
	plate.add_theme_color_override("font_color", Color(1.0, 0.45, 0.25))
	plate.add_theme_color_override("font_outline_color", Color(0.08, 0.1, 0.16))
	plate.add_theme_constant_override("outline_size", 9)
	plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.size = Vector2(280, 48)
	plate.position = Vector2(-140, -146)
	plate.z_index = 11
	add_child(plate)


func boss_hp_ratio() -> float:
	return clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)


func _update_boss_enrage() -> void:
	if not is_boss or boss_enraged or dead or hp <= 0.0:
		return
	if boss_hp_ratio() > BOSS_ENRAGE_RATIO:
		return
	boss_enraged = true
	_base_modulate = Color(1.45, 0.62, 0.5)
	if _boss_base_speed > 0.0 and not NetworkManager.is_client:
		speed = _boss_base_speed * 1.35
	_show_alert_label()
	UISoundManager.play_ui_sound("zombie_death.wav")


## Bat swing: long raised-bat telegraph, then a heavy arc hit with
## big knockback. Stepping/dashing out of BOSS_BAT_STRIKE_RANGE
## makes it whiff, same fairness rule as the normal zombie bite.
func _boss_bat_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	boss_action_code = BOSS_ACTION_BAT_WINDUP
	_boss_windup_duration = BOSS_BAT_WINDUP
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	await get_tree().create_timer(BOSS_BAT_WINDUP).timeout
	is_winding_up = false
	boss_action_code = BOSS_ACTION_BAT_SWING
	UISoundManager.play_ui_sound("weapon_swing.wav")
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0 \
			and not target.is_airborne and not target.is_hidden \
			and global_position.distance_to(target.global_position) \
				<= BOSS_BAT_STRIKE_RANGE:
		target.take_contact_damage(attack_damage, global_position, 430.0)
	await get_tree().create_timer(0.32).timeout
	boss_action_code = BOSS_ACTION_NONE
	await get_tree().create_timer(0.85).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


## Stone throw: pull a stone from the backpack (visible windup),
## lob it at where the hero is heading; the landing ring is the
## exact damage radius. Enraged: three stones in a fan.
func _boss_throw_attack(target: GamePlayer) -> void:
	_can_attack = false
	is_attacking = true
	is_winding_up = true
	boss_action_code = BOSS_ACTION_THROW_WINDUP
	_boss_windup_duration = BOSS_THROW_WINDUP
	facing_left = target.global_position.x < global_position.x
	_windup_interrupted = false
	_windup_time = 0.0
	_update_animation(false)
	# Aim locks when the windup starts: moving during the windup or
	# the flight both dodge the ring. Re-aiming at launch would
	# punish exactly the dodge the telegraph asks for.
	var aim: Vector2 = target.global_position + target.velocity * 0.32
	await get_tree().create_timer(BOSS_THROW_WINDUP).timeout
	is_winding_up = false
	boss_action_code = BOSS_ACTION_NONE
	_throw_cooldown = 1.7 if boss_enraged else 2.7
	if is_instance_valid(self) and not dead and not _windup_interrupted \
			and is_instance_valid(target) and target.hp > 0.0:
		var offsets: Array[Vector2] = [Vector2.ZERO]
		if boss_enraged:
			var side: Vector2 = (aim - global_position).normalized().orthogonal()
			offsets = [Vector2.ZERO, side * 145.0, -side * 145.0]
		for offset: Vector2 in offsets:
			_launch_boss_stone(aim + offset)
	await get_tree().create_timer(0.55).timeout
	if is_instance_valid(self) and not dead:
		_can_attack = true
		is_attacking = false


func _launch_boss_stone(to_pos: Vector2) -> void:
	var from_pos: Vector2 = global_position + Vector2(0, -96)
	_spawn_boss_stone(from_pos, to_pos, true)
	if NetworkManager.is_host:
		sync_boss_stone.rpc(from_pos, to_pos)


@rpc("authority", "call_remote", "reliable")
func sync_boss_stone(from_pos: Vector2, to_pos: Vector2) -> void:
	_spawn_boss_stone(from_pos, to_pos, false)


func _spawn_boss_stone(from_pos: Vector2, to_pos: Vector2,
		authoritative: bool) -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var stone := BossStone.new()
	stone.from_pos = from_pos
	stone.to_pos = to_pos
	stone.damage = boss_stone_damage
	stone.authoritative = authoritative and not NetworkManager.is_client
	parent.add_child(stone)
