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
	if is_runner:
		_apply_runner_look()
	if network_position == Vector2.ZERO:
		network_position = global_position
	_last_network_health = float(health.get("current_health"))
	hp = _last_network_health
	max_hp = float(health.get("max_health"))


func _physics_process(delta: float) -> void:
	_ai_moving = false
	if dead:
		return
	if NetworkManager.is_client:
		return
	_nav_target_refresh_timer = maxf(0.0, _nav_target_refresh_timer - delta)
	_player_target_refresh_timer = maxf(0.0, _player_target_refresh_timer - delta)
	_tick_echo_stun(delta)
	_process_hurt(delta)
	if knockback_velocity.length_squared() > 1.0:
		velocity = knockback_velocity
		move_and_slide()
		network_position = global_position
		return
	_process_authoritative_ai()


func _process(delta: float) -> void:
	if dead:
		return
	_update_telegraph_visual(delta)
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
	_echo_stun_timer = maxf(_echo_stun_timer, duration)
	_echo_stun_elapsed = 0.0
	_show_echo_stun_label()
	if is_winding_up:
		_windup_interrupted = true
	velocity = Vector2.ZERO
	if NetworkManager.is_host:
		show_echo_stun.rpc(duration)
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
	label.position = Vector2(-45.0, -68.0)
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
		_update_animation(false)
		return
	var offset: Vector2 = target.global_position - global_position
	if offset.length() <= attack_range:
		velocity = Vector2.ZERO
		if _can_attack:
			_attack(target)
		_update_animation(false)
		return
	_move_toward_position(target.global_position, attack_range * 0.75)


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
	var target_changed: bool = navigation_agent.target_position.distance_squared_to(at) >= 24.0 * 24.0
	if _nav_target_refresh_timer <= 0.0 or target_changed:
		navigation_agent.target_position = at
		_nav_target_refresh_timer = NAV_TARGET_REFRESH_INTERVAL
	if offset.length() <= stopping_distance:
		velocity = Vector2.ZERO
		navigation_agent.velocity = Vector2.ZERO
		_update_animation(false)
		return
	var next_position: Vector2 = navigation_agent.get_next_path_position()
	var direction: Vector2 = (next_position - global_position).normalized()
	if direction == Vector2.ZERO:
		direction = offset.normalized()
	facing_left = direction.x < 0.0
	_ai_moving = true
	navigation_agent.velocity = direction * speed * _resin_speed_multiplier()
	_update_animation(true)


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
	if is_winding_up and knockback_force >= 200.0:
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
	label.position = global_position + Vector2(randf_range(-14.0, 14.0), -52.0)
	parent.add_child(label)
	label.global_position = global_position + Vector2(randf_range(-14.0, 14.0), -52.0)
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
		game.call("drop_zombie_coins", global_position, 4 if is_runner else 0)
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
				-68.0 + cos(_echo_stun_elapsed * 11.0) * 4.0)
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
	label.position = Vector2(-10.0, -86.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", -112.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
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
	animated_sprite.speed_scale = 1.0 if is_attacking else (1.45 if is_runner else 1.0)
	if is_attacking and animated_sprite.sprite_frames.has_animation("attack"):
		if animated_sprite.animation != "attack":
			animated_sprite.play("attack")
	elif moving and animated_sprite.sprite_frames.has_animation("walk"):
		if animated_sprite.animation != "walk":
			animated_sprite.play("walk")
	elif animated_sprite.sprite_frames.has_animation("idle") and animated_sprite.animation != "idle":
		animated_sprite.play("idle")
