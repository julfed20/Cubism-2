extends CharacterBody2D
class_name GamePlayer

# Локальный игрок обрабатывает ввод и синхронизирует позицию по сети.
signal player_died(player_id: int)
signal last_stand_triggered(player_id: int)

const WEAPON_IDS: Array[String] = ["pistol", "smg", "shotgun", "rifle"]
# Armor: one worn piece per slot (head/chest), looted from chests and
# equipped from the inventory. The overlay sheet shares the hero
# sheet's frame layout, so the piece tracks the skin's animation.
# Head and chest defense stack multiplicatively, capped so a full
# steel set never turns the hero into a tank.
const ARMOR_SLOTS: Array[String] = ["head", "chest"]
const MAX_ARMOR_REDUCTION: float = 0.45
# Medkit anti-softlock (owner playtest + correction 2026-12-24):
# ONLY while the tutorial lesson explicitly sends the hero to pick
# up a medkit may the game throw the least-needed item out of a
# full inventory onto the ground and take the medkit, selected and
# ready. In every other case -- normal Classic/BR/online matches,
# the low-HP tip, other tutorial steps -- the player's inventory
# is never touched; the medkit stays on the ground and the player
# decides what to drop. The hero must also actually be wounded
# (at or below 80% HP) for the swap.
const MEDKIT_SWAP_HP_RATIO: float = 0.8
const MEDKIT_SWAP_DROP_FORCE: float = 560.0
const MEDKIT_SWAP_PICKUP_DELAY: float = 1.5
const MELEE_WEAPON_IDS: Array[String] = []
const SNAPSHOT_INTERVAL: float = 0.033
# 140 px: still outranges the zombie strike (72), no longer a 200 px
# force field that juggles a zombie forever (threat tuning 2026-12-23).
const MELEE_RANGE: float = 140.0
const MELEE_HALF_ANGLE: float = deg_to_rad(60.0)
const MELEE_SWEEP_HALF_ANGLE: float = deg_to_rad(65.0)
const MELEE_SWEEP_DURATION: float = 0.20
# Weapon melee (owner request 2026-12-23): an empty gun is still a
# weapon, not a reason to punch. When the magazine is empty the hero
# swings the gun itself -- windup over the shoulder, a fast arc through
# the aim direction, follow-through -- and the hit lands at the strike
# moment, not on the button press. Heavier guns swing slower and wider
# and hit harder; fists stay the fallback only with no gun equipped.
# swing = full animation seconds, arc = total sweep radians.
const WEAPON_MELEE_STATS: Dictionary = {
	"pistol": {"damage": 16.0, "knockback": 340.0, "cooldown": 0.38,
		"swing": 0.30, "arc": 2.0, "reach": 34.0},
	"smg": {"damage": 16.0, "knockback": 360.0, "cooldown": 0.42,
		"swing": 0.34, "arc": 2.1, "reach": 36.0},
	"shotgun": {"damage": 22.0, "knockback": 480.0, "cooldown": 0.56,
		"swing": 0.43, "arc": 2.4, "reach": 42.0},
	"rifle": {"damage": 20.0, "knockback": 450.0, "cooldown": 0.52,
		"swing": 0.41, "arc": 2.3, "reach": 42.0},
}
const FIST_MELEE_STATS: Dictionary = {"damage": 15.0, "knockback": 300.0,
	"cooldown": 0.42, "swing": 0.30, "arc": 1.9, "reach": 30.0}
# Fraction of the swing spent winding up; the hit + slash + whoosh all
# land when the strike phase starts.
const MELEE_WINDUP_FRACTION: float = 0.28
const MELEE_STRIKE_END_FRACTION: float = 0.62
const WORLD_COLLISION_MASK: int = 1
const CAMERA_SHAKE_DURATION: float = 0.12
const AimMarkerScript: GDScript = preload("res://scripts/aim_marker.gd")
const ThrowPreviewScript: GDScript = preload("res://scripts/throw_preview.gd")
# Dash: a short burst to break out of a zombie ring. Brief i-frames make
# it a real dodge, the cooldown keeps it from replacing walking.
const DASH_DURATION: float = 0.18
const DASH_COOLDOWN: float = 2.2
const DASH_SPEED_MULTIPLIER: float = 3.1
const DASH_GHOST_INTERVAL: float = 0.03
# Last Stand mercy (hidden game-feel math the owner asked for after the
# "win on 1 HP" design video): once per match a lethal hit leaves the
# hero on exactly 1 HP behind a short golden shield instead of killing,
# and damage taken at low HP is quietly softened. Together they make
# knife-edge comebacks -- the clip-worthy moments -- happen far more
# often. Host/single authoritative like all damage; the flag lives on
# the player node, so a new match (new node) re-arms it and respawning
# inside the same match does not.
# OWNER RULE (2026-12-23): never announce this to the player -- no HUD
# hint, no floating label, no heal sting. The save must feel like the
# player's own clutch, not the game rescuing them. Only wordless
# feedback stays: golden pulse, shield tint, camera shake.
const LAST_STAND_SHIELD_SECONDS: float = 1.5
const LOW_HP_MERCY_THRESHOLD: float = 0.3
const LOW_HP_DAMAGE_MULTIPLIER: float = 0.75
var movement_revision: int = 0

@export var speed: float = 4.0 * 50.0 # 4 тайла/с при размере тайла 50 px.
@export var peer_id: String = "1"
@export var is_local: bool = true
@export var is_hidden: bool = false
# True while riding the BR plane / parachute: untouchable, zombies ignore us.
var is_airborne: bool = false
# BR drop state, replicated from the owning peer (MovementSynchronizer)
# so every client and the host see the same plane/parachute state:
# 0 = on the ground, 1 = in the plane (hidden), 2 = under parachute.
var drop_phase: int = 0:
	set(value):
		drop_phase = value
		is_airborne = value > 0
		if not _dead:
			visible = value != 1
# 1 high in the sky -> 0 at touchdown; drives remote parachute scale.
var drop_height_ratio: float = 0.0
var _canopy: Polygon2D
var _canopy_shadow: Polygon2D
var _canopy_strings: Array[Line2D] = []
var _resin_slows: Dictionary = {}

@onready var health: Node = $Health
@onready var inventory: Inventory = $Inventory
@onready var camera: Camera2D = $Camera2D
@onready var body_sprite: Sprite2D = $Sprite2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var melee_pivot: Node2D = $MeleePivot
@onready var melee_sprite: AnimatedSprite2D = $MeleePivot/MeleeSlash

var current_weapon_slot: int = -1
var current_weapon: Dictionary = {}
var magazine: Dictionary = {}
var ammo_reserve: Dictionary = {}
var coins: int = 0
# Last full-inventory medkit swap this hero made (host/single):
# {dropped_id, dropped_amount, medkit_slot}. game.gd reads it after
# collect_item to tell the owning client (confirm_pickup) which
# slot to select and what to toast; empty when no swap happened.
var last_medkit_swap: Dictionary = {}
# Permanent coin-shop upgrades (levels 0..5), applied to every copy of
# this hero: locally from GameState, on the host/other clients via
# game.report_upgrades/sync_upgrades so max HP and damage agree online.
var upgrade_levels: Dictionary = {"vitality": 0, "power": 0, "speed": 0,
		"dash": 0, "magnet": 0, "toughness": 0}
var damage_multiplier: float = 1.0
# In-run perks (scripts/perks.gd): chosen 1-of-3 at wave milestones,
# unique, reset every match because the player node is recreated.
# Host/single applies the choice, game.sync_perks replicates the list
# so every copy agrees on magnet radius, armor and dash effects.
var perks: Dictionary = {}
var _perk_speed_timer: float = 0.0
var _perk_portal_reset_cooldown: float = 0.0
var _perk_portal_blast_cooldown: float = 0.0
var _perk_kill_cut_cooldown: float = 0.0
var _perk_nova_cooldown: float = 0.0
var _perk_tar_trail_timer: float = 0.0
var _perk_coins_since_heal: int = 0
var _base_speed: float = 0.0
var _base_max_health: float = 100.0
var hp: float = 100.0
var max_hp: float = 100.0
# Worn armor item ids per slot ("" = bare). Replicated by the
# StateSynchronizer, so every peer sees the same helmet/chestplate on
# the skin and the host applies the same defense it shows.
var equipped_armor: Dictionary = {"head": "", "chest": ""}:
	set(value):
		var previous: Dictionary = equipped_armor
		equipped_armor = value
		_refresh_armor_visual()
		# The worn star / selected label in the HUD follow the
		# inventory signal; equipping changes no slot contents, so
		# announce it explicitly (also covers the client receiving
		# equipped_armor by replication).
		if _armor_ready and inventory != null:
			inventory.changed.emit()
		# Feedback only for a real change on our own hero (not the
		# spawn snapshot, not a remote hero the host is simulating).
		if _armor_ready and is_local and previous != value:
			for slot_name: String in ARMOR_SLOTS:
				var item_id: String = str(value.get(slot_name, ""))
				if not item_id.is_empty() \
						and item_id != str(previous.get(slot_name, "")):
					_spawn_armor_label(item_id)
					UISoundManager.play_ui_sound("pickup.wav")
var _armor_sprites: Dictionary = {}
var _armor_ready: bool = false
var network_weapon_id: String = ""
var network_aim_angle: float = 0.0
var network_inventory: Array = []
var network_position_q: Vector2i = Vector2i.ZERO
var trajectory_pos: Vector2 = Vector2.ZERO
var trajectory_vel: Vector2 = Vector2.ZERO
var has_trajectory: bool = false
var _mobile_aim_direction: Vector2 = Vector2.RIGHT
var _tap_fire_held: bool = false
# Local tap-to-fire feedback: marker at the aim point, orange + tracking
# while aim assist is locked onto an enemy. Never replicated.
var _aim_marker: Node2D
var _aim_lock_target: Node2D
# Local throw aim preview (tar bomb / noise lure): arc + landing ring
# while the throwable is selected. Never replicated.
var _throw_preview: Node2D

var _fire_timer: float = 0.0
var _camera_base_offset: Vector2 = Vector2.ZERO
var _camera_shake_strength: float = 0.0
var _camera_shake_remaining: float = 0.0
var _melee_timer: float = 0.0
var _melee_swing_tween: Tween
# Active swing animation (weapon or fists). _swing_timer counts down
# from _swing_duration; the weapon pivot is driven from these in
# _update_weapon_swing after the normal aim rotation is applied, so
# local, host and remote copies all swing the same way.
var _swing_timer: float = 0.0
var _swing_duration: float = 0.0
var _swing_aim_angle: float = 0.0
var _swing_side: float = 1.0
var _next_swing_side: float = 1.0
var _swing_weapon_id: String = ""
var _swing_arc: float = 2.0
var _swing_reach: float = 34.0
# Authoritative hit waiting for the strike moment (single/host only).
var _pending_melee_timer: float = -1.0
var _pending_melee_direction: Vector2 = Vector2.RIGHT
var _pending_melee_damage: float = 0.0
var _pending_melee_knockback: float = 0.0
var _swing_ghosts_spawned: int = 0
var _movement_send_timer: float = 0.0
var _pulse_expiry_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var _hurt_flash_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT
var _dash_ghost_timer: float = 0.0
var _last_move_direction: Vector2 = Vector2.RIGHT
var _invuln_timer: float = 0.0
var _shield_timer: float = 0.0
var _last_stand_used: bool = false
var _last_stand_timer: float = 0.0
var _dead: bool = false
var _last_replicated_hp: float = 100.0
var _last_network_inventory_text: String = ""
var _last_remote_weapon_id: String = ""
var _applying_network_inventory: bool = false
var _stealth_bushes: Array[Node] = []
# Private per-viewer deadlines; never include these in replication.
var _pulse_detections: Dictionary = {}
# Frame-by-frame body animation (sprites/hero_sheet.png, 96x96 frames,
# 8 cols x 3 rows: idle 4 / walk 8 / dash 2; tools/generate_hero_sheet.py).
# The old procedural bob/squash of one static sprite read as jerky. The
# walk phase advances by measured travelled distance (one full cycle per
# STRIDE_CYCLE_PX), so feet plant instead of sliding at any speed, and
# remote players animate from their replicated movement with no extra
# network traffic. Idle is a slow 2 s breathing loop; stopping settles
# the cycle onto a contact pose before idle takes over, so there is no
# frozen mid-step pop.
const HERO_IDLE_FRAME_BASE: int = 0
const HERO_WALK_FRAME_BASE: int = 8
const HERO_DASH_FRAME_BASE: int = 16
const HERO_IDLE_FRAMES: int = 4
const HERO_WALK_FRAMES: int = 8
const STRIDE_CYCLE_PX: float = 80.0
const IDLE_CYCLE_SECONDS: float = 2.0
var _idle_time: float = 0.0
var _walk_phase: float = 0.0 # in cycles, 0 and 0.5 are contact poses
var _anim_walking: bool = false
var _last_step_half: int = -1
var _anim_speed_ratio: float = 0.0
var _last_anim_position: Vector2 = Vector2.ZERO
var _body_base_position: Vector2 = Vector2.ZERO
var _body_base_scale: Vector2 = Vector2.ONE
var _recoil_timer: float = 0.0
var _recoil_duration: float = 0.09
var _recoil_strength: float = 5.0
var _muzzle_flash: Polygon2D


func _ready() -> void:
	add_to_group("player")
	is_local = NetworkManager.is_single or get_multiplayer_authority() == NetworkManager.get_local_player_id()
	camera.enabled = is_local
	_camera_base_offset = camera.offset
	melee_sprite.visible = false
	_body_base_position = body_sprite.position
	_body_base_scale = body_sprite.scale
	if WinterTheme.is_active():
		# Santa hat is painted into the winter hero sheet frames.
		body_sprite.texture = load(WinterTheme.WINTER_HERO_SHEET) as Texture2D
	_last_anim_position = global_position
	_setup_muzzle_flash()
	_setup_armor_visual()
	_setup_drop_visual()
	_setup_melee_animation()
	melee_sprite.animation_finished.connect(_on_melee_animation_finished)
	_base_speed = speed
	_base_max_health = float(health.get("max_health"))
	if is_local:
		apply_upgrades(GameState.get_upgrade_levels())
	health.died.connect(_on_died)
	health.health_changed.connect(_on_health_changed)
	inventory.changed.connect(_on_inventory_changed)
	hp = float(health.get("current_health"))
	max_hp = float(health.get("max_health"))
	network_position_q = Vector2i(
		NetworkManager.quantize(global_position.x),
		NetworkManager.quantize(global_position.y)
	)
	_last_replicated_hp = hp
	if is_local:
		_aim_marker = AimMarkerScript.new() as Node2D
		_aim_marker.name = "AimMarker"
		add_child(_aim_marker)
		_throw_preview = ThrowPreviewScript.new() as Node2D
		_throw_preview.name = "ThrowPreview"
		add_child(_throw_preview)
		var joystick := get_tree().get_first_node_in_group("virtual_joystick") as ScreenJoystick
		if joystick != null:
			joystick.aim_position_changed.connect(_on_aim_position_changed)
			joystick.aim_fire_changed.connect(_on_aim_fire_changed)
	_update_stealth_visual()
	_refresh_armor_visual()
	_armor_ready = true
	_on_inventory_changed()
	# on_weapon_picked (via inventory) loads the magazine and grants
	# the reserve, same as any weapon picked up from a chest.
	if inventory.add_item("pistol"):
		select_inventory_slot(inventory.selected_slot if inventory.selected_slot >= 0 else 0)
	var scene_root: Node = get_tree().current_scene
	var death_panel: Node = scene_root.get_node_or_null("UI/DeathPanel") \
		if scene_root != null else null
	if is_local and death_panel != null and death_panel.has_signal("respawn_requested"):
		death_panel.respawn_requested.connect(_respawn)


## Vitality +10 max HP/level, Power +5% damage/level, Speed +3%/level,
## Dash -8% cooldown/level, Magnet +12% coin radius/level,
## Toughness -3% damage taken/level (multiplicative with armor).
## Idempotent: recomputed from base stats, current HP keeps the damage
## already taken (delta of the max change is added when alive).
func apply_upgrades(levels: Dictionary) -> void:
	for upgrade_id: String in upgrade_levels.keys():
		upgrade_levels[upgrade_id] = clampi(int(levels.get(upgrade_id, 0)), 0, 5)
	damage_multiplier = 1.0 + 0.05 * float(upgrade_levels["power"])
	if GameState.is_daily_mutator("glass_hero"):
		damage_multiplier *= 1.3
	speed = _base_speed * (1.0 + 0.03 * float(upgrade_levels["speed"]))
	if GameState.is_daily_mutator("dash_fury"):
		speed *= 1.10
	var new_max: float = _base_max_health + 10.0 * float(upgrade_levels["vitality"])
	var old_max: float = float(health.get("max_health"))
	if not is_equal_approx(new_max, old_max):
		health.set("max_health", new_max)
		var current: float = float(health.get("current_health"))
		if current > 0.0:
			health.set("current_health", clampf(current + new_max - old_max, 1.0, new_max))
	max_hp = new_max
	hp = float(health.get("current_health"))


## Full dash recharge with the Dash upgrade applied.
func dash_cooldown_total() -> float:
	var total: float = DASH_COOLDOWN * pow(0.92, float(upgrade_levels.get("dash", 0)))
	if GameState.is_daily_mutator("dash_fury"):
		total *= 0.55
	return total


## How far coins start flying to this hero (Magnet upgrade, plus the
## Greedy Magnet perk's +60%).
func coin_magnet_radius() -> float:
	var radius: float = 175.0 * pow(1.12, float(upgrade_levels.get("magnet", 0)))
	if has_perk("magnet_greed"):
		radius *= 1.6
	return radius


## --- In-run perks -----------------------------------------------------
func has_perk(perk_id: String) -> bool:
	return bool(perks.get(perk_id, false))


func perk_ids() -> Array:
	var ids: Array = []
	for perk_id: String in Perks.ALL_IDS:
		if has_perk(perk_id):
			ids.append(perk_id)
	return ids


## Apply one perk (host/single choice or host sync). Unique: taking
## the same perk twice is a no-op. Returns true when newly applied.
func apply_perk(perk_id: String) -> bool:
	if not Perks.is_perk(perk_id) or has_perk(perk_id):
		return false
	perks[perk_id] = true
	return true


## Replace the whole perk set from the host's authoritative list.
func set_perks(ids: Array) -> void:
	perks.clear()
	for perk_id: Variant in ids:
		if Perks.is_perk(str(perk_id)):
			perks[str(perk_id)] = true


## Kill credit from game.on_zombie_killed (host/single): Second Wind
## cuts the dash cooldown, capped so a dense horde cannot chain
## dashes forever; a boss kill resets it fully.
func on_perk_kill(is_boss: bool) -> void:
	if not has_perk("kill_recharge") or _dead:
		return
	if is_boss:
		_dash_cooldown_timer = 0.0
		return
	if _perk_kill_cut_cooldown > 0.0:
		return
	_perk_kill_cut_cooldown = 0.8
	_dash_cooldown_timer = maxf(0.6, _dash_cooldown_timer - 0.5) \
			if _dash_cooldown_timer > 0.6 else _dash_cooldown_timer


## Portal exit perks (host/single calls this from the teleport hook;
## the blast itself is game-side). Portal Surge: dash reset at most
## once per 8 s plus a 2 s speed burst.
func on_portal_exit_perks() -> void:
	if has_perk("portal_dash"):
		_perk_speed_timer = 2.0
		if _perk_portal_reset_cooldown <= 0.0:
			_perk_portal_reset_cooldown = 8.0
			_dash_cooldown_timer = 0.0


## Blast Exit readiness + arming (game triggers the actual wave).
func portal_blast_ready() -> bool:
	return has_perk("portal_blast") and _perk_portal_blast_cooldown <= 0.0


func arm_portal_blast_cooldown() -> void:
	_perk_portal_blast_cooldown = 6.0


## Movement speed factor from Portal Surge (1.0 normally).
func perk_speed_multiplier() -> float:
	return 1.25 if _perk_speed_timer > 0.0 else 1.0


## Greedy Magnet: every 25 coins collected heal 2 HP.
func _perk_coin_collected(amount: int) -> void:
	if not has_perk("magnet_greed") or amount <= 0 or _dead:
		return
	_perk_coins_since_heal += amount
	while _perk_coins_since_heal >= 25:
		_perk_coins_since_heal -= 25
		heal(2.0)


## Incoming-damage factor from the Toughness upgrade (and the
## Glass Hero daily mutator, which makes every hit hurt more).
func toughness_damage_multiplier() -> float:
	var factor: float = pow(0.97, float(upgrade_levels.get("toughness", 0)))
	if GameState.is_daily_mutator("glass_hero"):
		factor *= 1.5
	return factor


## Rich Run daily mutator: picked-up coins count double.
func daily_coin_amount(amount: int) -> int:
	return amount * 2 if GameState.is_daily_mutator("rich_run") else amount


func apply_movement_snapshot(revision: int, server_position: Vector2) -> bool:
	if not NetworkManager.is_client or revision < movement_revision:
		return false
	var changed: bool = revision > movement_revision
	if changed:
		movement_revision = revision
	if changed:
		global_position = server_position
		set_trajectory(server_position, Vector2.ZERO)
		velocity = Vector2.ZERO
	return changed


func accepts_client_movement(revision: int) -> bool:
	return not _dead and revision == movement_revision


func take_contact_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> bool:
	return take_damage(amount, source_pos, knockback_force)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_fire_timer = maxf(0.0, _fire_timer - delta)
	_melee_timer = maxf(0.0, _melee_timer - delta)
	_update_pending_melee(delta)
	if not is_local:
		_process_hurt(delta)
		return
	if is_airborne:
		velocity = Vector2.ZERO
		_process_hurt(delta)
		network_position_q = Vector2i(
			NetworkManager.quantize(global_position.x),
			NetworkManager.quantize(global_position.y)
		)
		if NetworkManager.is_client:
			_movement_send_timer -= delta
			if _movement_send_timer <= 0.0:
				_movement_send_timer = SNAPSHOT_INTERVAL
				NetworkManager.send_move(network_position_q.x, network_position_q.y, movement_revision)
		return
	var direction: Vector2 = _get_move_direction()
	if direction.length_squared() > 0.01:
		_last_move_direction = direction.normalized()
	if _dash_timer > 0.0:
		velocity = _dash_direction * speed * DASH_SPEED_MULTIPLIER + knockback_velocity
	else:
		velocity = direction * speed * perk_speed_multiplier() \
				* _resin_speed_multiplier() + knockback_velocity
	move_and_slide()
	_process_hurt(delta)
	network_position_q = Vector2i(
		NetworkManager.quantize(global_position.x),
		NetworkManager.quantize(global_position.y)
	)
	if NetworkManager.is_client:
		_movement_send_timer -= delta
		if _movement_send_timer <= 0.0:
			_movement_send_timer = SNAPSHOT_INTERVAL
			NetworkManager.send_move(network_position_q.x, network_position_q.y, movement_revision)


func _get_move_direction() -> Vector2:
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var joystick := get_tree().get_first_node_in_group("virtual_joystick") as ScreenJoystick
	if SettingsManager.mobile_controls_enabled() and joystick != null and joystick.value.length_squared() > 0.0001:
		direction = joystick.value
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	return direction


func is_dashing() -> bool:
	return _dash_timer > 0.0


func dash_cooldown_remaining() -> float:
	return _dash_cooldown_timer


func dash_ready() -> bool:
	return _dash_cooldown_timer <= 0.0 and not _dead


## 0 while recharging right after a dash, 1 when the dash is ready.
func dash_cooldown_ratio() -> float:
	if _dash_cooldown_timer <= 0.0:
		return 1.0
	return clampf(1.0 - _dash_cooldown_timer / dash_cooldown_total(), 0.0, 1.0)


## Dash toward the current move direction (or the aim when standing still,
## or an explicit direction). Returns false while on cooldown / dead.
func try_dash(direction: Vector2 = Vector2.ZERO) -> bool:
	if not is_local or _dead or is_airborne or _dash_cooldown_timer > 0.0:
		return false
	var dash_direction: Vector2 = direction
	if dash_direction.length_squared() <= 0.01:
		dash_direction = _get_move_direction()
	if dash_direction.length_squared() <= 0.01:
		dash_direction = _get_aim_direction()
	if dash_direction.length_squared() <= 0.01:
		dash_direction = _last_move_direction
	_start_dash(dash_direction.normalized())
	UISoundManager.play_ui_sound("dash.wav")
	if NetworkManager.is_client:
		sync_dash.rpc_id(1, _dash_direction)
	elif NetworkManager.is_host:
		sync_dash.rpc(_dash_direction)
	return true


func _start_dash(direction: Vector2) -> void:
	_dash_direction = direction
	_dash_timer = DASH_DURATION
	_dash_cooldown_timer = dash_cooldown_total()
	_dash_ghost_timer = 0.0
	# I-frames for the whole burst plus a small landing grace.
	_invuln_timer = maxf(_invuln_timer, DASH_DURATION + 0.05)
	_spawn_dash_ghost()


@rpc("any_peer", "call_remote", "reliable")
func sync_dash(direction: Vector2) -> void:
	# Only the host or this player's owner may start a dash visual; the host
	# copy also gets the i-frames so zombie hits respect the dodge.
	var sender: int = multiplayer.get_remote_sender_id()
	if sender != 1 and sender != get_multiplayer_authority():
		return
	if _dead or direction.length_squared() <= 0.01:
		return
	_start_dash(direction.normalized())


func _update_dash(delta: float) -> void:
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	_perk_speed_timer = maxf(0.0, _perk_speed_timer - delta)
	_perk_portal_reset_cooldown = maxf(0.0, _perk_portal_reset_cooldown - delta)
	_perk_portal_blast_cooldown = maxf(0.0, _perk_portal_blast_cooldown - delta)
	_perk_kill_cut_cooldown = maxf(0.0, _perk_kill_cut_cooldown - delta)
	_perk_nova_cooldown = maxf(0.0, _perk_nova_cooldown - delta)
	if _dash_timer <= 0.0:
		return
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_ghost_timer -= delta
	if _dash_ghost_timer <= 0.0:
		_dash_ghost_timer = DASH_GHOST_INTERVAL
		_spawn_dash_ghost()
	# Tar Trail: the dash paints sticky resin behind the hero. Host/
	# single only -- the host copy dashes via sync_dash, so clients
	# see the puddles through the same path as tar-bomb resin sync.
	# Trail resin is weaker than the bomb's (x0.6 vs x0.55 slow).
	if has_perk("tar_trail") and not NetworkManager.is_client:
		_perk_tar_trail_timer -= delta
		if _perk_tar_trail_timer <= 0.0:
			_perk_tar_trail_timer = 0.07
			var game: Node = get_tree().current_scene
			if game != null and game.has_method("spawn_tar_trail_patch"):
				game.call("spawn_tar_trail_patch", global_position)


func _spawn_dash_ghost() -> void:
	var parent: Node = get_parent()
	var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
	if parent == null or sprite == null or sprite.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.vframes = sprite.vframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ghost.global_position = global_position
	ghost.global_rotation = global_rotation
	ghost.scale = sprite.scale
	# Above the ground tiles, below the melee slash (z 3).
	ghost.z_index = 1
	ghost.modulate = Color(0.537, 0.902, 0.914, 0.55)
	parent.add_child(ghost)
	for slot_name: String in ARMOR_SLOTS:
		var armor_sprite: Sprite2D = _armor_sprites.get(slot_name) as Sprite2D
		if armor_sprite == null or not armor_sprite.visible \
				or armor_sprite.texture == null:
			continue
		var armor_ghost := Sprite2D.new()
		armor_ghost.texture = armor_sprite.texture
		armor_ghost.hframes = armor_sprite.hframes
		armor_ghost.vframes = armor_sprite.vframes
		armor_ghost.frame = armor_sprite.frame
		armor_ghost.flip_h = armor_sprite.flip_h
		armor_ghost.texture_filter = armor_sprite.texture_filter
		armor_ghost.global_position = global_position
		armor_ghost.global_rotation = global_rotation
		armor_ghost.scale = armor_sprite.scale
		armor_ghost.z_index = 1
		armor_ghost.modulate = Color(0.537, 0.902, 0.914, 0.55)
		parent.add_child(armor_ghost)
		var armor_tween: Tween = armor_ghost.create_tween()
		armor_tween.tween_property(armor_ghost, "modulate:a", 0.0, 0.28)
		armor_tween.tween_callback(armor_ghost.queue_free)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tween.tween_callback(ghost.queue_free)


func _setup_muzzle_flash() -> void:
	_muzzle_flash = Polygon2D.new()
	_muzzle_flash.name = "MuzzleFlash"
	_muzzle_flash.polygon = PackedVector2Array([
		Vector2(16, 0), Vector2(4, -4), Vector2(8, -13), Vector2(0, -6),
		Vector2(-6, -11), Vector2(-4, -3), Vector2(-12, 0), Vector2(-4, 3),
		Vector2(-6, 11), Vector2(0, 6), Vector2(8, 13), Vector2(4, 4)])
	_muzzle_flash.color = Color(0.882, 0.753, 0.369, 0.95)
	_muzzle_flash.position = Vector2(44, 0)
	_muzzle_flash.z_index = 4
	_muzzle_flash.visible = false
	weapon_pivot.add_child(_muzzle_flash)


func _update_body_animation(delta: float) -> void:
	if delta <= 0.0:
		return
	var distance: float = global_position.distance_to(_last_anim_position)
	_last_anim_position = global_position
	var measured_speed: float = distance / delta
	# Teleports (portals, respawn, drop landing) must not read as sprinting.
	var target_ratio: float = clampf(measured_speed / speed, 0.0, 1.4)
	if measured_speed > speed * 4.0:
		target_ratio = 0.0
		distance = 0.0
	# ~90 ms smoothing: starts/stops ease instead of snapping frames.
	_anim_speed_ratio = lerpf(_anim_speed_ratio, target_ratio,
			1.0 - exp(-delta / 0.09))
	body_sprite.position = _body_base_position
	body_sprite.scale = _body_base_scale
	if _dead:
		body_sprite.frame = HERO_IDLE_FRAME_BASE
		body_sprite.rotation = 0.0
		_anim_walking = false
		_sync_armor_visual()
		return
	if _dash_timer > 0.0:
		# Lunge poses, not a sped-up walk cycle (0.18 s would spin it).
		body_sprite.frame = HERO_DASH_FRAME_BASE \
				+ (0 if _dash_timer > DASH_DURATION * 0.45 else 1)
		body_sprite.rotation = lerpf(body_sprite.rotation,
				_dash_direction.x * 0.10, clampf(18.0 * delta, 0.0, 1.0))
		_anim_walking = true
	elif is_airborne:
		# Under the parachute the legs dangle: calm idle breathing.
		_idle_time += delta
		body_sprite.frame = HERO_IDLE_FRAME_BASE \
				+ int(_idle_time / IDLE_CYCLE_SECONDS * HERO_IDLE_FRAMES) % HERO_IDLE_FRAMES
		body_sprite.rotation = lerpf(body_sprite.rotation, 0.0,
				clampf(8.0 * delta, 0.0, 1.0))
		_anim_walking = false
	else:
		body_sprite.rotation = lerpf(body_sprite.rotation, 0.0,
				clampf(14.0 * delta, 0.0, 1.0))
		if not _anim_walking and _anim_speed_ratio > 0.08:
			# Start every walk on a contact pose, never mid-swing.
			_anim_walking = true
			_walk_phase = 0.0
			_last_step_half = -1
		if _anim_walking:
			# Phase from travelled distance: feet match the ground.
			# Capped so knockback does not spin the cycle.
			_walk_phase += minf(distance, speed * 1.8 * delta) / STRIDE_CYCLE_PX
			if target_ratio < 0.05:
				# Stopping: finish the current step onto the next
				# contact pose, then hand over to idle.
				var contact: float = ceilf(_walk_phase * 2.0) / 2.0
				_walk_phase = minf(_walk_phase + 1.8 * delta, contact)
				if _walk_phase >= contact and _anim_speed_ratio < 0.07:
					_anim_walking = false
					_idle_time = 0.0
			if _anim_walking:
				body_sprite.frame = HERO_WALK_FRAME_BASE \
						+ int(floorf(_walk_phase * HERO_WALK_FRAMES)) % HERO_WALK_FRAMES
				# Footsteps land exactly on the contact poses.
				var step_half: int = int(floorf(_walk_phase * 2.0))
				if step_half != _last_step_half:
					_last_step_half = step_half
					if is_local and measured_speed > speed * 0.3:
						UISoundManager.play_ui_sound(_surface_step_sound())
		if not _anim_walking:
			_idle_time += delta
			body_sprite.frame = HERO_IDLE_FRAME_BASE \
					+ int(_idle_time / IDLE_CYCLE_SECONDS * HERO_IDLE_FRAMES) % HERO_IDLE_FRAMES
	# Face the aim side, with a dead zone so aiming straight up/down
	# does not flicker the body left/right every frame.
	var aim_sign: float = 0.0
	if is_local:
		var aim_x: float = (_get_aim_world_position() - global_position).x
		if absf(aim_x) > 12.0:
			aim_sign = signf(aim_x)
	elif absf(cos(network_aim_angle)) > 0.2:
		aim_sign = signf(cos(network_aim_angle))
	if aim_sign != 0.0:
		body_sprite.flip_h = aim_sign < 0.0
	_sync_armor_visual()


func _update_recoil(delta: float) -> void:
	if _recoil_timer <= 0.0:
		weapon_sprite.position.x = 20.0
		if _muzzle_flash != null:
			_muzzle_flash.visible = false
		return
	_recoil_timer = maxf(0.0, _recoil_timer - delta)
	var t: float = _recoil_timer / _recoil_duration
	weapon_sprite.position.x = 20.0 - _recoil_strength * t
	if _muzzle_flash != null:
		# Flash only for the first ~45 ms of the recoil.
		_muzzle_flash.visible = _recoil_duration - _recoil_timer < 0.045
		var flash_scale: float = 0.9 + 0.35 * t
		_muzzle_flash.scale = Vector2(flash_scale, flash_scale)


func _process(delta: float) -> void:
	_update_drop_visual()
	_update_camera_shake(delta)
	_update_body_animation(delta)
	_update_recoil(delta)
	_update_dash(delta)
	_pulse_expiry_timer -= delta
	if _pulse_expiry_timer <= 0.0:
		_pulse_expiry_timer = 0.2
		if _expire_pulse_detections():
			_update_stealth_visual()
	if NetworkManager.is_client:
		_apply_replicated_inventory()
		_apply_replicated_health()
	if is_local:
		_update_aim_lock()
		_update_throw_preview()
		var aim: Vector2 = _get_aim_world_position() - global_position
		if aim.length_squared() > 0.001:
			weapon_pivot.rotation = aim.angle()
			network_aim_angle = weapon_pivot.rotation
			weapon_sprite.flip_v = aim.x < 0.0
		if not _dead and not is_airborne:
			var loaded_ammo: int = _current_loaded_ammo()
			if SettingsManager.mobile_controls_enabled() and _tap_fire_held:
				# Tap/hold on the playfield (or on a zombie) fires toward the
				# tap point; no need to reach for the distant FIRE button.
				_try_tap_attack()
			elif _mouse_shoot_input_allowed():
				if current_weapon.is_empty() or loaded_ammo <= 0:
					if Input.is_action_just_pressed("shoot"):
						melee_attack()
				elif Input.is_action_pressed("shoot") and _fire_timer <= 0.0:
					shoot()
		_update_weapon_swing(delta)
		return
	weapon_pivot.rotation = network_aim_angle
	weapon_sprite.flip_v = cos(network_aim_angle) < 0.0
	_apply_remote_weapon_visual()
	_update_weapon_swing(delta)
	if not NetworkManager.is_client or not has_trajectory:
		return
	var snapshot_step: float = delta / SNAPSHOT_INTERVAL
	trajectory_pos += trajectory_vel * snapshot_step
	var damping: float = 1.0 - pow(0.9, snapshot_step)
	trajectory_vel = trajectory_vel.lerp(Vector2.ZERO, damping)
	global_position = global_position.lerp(trajectory_pos, clampf(15.0 * delta, 0.0, 1.0))


func enter_stealth_bush(bush: Node) -> void:
	if _dead or _stealth_bushes.has(bush):
		return
	_stealth_bushes.append(bush)
	_set_hidden_state(true)


func exit_stealth_bush(bush: Node) -> void:
	_stealth_bushes.erase(bush)
	if _stealth_bushes.is_empty():
		_set_hidden_state(false)


func _set_hidden_state(value: bool) -> void:
	if is_hidden == value:
		return
	is_hidden = value
	_update_stealth_visual()


func _is_concealed() -> bool:
	var revealed: bool = is_pulse_detected_by(NetworkManager.get_local_player_id())
	return is_hidden and not is_local and not revealed


func _update_stealth_visual() -> void:
	var concealed: bool = _is_concealed()
	# Root visible is server-replicated and used by combat; keep it unchanged.
	$Sprite2D.visible = not concealed
	weapon_pivot.visible = not concealed
	_refresh_armor_visual()
	self_modulate = Color(1, 1, 1, 0.48 if is_hidden and is_local else 1.0)


func is_in_stealth_bush() -> bool:
	return is_hidden


func grant_pulse_detection(viewer_id: int, source_id: int, duration: float) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if _dead or hp <= 0.0 or viewer_id <= 0 or not is_finite(duration) or duration <= 0.0:
		return
	_store_pulse_detection(viewer_id, source_id, duration)
	if NetworkManager.is_host and viewer_id != NetworkManager.get_local_player_id() and multiplayer.get_peers().has(viewer_id):
		sync_pulse_detection.rpc_id(viewer_id, source_id, duration)


func revoke_pulse_detection(viewer_id: int, source_id: int) -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	_remove_pulse_detection(viewer_id, source_id)
	if NetworkManager.is_host and viewer_id != NetworkManager.get_local_player_id() and multiplayer.get_peers().has(viewer_id):
		sync_pulse_detection.rpc_id(viewer_id, source_id, 0.0)


@rpc("any_peer", "call_remote", "reliable")
func sync_pulse_detection(source_id: int, duration: float) -> void:
	# Player authority belongs to its owner, so explicitly require the host.
	if not NetworkManager.is_client or multiplayer.get_remote_sender_id() != 1:
		return
	if not is_finite(duration) or duration < 0.0:
		return
	var viewer_id: int = NetworkManager.get_local_player_id()
	if duration == 0.0:
		_remove_pulse_detection(viewer_id, source_id)
	elif not _dead and hp > 0.0:
		_store_pulse_detection(viewer_id, source_id, duration)


func _store_pulse_detection(viewer_id: int, source_id: int, duration: float) -> void:
	var sources: Dictionary = _pulse_detections.get(viewer_id, {})
	sources[source_id] = Time.get_ticks_msec() + int(ceil(duration * 1000.0))
	_pulse_detections[viewer_id] = sources
	_update_stealth_visual()


func _remove_pulse_detection(viewer_id: int, source_id: int) -> void:
	var sources: Dictionary = _pulse_detections.get(viewer_id, {})
	sources.erase(source_id)
	if sources.is_empty():
		_pulse_detections.erase(viewer_id)
	_update_stealth_visual()


func is_pulse_detected_by(viewer_id: int) -> bool:
	if _dead or hp <= 0.0:
		return false
	var sources: Dictionary = _pulse_detections.get(viewer_id, {})
	var now: int = Time.get_ticks_msec()
	for deadline: Variant in sources.values():
		if int(deadline) > now:
			return true
	return false


func _expire_pulse_detections() -> bool:
	var now: int = Time.get_ticks_msec()
	var expired_any: bool = false
	for viewer_id: Variant in _pulse_detections.keys():
		var sources: Dictionary = _pulse_detections[viewer_id]
		for source_id: Variant in sources.keys():
			if int(sources[source_id]) <= now:
				sources.erase(source_id)
				expired_any = true
		if sources.is_empty():
			_pulse_detections.erase(viewer_id)
	return expired_any


func set_trajectory(pos: Vector2, vel: Vector2) -> void:
	trajectory_pos = pos
	trajectory_vel = vel
	has_trajectory = true


func _unhandled_input(event: InputEvent) -> void:
	if not is_local or _dead:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var key_event := event as InputEventKey
		if key_event.keycode >= KEY_1 and key_event.keycode <= KEY_9:
			select_inventory_slot(int(key_event.keycode - KEY_1))
		elif key_event.keycode == KEY_R:
			reload()
		elif key_event.keycode == KEY_E:
			use_item(inventory.selected_slot)
		elif key_event.keycode in [KEY_SHIFT, KEY_SPACE] or key_event.physical_keycode in [KEY_SHIFT, KEY_SPACE]:
			try_dash()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_select_next_weapon(-1)
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_select_next_weapon(1)
		elif mouse_event.button_index == MOUSE_BUTTON_RIGHT and not SettingsManager.mobile_controls_enabled():
			if get_viewport().gui_get_hovered_control() == null:
				use_item(inventory.selected_slot)


func select_inventory_slot(index: int) -> void:
	inventory.select_slot(index)
	current_weapon_slot = index
	_update_weapon_sprite()


## The Game scene this hero lives in. current_scene is it in the
## real game, but can lag in harnesses/scene swaps, so walk up
## the tree (Entities -> MapContainer -> Game) as a fallback.
func _game_node() -> Node:
	var scene_root: Node = get_tree().current_scene
	if scene_root != null and scene_root.has_method("spawn_pickup"):
		return scene_root
	var node: Node = get_parent()
	while node != null:
		if node.has_method("spawn_pickup"):
			return node
		node = node.get_parent()
	return scene_root


## Drag a slot out of the inventory bar to throw the whole stack
## onto the ground beside the hero (owner 2026-12-24: drag only,
## no drop button). Host/single authoritative; clients ask the
## host, which re-reads the slot, so a stale drag cannot dupe.
## The dropped item expires like all ground loot.
func drop_inventory_slot(slot_index: int,
		force: float = 280.0, pickup_delay: float = 0.8) -> bool:
	# Default pickup delay: the stack lands beside the hero, still
	# overlapping him -- without it the drop instantly re-collects
	# into the slot it just freed.
	if _dead or hp <= 0.0 or is_airborne:
		return false
	if NetworkManager.is_client:
		NetworkManager.send_action(
				{"type": "drop_item", "slot": slot_index})
		return true
	var item: Dictionary = inventory.get_slot(slot_index)
	var item_id: String = str(item.get("id", ""))
	var amount: int = int(item.get("amount", 0))
	if item_id.is_empty() or amount <= 0 or item_id == "coin":
		return false
	var game: Node = _game_node()
	if game == null or not game.has_method("spawn_pickup"):
		return false
	if is_armor_equipped(item_id):
		unequip_armor(armor_slot_of(item_id))
	if not inventory.remove_from_slot(slot_index, amount):
		return false
	if inventory.selected_slot == slot_index:
		_update_weapon_sprite()
	var direction: Vector2 = _get_aim_direction()
	if direction.length_squared() <= 0.001:
		direction = Vector2.RIGHT
	var drop_id: String = "Drop_%d_%d_%d" % [
		get_multiplayer_authority(), Time.get_ticks_msec(), slot_index]
	game.call("spawn_pickup", item_id, amount, global_position,
			direction.normalized() * force, drop_id, 0.0, pickup_delay)
	if not NetworkManager.is_single:
		spawn_dropped_pickup.rpc(item_id, global_position,
				direction.normalized(), force, amount, drop_id,
				pickup_delay)
	# The owner's inventory follows via network_inventory replication.
	if is_local:
		UISoundManager.play_ui_sound("click.wav")
	return true


func _select_next_weapon(step: int) -> void:
	var start: int = inventory.selected_slot if inventory.selected_slot >= 0 else 0
	for offset: int in range(1, inventory.max_slots + 1):
		var index: int = posmod(start + offset * step, inventory.max_slots)
		if _is_weapon_id(str(inventory.get_slot(index).get("id", ""))):
			select_inventory_slot(index)
			return


func _update_weapon_sprite() -> void:
	var item: Dictionary = inventory.get_selected()
	var item_id: String = str(item.get("id", ""))
	if not _is_weapon_id(item_id):
		current_weapon_slot = -1
		current_weapon = {}
		network_weapon_id = ""
		weapon_sprite.texture = null
		weapon_sprite.visible = false
		return
	var data: Dictionary = ItemDB.get_item(item_id).duplicate(true)
	data["id"] = item_id
	current_weapon_slot = inventory.selected_slot
	current_weapon = data
	network_weapon_id = item_id
	var sprite_path: String = str(data.get("sprite", ""))
	if sprite_path.is_empty():
		sprite_path = "res://sprites/weapons/%s.png" % item_id
	if ResourceLoader.exists(sprite_path):
		weapon_sprite.texture = load(sprite_path) as Texture2D
		# ROOTRING weapon art is larger/chunkier; scale to hero hands.
		weapon_sprite.scale = Vector2.ONE * 0.62
		weapon_sprite.visible = weapon_sprite.texture != null
	else:
		push_warning("Weapon sprite not found: %s" % sprite_path)
		weapon_sprite.texture = null
		weapon_sprite.visible = false


func shoot() -> void:
	if is_airborne or current_weapon.is_empty() or current_weapon_slot < 0 or _fire_timer > 0.0:
		return
	var weapon_id: String = str(current_weapon.get("id", ""))
	var loaded: int = int(magazine.get(weapon_id, 0))
	if loaded <= 0:
		UISoundManager.play_ui_sound("empty_click.wav")
		_fire_timer = 0.2
		return
	var direction: Vector2 = _get_aim_direction()
	if direction == Vector2.ZERO:
		return
	magazine[weapon_id] = loaded - 1
	_fire_timer = float(current_weapon.get("fire_rate", 0.25))
	var shake_strength: float = 3.5
	match weapon_id:
		"smg":
			shake_strength = 2.5
		"shotgun":
			shake_strength = 6.0
		"rifle":
			shake_strength = 4.5
	_trigger_camera_shake(shake_strength)
	_recoil_duration = 0.13 if weapon_id == "shotgun" else 0.09
	_recoil_strength = shake_strength * 1.6
	_recoil_timer = _recoil_duration
	var game: Node = get_tree().current_scene
	if NetworkManager.is_single:
		if game.has_method("spawn_local_bullet"):
			game.spawn_local_bullet(get_muzzle_position(direction), direction, current_weapon)
	elif NetworkManager.is_host:
		if game.has_method("request_shoot_for_player"):
			game.request_shoot_for_player(get_multiplayer_authority(), direction)
	else:
		NetworkManager.send_shoot(direction)
	UISoundManager.play_ui_sound("shoot_%s.wav" % weapon_id)


func _trigger_camera_shake(strength: float) -> void:
	if not is_local or strength <= 0.0:
		return
	_camera_shake_strength = maxf(_camera_shake_strength, strength)
	_camera_shake_remaining = CAMERA_SHAKE_DURATION


func _update_camera_shake(delta: float) -> void:
	if not is_local:
		return
	if _camera_shake_remaining <= 0.0:
		_camera_shake_strength = 0.0
		if camera.offset != _camera_base_offset:
			camera.offset = _camera_base_offset
		return
	_camera_shake_remaining = maxf(0.0, _camera_shake_remaining - delta)
	var fade: float = _camera_shake_remaining / CAMERA_SHAKE_DURATION
	var shake_offset: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(0.0, _camera_shake_strength * fade)
	camera.offset = _camera_base_offset + shake_offset


func get_muzzle_position(direction: Vector2) -> Vector2:
	return weapon_sprite.global_position + direction.normalized() * 20.0


func reload() -> void:
	var weapon_id: String = str(current_weapon.get("id", ""))
	if weapon_id.is_empty():
		var selected_item: Dictionary = inventory.get_selected()
		var selected_data: Dictionary = ItemDB.get_item(str(selected_item.get("id", "")))
		if str(selected_data.get("type", "")) == "ammo":
			weapon_id = str(selected_data.get("ammo_for", ""))
	if weapon_id.is_empty() or not _inventory_has_item(weapon_id):
		return
	if NetworkManager.is_client:
		NetworkManager.send_action({"type": "reload", "weapon_id": weapon_id})
		return
	_reload_weapon(weapon_id)


## Tutorial shooting lesson (owner 2026-12-24): when the tutorial
## asks the player to shoot and the magazine is empty, the game
## reloads FOR the player instead of leaving him wondering why
## nothing fires. Scoped to that lesson by the HUD caller -- manual
## reload everywhere else is untouched. An empty reserve cannot
## soft-lock the lesson: a magazine of tutorial ammo is granted
## first (directly into the gun if the inventory has no room).
func tutorial_auto_reload() -> bool:
	var weapon_id: String = str(current_weapon.get("id", ""))
	if weapon_id.is_empty() or _current_loaded_ammo() > 0:
		return false
	if reserve_ammo_for(weapon_id) <= 0:
		var magazine_size: int = maxi(1,
				int(current_weapon.get("magazine_size", 1)))
		if not inventory.add_item("ammo_%s" % weapon_id,
				magazine_size):
			magazine[weapon_id] = magazine_size
			_refresh_ammo_reserve()
			return true
	reload()
	return _current_loaded_ammo() > 0


func _inventory_has_item(item_id: String) -> bool:
	for index: int in range(inventory.max_slots):
		if str(inventory.get_slot(index).get("id", "")) == item_id:
			return true
	return false


func _reload_weapon(weapon_id: String) -> int:
	var weapon: Dictionary = ItemDB.get_item(weapon_id)
	if weapon.is_empty():
		return int(magazine.get(weapon_id, 0))
	var ammo_id: String = "ammo_%s" % weapon_id
	var magazine_size: int = int(weapon.get("magazine_size", 0))
	var loaded: int = int(magazine.get(weapon_id, 0))
	var needed: int = maxi(0, magazine_size - loaded)
	var available: int = _count_inventory_item(ammo_id)
	var to_load: int = mini(needed, available)
	if to_load <= 0:
		if is_local:
			UISoundManager.play_ui_sound("empty_click.wav")
		return loaded
	if inventory.remove_item(ammo_id, to_load):
		magazine[weapon_id] = loaded + to_load
		_refresh_ammo_reserve()
	return int(magazine.get(weapon_id, loaded))


func use_item(slot_index: int, action_direction: Vector2 = Vector2.ZERO) -> void:
	var aim_direction: Vector2 = _get_aim_direction()
	if action_direction.is_finite() and action_direction.length_squared() > 0.001:
		aim_direction = action_direction.normalized()
	if NetworkManager.is_client:
		NetworkManager.send_action({"type": "use_item", "slot": slot_index, "direction": [aim_direction.x, aim_direction.y]})
		return
	var item: Dictionary = inventory.get_slot(slot_index)
	var item_id: String = str(item.get("id", ""))
	if item.is_empty():
		return
	var data: Dictionary = ItemDB.get_item(item_id)
	var use_action: String = str(data.get("use_action", ""))
	if item_id == "medkit" or use_action == "heal" or str(data.get("type", "")) == "healing":
		if float(health.get("current_health")) >= float(health.get("max_health")):
			return
		health.call("heal", float(data.get("heal", 50.0)))
		inventory.remove_item(item_id, 1)
		UISoundManager.play_ui_sound("heal.wav")
	elif _is_armor_id(item_id):
		toggle_armor(slot_index)
	elif _is_weapon_id(item_id):
		select_inventory_slot(slot_index)
	elif str(data.get("type", "")) == "ammo":
		if _inventory_has_item(str(data.get("ammo_for", ""))):
			reload()
		return
	elif str(data.get("type", "")) == "currency":
		var coin_amount: int = int(item.get("amount", 0))
		var collected: int = daily_coin_amount(coin_amount)
		coins += collected
		_perk_coin_collected(collected)
		inventory.remove_item(item_id, coin_amount)
		return
	elif use_action == "throw" or str(data.get("type", "")) == "throwable":
		var game: Node = get_tree().current_scene
		if item_id == "tar_bomb" and game != null and game.has_method("throw_resin_bomb"):
			game.call("throw_resin_bomb", self, aim_direction, slot_index)
		elif item_id == "noise_lure" and game != null and game.has_method("throw_noise_lure"):
			game.call("throw_noise_lure", self, aim_direction, slot_index)
		elif game != null and game.has_method("throw_inventory_item"):
			game.call("throw_inventory_item", self, item_id, slot_index, aim_direction)
		else:
			push_warning("No handler configured for throwable item '%s'" % item_id)
	elif use_action == "place":
		if item_id == "pulse_beacon":
			_use_pulse_beacon(slot_index)
		else:
			var game: Node = get_tree().current_scene
			if game != null and game.has_method("place_inventory_item"):
				game.call("place_inventory_item", self, item_id, slot_index, aim_direction)
			else:
				push_warning("No placement handler configured for item '%s'" % item_id)
	else:
		var game: Node = get_tree().current_scene
		if game != null and game.has_method("use_inventory_item"):
			game.call("use_inventory_item", self, item_id, slot_index, aim_direction)
		else:
			push_warning("No use action configured for item '%s'" % item_id)


func collect_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or ItemDB.get_item(item_id).is_empty():
		return false
	if item_id == "coin":
		amount = daily_coin_amount(amount)
		coins += amount
		_perk_coin_collected(amount)
		return true
	if _is_armor_id(item_id):
		# A second copy of the same piece is dead loot: leave it on
		# the ground for a teammate instead of eating a slot.
		if _inventory_has_item(item_id):
			return false
		if not inventory.add_item(item_id, 1):
			return false
		# Wear it right away when the slot is bare or this piece is
		# stronger; swapping/unequipping stays in the inventory.
		var slot_name: String = armor_slot_of(item_id)
		var worn_id: String = str(equipped_armor.get(slot_name, ""))
		if worn_id.is_empty() \
				or armor_defense_of(item_id) > armor_defense_of(worn_id):
			equip_armor(item_id)
		return true
	if _is_weapon_id(item_id) and _inventory_has_item(item_id):
		# Duplicate weapon: convert it into a bundle of its ammo
		# instead of leaving un-pickable dead loot on the ground.
		var ammo_id: String = "ammo_%s" % item_id
		var bundle: int = maxi(1, int(ItemDB.get_item(ammo_id).get("bundle", 1)))
		return inventory.add_item(ammo_id, bundle)
	if item_id == "medkit":
		last_medkit_swap = {}
		if inventory.add_item(item_id, amount):
			return true
		# Full inventory: only during the medkit lesson step does
		# the game swap the least-needed item onto the ground for
		# the medkit instead of the pickup silently failing
		# (owner playtest 2026-12-24).
		return _collect_medkit_full_inventory(amount)
	return inventory.add_item(item_id, amount)


## Is the tutorial lesson right now telling THIS hero to pick up
## a medkit? The lesson lives in the local HUD, so only the local
## hero can qualify -- a remote client's inventory is never
## touched by the host, and online/normal matches have no such
## lesson step at all.
func _hud_node() -> Node:
	var scene_root: Node = get_tree().current_scene
	var hud: Node = scene_root.get_node_or_null("HUD") \
			if scene_root != null else null
	if hud == null:
		# current_scene can lag behind the real game scene
		# (harnesses, scene swaps); the HUD registers itself.
		hud = get_tree().get_first_node_in_group("hud")
	return hud


func _medkit_pickup_lesson_active() -> bool:
	if not is_local:
		return false
	var hud: Node = _hud_node()
	return hud != null and hud.has_method(
			"medkit_pickup_lesson_active") \
			and bool(hud.call("medkit_pickup_lesson_active"))


## Full-inventory medkit swap, medkit-lesson step only (see above;
## clients ask the host through the normal pickup request, so the
## drop can never duplicate). The thrown item lands beside the
## hero with a short pickup delay and can be taken back after the
## medkit is used.
func _collect_medkit_full_inventory(amount: int) -> bool:
	if NetworkManager.is_client or _dead or hp <= 0.0 or is_airborne:
		return false
	if not _medkit_pickup_lesson_active():
		return false
	var current_hp: float = hp
	var full_hp: float = max_hp
	if is_instance_valid(health):
		current_hp = float(health.get("current_health"))
		full_hp = float(health.get("max_health"))
	if full_hp <= 0.0 or current_hp > full_hp * MEDKIT_SWAP_HP_RATIO:
		return false
	var medkit_data: Dictionary = ItemDB.get_item("medkit")
	if amount > maxi(1, int(medkit_data.get("max_stack", 1))):
		return false
	var candidate: int = medkit_swap_candidate_slot()
	if candidate < 0:
		return false
	var dropped: Dictionary = inventory.get_slot(candidate)
	var dropped_id: String = str(dropped.get("id", ""))
	var dropped_amount: int = int(dropped.get("amount", 0))
	if dropped_id.is_empty() or dropped_amount <= 0:
		return false
	# Throw the least-needed stack out first (it stays on the
	# ground, never deleted), then the medkit takes the freed slot.
	if not drop_inventory_slot(candidate, MEDKIT_SWAP_DROP_FORCE,
			MEDKIT_SWAP_PICKUP_DELAY):
		return false
	if not inventory.add_item("medkit", amount):
		# Cannot happen (a slot just freed and amount fits a stack),
		# but never lose the medkit silently if data changes.
		push_warning("Medkit swap: add failed after dropping %s"
				% dropped_id)
		return false
	var medkit_slot: int = candidate
	if str(inventory.get_slot(medkit_slot).get("id", "")) != "medkit":
		medkit_slot = -1
		for index: int in range(inventory.max_slots):
			if str(inventory.get_slot(index).get("id", "")) == "medkit":
				medkit_slot = index
				break
	if medkit_slot >= 0:
		select_inventory_slot(medkit_slot)
	last_medkit_swap = {
		"dropped_id": dropped_id,
		"dropped_amount": dropped_amount,
		"medkit_slot": medkit_slot,
	}
	if is_local:
		var hud: Node = _hud_node()
		if hud != null and hud.has_method("show_medkit_swap"):
			hud.call("show_medkit_swap", dropped_id)
	return true


## Which slot the game throws out for a medkit, least-needed first:
## 0 ammo for a weapon the hero does not own ("100% useless"),
## 1 weaker armor piece while a stronger one of that slot is worn,
## 2 least valuable consumable/placeable stack,
## 3 ammo for an owned weapon (non-selected gun, smallest pile),
## 4 unequipped armor, 5 weakest spare weapon.
## Never: the selected slot, the gun in hand, worn armor, medkits,
## coins, or the only/last weapon. -1 when nothing may go.
func medkit_swap_candidate_slot() -> int:
	var owned: Dictionary = {}
	var weapon_count: int = 0
	for slot: Dictionary in inventory.slots:
		var owned_id: String = str(slot.get("id", ""))
		if not owned_id.is_empty():
			owned[owned_id] = true
		if _is_weapon_id(owned_id):
			weapon_count += 1
	var selected_id: String = str(
			inventory.get_selected().get("id", ""))
	var consumable_value: Dictionary = {
		"noise_lure": 15.0, "tar_bomb": 80.0,
		"pulse_beacon": 90.0, "sentry_tower": 120.0}
	var weapon_value: Dictionary = {
		"pistol": 10.0, "smg": 20.0, "shotgun": 30.0, "rifle": 40.0}
	var best_slot: int = -1
	var best_tier: int = 99
	var best_score: float = INF
	for index: int in range(inventory.max_slots):
		if index == inventory.selected_slot \
				or index == current_weapon_slot:
			continue
		var slot: Dictionary = inventory.get_slot(index)
		var item_id: String = str(slot.get("id", ""))
		var amount: int = int(slot.get("amount", 0))
		if item_id.is_empty() or amount <= 0 \
				or item_id in ["medkit", "coin"]:
			continue
		if is_armor_equipped(item_id):
			continue
		var data: Dictionary = ItemDB.get_item(item_id)
		var type_name: String = str(data.get("type", ""))
		var tier: int = -1
		var score: float = 0.0
		if type_name == "ammo":
			var ammo_for: String = str(data.get("ammo_for", ""))
			var bundle: float = maxf(1.0,
					float(data.get("bundle", 1)))
			score = float(amount) / bundle
			if owned.has(ammo_for):
				tier = 3
				if ammo_for == selected_id:
					score += 100.0
			else:
				tier = 0
		elif _is_armor_id(item_id):
			var worn_id: String = str(equipped_armor.get(
					armor_slot_of(item_id), ""))
			score = armor_defense_of(item_id)
			if not worn_id.is_empty() and worn_id != item_id \
					and armor_defense_of(worn_id) >= score:
				tier = 1
			else:
				tier = 4
		elif _is_weapon_id(item_id):
			if weapon_count <= 1:
				continue
			tier = 5
			score = float(weapon_value.get(item_id, 50.0))
		else:
			# Consumable / throwable / placeable / anything else
			# usable: the cheapest stack goes first.
			tier = 2
			score = float(consumable_value.get(item_id, 50.0)) \
					* float(amount)
		if tier < best_tier or (tier == best_tier
				and score < best_score):
			best_slot = index
			best_tier = tier
			best_score = score
	return best_slot


func get_selected_action_info() -> Dictionary:
	if _dead or hp <= 0.0:
		return {"action": "none", "icon": "use", "label": tr("Not available"), "enabled": false}
	var item: Dictionary = inventory.get_selected()
	if item.is_empty():
		return {"action": "melee", "icon": "melee", "label": tr("MELEE"), "enabled": _melee_timer <= 0.0}
	var item_id: String = str(item.get("id", ""))
	var data: Dictionary = ItemDB.get_item(item_id)
	if _is_armor_id(item_id):
		var worn: bool = is_armor_equipped(item_id)
		return {"action": "use", "icon": "generic",
				"label": tr("UNEQUIP") if worn else tr("EQUIP"),
				"enabled": true}
	if _is_weapon_id(item_id):
		var loaded: int = int(magazine.get(item_id, 0))
		if loaded > 0:
			return {"action": "shoot", "icon": "shoot", "label": tr("FIRE"), "enabled": _fire_timer <= 0.0}
		# Empty magazine: the button swings the gun itself.
		return {"action": "melee", "icon": "melee", "label": tr("WEAPON HIT"), "enabled": _melee_timer <= 0.0}
	if str(data.get("type", "")) == "ammo":
		var ammo_for: String = str(data.get("ammo_for", ""))
		var ammo_weapon: Dictionary = ItemDB.get_item(ammo_for)
		var has_matching_weapon: bool = _inventory_has_item(ammo_for)
		var loaded_for_ammo: int = int(magazine.get(ammo_for, 0))
		var can_reload: bool = has_matching_weapon and not ammo_weapon.is_empty()
		var has_room: bool = can_reload and loaded_for_ammo < int(ammo_weapon.get("magazine_size", 0))
		return {"action": "reload", "icon": "reload", "label": tr("RELOAD") if can_reload else tr("NO WEAPON"), "enabled": has_room and int(item.get("amount", 0)) > 0}
	if str(data.get("type", "")) == "currency":
		return {"action": "use", "icon": "generic", "label": tr("COLLECT COINS"), "enabled": int(item.get("amount", 0)) > 0}
	if item_id == "medkit" or str(data.get("use_action", "")) == "heal" or str(data.get("type", "")) == "healing":
		var needs_heal: bool = float(health.get("current_health")) < float(health.get("max_health"))
		return {"action": "use", "icon": "heal", "label": tr("HEAL"), "enabled": needs_heal and int(item.get("amount", 0)) > 0}
	if item_id in ["tar_bomb", "noise_lure"] or str(data.get("use_action", "")) == "throw" or str(data.get("type", "")) == "throwable":
		return {"action": "use", "icon": "throw", "label": tr("THROW"), "enabled": int(item.get("amount", 0)) > 0}
	if item_id == "pulse_beacon" or str(data.get("use_action", "")) == "place" or str(data.get("type", "")) == "placeable":
		return {"action": "use", "icon": "place", "label": tr("PLACE"), "enabled": int(item.get("amount", 0)) > 0}
	if str(data.get("type", "")) == "ammo":
		return {"action": "none", "icon": "use", "label": tr("NO ACTION"), "enabled": false}
	var action_icon: String = str(data.get("action_icon", "use"))
	return {"action": "use", "icon": action_icon, "label": tr("USE"), "enabled": int(item.get("amount", 0)) > 0}


func perform_selected_action() -> void:
	var action_info: Dictionary = get_selected_action_info()
	if not bool(action_info.get("enabled", false)):
		return
	match str(action_info.get("action", "none")):
		"shoot":
			shoot()
		"melee":
			melee_attack()
		"reload":
			reload()
		"use":
			use_item(inventory.selected_slot)


func _mouse_shoot_input_allowed() -> bool:
	if SettingsManager.mobile_controls_enabled():
		return false
	var joystick := get_tree().get_first_node_in_group("virtual_joystick") as ScreenJoystick
	if joystick != null and joystick.visible and joystick.is_input_active():
		return false
	var hovered: Control = get_viewport().gui_get_hovered_control()
	# Input.is_action_just_pressed() is polled from _process, so GUI event
	# handling alone does not stop a click on an inventory Panel from punching.
	# Any GUI control under the pointer owns that click; world attacks only fire
	# when the pointer is over the playfield.
	return hovered == null


func _use_pulse_beacon(slot_index: int) -> void:
	# Clients request use_item; only the host (or solo game) emits and consumes.
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	if _dead or hp <= 0.0:
		return
	var item: Dictionary = inventory.get_slot(slot_index)
	if str(item.get("id", "")) != "pulse_beacon" or int(item.get("amount", 0)) <= 0:
		return
	var game: Node = get_tree().current_scene
	if game == null:
		return
	var beacon_scene: PackedScene = load("res://scenes/objects/PulseBeacon.tscn") as PackedScene
	var beacon: PulseBeacon = beacon_scene.instantiate() as PulseBeacon
	var data: Dictionary = ItemDB.get_item("pulse_beacon")
	beacon.detection_radius = float(data.get("detection_radius", 280.0))
	beacon.detection_duration = float(data.get("detection_duration", 4.0))
	beacon.stun_duration = float(data.get("stun_duration", 1.8))
	var container: Node = game.get_node_or_null("MapContainer/Entities")
	if container == null:
		container = game
	container.add_child(beacon, true)
	# emit_pulse positions itself at the player and sends private detection RPCs.
	if not beacon.emit_pulse(self):
		beacon.queue_free()
		return
	if not inventory.remove_item("pulse_beacon", 1):
		beacon.queue_free()
		return
	if NetworkManager.is_host and game.has_method("sync_pulse_beacon_visual"):
		game.rpc("sync_pulse_beacon_visual", beacon.global_position, beacon.detection_radius, 0.8)



func add_resin_slow(source_id: int, multiplier: float) -> void:
	_resin_slows[source_id] = clampf(multiplier, 0.1, 1.0)


func remove_resin_slow(source_id: int) -> void:
	_resin_slows.erase(source_id)


func _resin_speed_multiplier() -> float:
	if _resin_slows.is_empty():
		return 1.0
	var multiplier: float = 1.0
	for value: Variant in _resin_slows.values():
		multiplier = minf(multiplier, float(value))
	return multiplier


## While a throwable is selected, show where it will land: the game
## computes the landing with the throw's own math, so the preview
## ring is the blast ring. Hidden for every other selection.
func _update_throw_preview() -> void:
	if _throw_preview == null:
		return
	var item: Dictionary = inventory.get_selected()
	var item_id: String = str(item.get("id", ""))
	if _dead or is_airborne or hp <= 0.0 \
			or item_id not in ["tar_bomb", "noise_lure"] \
			or int(item.get("amount", 0)) <= 0:
		_throw_preview.call("hide_preview")
		return
	var game: Node = get_tree().current_scene
	if game == null or not game.has_method("throw_preview_for"):
		# Harness/test scenes wrap the game node; walk up to find it.
		game = get_parent()
		while game != null and not game.has_method("throw_preview_for"):
			game = game.get_parent()
	if game == null:
		_throw_preview.call("hide_preview")
		return
	var preview: Dictionary = game.call("throw_preview_for", self,
			item_id, _get_aim_direction())
	if preview.is_empty():
		_throw_preview.call("hide_preview")
		return
	_throw_preview.call("show_preview", global_position,
			preview["landing"], float(preview["radius"]))


func _get_aim_direction() -> Vector2:
	var direction: Vector2 = _get_aim_world_position() - global_position
	if direction.length_squared() <= 0.001:
		return Vector2.RIGHT
	return direction.normalized()


func _get_aim_world_position() -> Vector2:
	# Touch devices can move the emulated mouse along with the left joystick.
	# Never use that cursor for aiming in mobile-control mode; aim is changed
	# only by a separate touch accepted in the right-hand aiming area.
	if SettingsManager.mobile_controls_enabled():
		return global_position + _mobile_aim_direction
	return get_global_mouse_position()


func _on_aim_position_changed(screen_position: Vector2) -> void:
	var world_position: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * screen_position
	# Aim assist: a tap near an enemy snaps the shot onto that enemy, so
	# tapping a zombie reliably hits it instead of the ground beside it.
	_aim_lock_target = _aim_assist_enemy(world_position)
	if _aim_lock_target != null:
		world_position = _aim_lock_target.global_position
	var direction: Vector2 = world_position - global_position
	if direction.length_squared() > 0.001:
		_mobile_aim_direction = direction.normalized()
	# Show exactly where shots will go: cyan ring on the tapped point,
	# orange brackets when locked onto an enemy.
	if _aim_marker != null and not _dead and not is_airborne:
		_aim_marker.call("show_at", world_position, _aim_lock_target != null)


func _aim_assist_target(world_position: Vector2) -> Vector2:
	var enemy: Node2D = _aim_assist_enemy(world_position)
	return enemy.global_position if enemy != null else Vector2.ZERO


func _aim_assist_enemy(world_position: Vector2) -> Node2D:
	var best: Node2D = null
	var best_distance: float = 90.0
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if not node is Node2D:
			continue
		var enemy := node as Node2D
		if enemy.get("dead") == true:
			continue
		var distance: float = enemy.global_position.distance_to(world_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## While the aiming finger is held on a locked enemy, shots and the
## marker track it as it moves; a dead/freed target drops the lock back
## to a plain ground-point ring instead of aiming at a corpse.
func _update_aim_lock() -> void:
	if _dead or is_airborne:
		_aim_lock_target = null
		if _aim_marker != null:
			_aim_marker.call("hide_now")
		return
	if not _tap_fire_held or _aim_lock_target == null:
		return
	if not is_instance_valid(_aim_lock_target) or _aim_lock_target.get("dead") == true:
		_aim_lock_target = null
		if _aim_marker != null and _aim_marker.call("is_showing"):
			_aim_marker.call("show_at", _aim_marker.global_position, false)
		return
	var direction: Vector2 = _aim_lock_target.global_position - global_position
	if direction.length_squared() > 0.001:
		_mobile_aim_direction = direction.normalized()
	if _aim_marker != null:
		_aim_marker.call("show_at", _aim_lock_target.global_position, true)


func _on_aim_fire_changed(held: bool, screen_position: Vector2) -> void:
	_tap_fire_held = held
	if not held:
		_aim_lock_target = null
		if _aim_marker != null:
			_aim_marker.call("release")
	if held:
		_on_aim_position_changed(screen_position)
		if not _dead:
			_try_tap_attack()


func _try_tap_attack() -> void:
	if current_weapon.is_empty() or _current_loaded_ammo() <= 0:
		melee_attack()
	elif _fire_timer <= 0.0:
		shoot()


func _current_loaded_ammo() -> int:
	if current_weapon.is_empty():
		return 0
	var weapon_id: String = str(current_weapon.get("id", ""))
	return int(magazine.get(weapon_id, 0))


## The gun in hand right now, local or replicated. Empty = fists.
func equipped_weapon_id() -> String:
	var weapon_id: String = str(current_weapon.get("id", ""))
	if weapon_id.is_empty():
		weapon_id = network_weapon_id
	return weapon_id if weapon_id in WEAPON_IDS else ""


## --- Supply economy -------------------------------------------------
## Field packs (ItemDB "field_pack") are the normalized ammo unit for
## zombie drops, wave supply and the field shop: each pack is worth
## roughly the same damage, so supply choices compare packs, not raw
## rounds (a shotgun shell is not a pistol round).

func owned_weapon_ids() -> Array[String]:
	var owned: Array[String] = []
	for weapon_id: String in WEAPON_IDS:
		if _inventory_has_item(weapon_id):
			owned.append(weapon_id)
	return owned


func item_count(item_id: String) -> int:
	return _count_inventory_item(item_id)


func reserve_ammo_for(weapon_id: String) -> int:
	return _count_inventory_item("ammo_%s" % weapon_id)


func total_ammo_for(weapon_id: String) -> int:
	return int(magazine.get(weapon_id, 0)) + reserve_ammo_for(weapon_id)


static func field_ammo_pack(weapon_id: String) -> int:
	var ammo_data: Dictionary = ItemDB.get_item("ammo_%s" % weapon_id)
	return maxi(1, int(ammo_data.get("field_pack",
			ammo_data.get("bundle", 1))))


## Weapon most in need of a field pack: fewest packs of total ammo
## (magazine + reserve). The equipped gun wins when it is nearly
## empty, so a drop mid-fight feeds the gun in hand, not a spare.
func scarcest_weapon_id() -> String:
	var owned: Array[String] = owned_weapon_ids()
	if owned.is_empty():
		return ""
	var equipped: String = equipped_weapon_id()
	if equipped in owned \
			and total_ammo_for(equipped) <= field_ammo_pack(equipped):
		return equipped
	var best_id: String = owned[0]
	var best_packs: float = INF
	for weapon_id: String in owned:
		var packs: float = float(total_ammo_for(weapon_id)) \
				/ float(field_ammo_pack(weapon_id))
		if packs < best_packs - 0.001 \
				or (is_equal_approx(packs, best_packs)
						and weapon_id == equipped):
			best_packs = packs
			best_id = weapon_id
	return best_id


func melee_stats() -> Dictionary:
	var weapon_id: String = equipped_weapon_id()
	if weapon_id.is_empty():
		return FIST_MELEE_STATS
	return WEAPON_MELEE_STATS[weapon_id]


func melee_damage() -> float:
	return float(melee_stats().get("damage", 15.0)) * damage_multiplier


func melee_knockback() -> float:
	return float(melee_stats().get("knockback", 300.0))


func melee_cooldown() -> float:
	return float(melee_stats().get("cooldown", 0.42))


## Seconds from button press to the hit landing (the windup).
func melee_strike_delay() -> float:
	return float(melee_stats().get("swing", 0.3)) * MELEE_WINDUP_FRACTION


func melee_attack() -> void:
	if _dead or is_airborne or _melee_timer > 0.0:
		return
	var direction: Vector2 = _get_aim_direction()
	_melee_timer = melee_cooldown()
	# The click teaches "magazine empty" a beat before the swing lands.
	if is_local and not equipped_weapon_id().is_empty() and _current_loaded_ammo() <= 0:
		UISoundManager.play_ui_sound("empty_click.wav")
	var effect_position: Vector2 = global_position + direction * 55.0
	play_melee_effect(direction, effect_position)
	if NetworkManager.is_client:
		NetworkManager.send_action({"type": "melee_attack", "dir": [direction.x, direction.y]})
		return
	if NetworkManager.is_host:
		var game: Node = get_tree().current_scene
		if game != null and game.has_method("sync_melee_swing"):
			game.rpc("sync_melee_swing", get_multiplayer_authority(), direction, effect_position)
	schedule_melee_hit(direction)


## Authoritative (single/host): the hit lands at the strike moment and
## re-scans then, so a zombie stepping into the arc gets hit and one
## that dodged out during the windup does not.
func schedule_melee_hit(direction: Vector2) -> void:
	_pending_melee_direction = direction.normalized()
	_pending_melee_damage = melee_damage()
	_pending_melee_knockback = melee_knockback()
	_pending_melee_timer = melee_strike_delay()


func _update_pending_melee(delta: float) -> void:
	if _pending_melee_timer < 0.0:
		return
	if _dead or is_airborne:
		_pending_melee_timer = -1.0
		return
	_pending_melee_timer -= delta
	if _pending_melee_timer > 0.0:
		return
	_pending_melee_timer = -1.0
	var target: Node2D = get_melee_raycast_target(_pending_melee_direction)
	if target == null:
		return
	if target is GamePlayer:
		(target as GamePlayer).take_contact_damage(
			_pending_melee_damage, global_position, _pending_melee_knockback)
	else:
		target.call("take_damage",
			_pending_melee_damage, global_position, _pending_melee_knockback)
	# A landed weapon hit thuds: small shake for the swinger only.
	if is_local and not _swing_weapon_id.is_empty():
		_trigger_camera_shake(2.2 if _swing_weapon_id in ["pistol", "smg"] else 3.6)


## Swing curve: angle offset from the aim direction at swing progress
## t (0..1). Windup pulls the gun back over the shoulder, the strike
## accelerates through the aim line, recovery eases back to aim.
## Alternating side makes consecutive swings forehand/backhand.
static func weapon_swing_offset(t: float, arc: float, side: float) -> float:
	var back: float = -side * arc * 0.62
	var through: float = side * arc * 0.38
	if t < MELEE_WINDUP_FRACTION:
		var k: float = t / MELEE_WINDUP_FRACTION
		return lerpf(0.0, back, 1.0 - pow(1.0 - k, 2.0))
	if t < MELEE_STRIKE_END_FRACTION:
		var k: float = (t - MELEE_WINDUP_FRACTION) \
			/ (MELEE_STRIKE_END_FRACTION - MELEE_WINDUP_FRACTION)
		return lerpf(back, through, k * k)
	var k: float = (t - MELEE_STRIKE_END_FRACTION) \
		/ (1.0 - MELEE_STRIKE_END_FRACTION)
	return lerpf(through, 0.0, 1.0 - pow(1.0 - k, 2.0))


## How far the gun sprite sits from the hero centre at progress t:
## tucked in on the windup, thrown out to full reach on the strike.
static func weapon_swing_reach(t: float, reach: float) -> float:
	if t < MELEE_WINDUP_FRACTION:
		var k: float = t / MELEE_WINDUP_FRACTION
		return lerpf(20.0, 13.0, k)
	if t < MELEE_STRIKE_END_FRACTION:
		var k: float = (t - MELEE_WINDUP_FRACTION) \
			/ (MELEE_STRIKE_END_FRACTION - MELEE_WINDUP_FRACTION)
		# Extension leads the rotation (ease-out) while the angle
		# accelerates (ease-in): a whip, fully extended as it crosses
		# the aim line instead of only at the end of the arc.
		return lerpf(13.0, reach, 1.0 - pow(1.0 - k, 2.0))
	var k: float = (t - MELEE_STRIKE_END_FRACTION) \
		/ (1.0 - MELEE_STRIKE_END_FRACTION)
	return lerpf(reach, 20.0, 1.0 - pow(1.0 - k, 2.0))


func play_melee_effect(direction: Vector2, _impact_position: Vector2 = Vector2.ZERO) -> void:
	if direction.length_squared() <= 0.001:
		return
	var normalized_direction: Vector2 = direction.normalized()
	var stats: Dictionary = melee_stats()
	_swing_weapon_id = equipped_weapon_id()
	_swing_duration = float(stats.get("swing", 0.3))
	_swing_timer = _swing_duration
	_swing_aim_angle = normalized_direction.angle() - global_rotation
	_swing_arc = float(stats.get("arc", 2.0))
	_swing_reach = float(stats.get("reach", 34.0))
	_swing_side = _next_swing_side
	_swing_ghosts_spawned = 0
	_next_swing_side = -_next_swing_side
	# The slash arc + whoosh start with the strike, not the windup, so
	# they track the gun instead of leading it.
	if _melee_swing_tween != null and _melee_swing_tween.is_running():
		_melee_swing_tween.kill()
	melee_sprite.visible = false
	_melee_swing_tween = create_tween()
	_melee_swing_tween.tween_interval(_swing_duration * MELEE_WINDUP_FRACTION)
	_melee_swing_tween.tween_callback(
		_start_melee_slash.bind(normalized_direction, _swing_side))


func _start_melee_slash(normalized_direction: Vector2, side: float) -> void:
	if _dead:
		return
	var local_angle: float = normalized_direction.angle() - global_rotation
	# Keep the pivot at the character's center and sweep the sprite
	# through the same arc and direction as the gun.
	melee_pivot.position = Vector2.ZERO
	melee_pivot.rotation = local_angle - side * MELEE_SWEEP_HALF_ANGLE
	melee_sprite.position = Vector2(52.0, -10.0)
	var slash_scale: float = 0.40 if _swing_weapon_id.is_empty() \
		else (0.46 if _swing_weapon_id in ["pistol", "smg"] else 0.56)
	melee_sprite.scale = Vector2(slash_scale, slash_scale)
	melee_sprite.rotation = 0.0
	# Warm tint for a gun butt/stock, plain white for fists.
	melee_sprite.modulate = Color.WHITE if _swing_weapon_id.is_empty() \
		else Color(0.925, 0.804, 0.596, 0.95)
	melee_sprite.visible = true
	melee_sprite.play("slash")
	if _melee_swing_tween != null and _melee_swing_tween.is_running():
		_melee_swing_tween.kill()
	_melee_swing_tween = create_tween()
	_melee_swing_tween.set_trans(Tween.TRANS_QUAD)
	_melee_swing_tween.set_ease(Tween.EASE_OUT)
	_melee_swing_tween.tween_property(
		melee_pivot,
		"rotation",
		local_angle + side * MELEE_SWEEP_HALF_ANGLE,
		MELEE_SWEEP_DURATION
	)
	_play_swing_sound()


func _play_swing_sound() -> void:
	# Global (non-positional) SFX pool: only whoosh for swings the
	# local player can actually see happening near them.
	if not is_local:
		var local_player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if local_player == null \
				or global_position.distance_to(local_player.global_position) > 750.0:
			return
	UISoundManager.play_ui_sound(
		"weapon_swing.wav" if not _swing_weapon_id.is_empty() else "dash.wav")


func _spawn_swing_ghost() -> void:
	var parent: Node = get_parent()
	if parent == null or weapon_sprite.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = weapon_sprite.texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_v = weapon_sprite.flip_v
	ghost.global_position = weapon_sprite.global_position
	ghost.global_rotation = weapon_sprite.global_rotation
	ghost.scale = weapon_sprite.scale
	ghost.z_index = 2
	ghost.modulate = Color(0.929, 0.816, 0.62, 0.45)
	parent.add_child(ghost)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.20)
	tween.tween_callback(ghost.queue_free)


## Drives the gun (and a body lean/lunge) through the swing. Runs after
## the aim rotation is set in _process, for local and remote heroes.
func _update_weapon_swing(delta: float) -> void:
	if _swing_timer <= 0.0:
		return
	_swing_timer = maxf(0.0, _swing_timer - delta)
	var t: float = 1.0 - _swing_timer / maxf(_swing_duration, 0.001)
	var punch: float = sin(clampf(t, 0.0, 1.0) * PI)
	# Body twists and lunges into the hit, then settles. The body
	# animation reset position/rotation earlier this frame, so these
	# offsets layer cleanly on top of walk/idle.
	body_sprite.rotation += _swing_side * punch * 0.16
	body_sprite.position += Vector2.from_angle(_swing_aim_angle) * punch * 7.0
	if not _swing_weapon_id.is_empty() and weapon_sprite.visible:
		weapon_pivot.rotation = _swing_aim_angle \
			+ weapon_swing_offset(t, _swing_arc, _swing_side)
		weapon_sprite.position.x = weapon_swing_reach(t, _swing_reach)
		# Big scale punch: the long-gun art is thin, and the swing
		# must read at phone size, so the gun grows through the arc.
		var gun_scale: float = 1.0 + punch * 0.55
		weapon_sprite.scale = Vector2(gun_scale, gun_scale)
		# Two fading gun ghosts trail the arc (motion smear).
		var ghost_stage: int = 0
		if t > 0.52:
			ghost_stage = 2
		elif t > 0.40:
			ghost_stage = 1
		while _swing_ghosts_spawned < ghost_stage:
			_swing_ghosts_spawned += 1
			_spawn_swing_ghost()
	if _swing_timer <= 0.0:
		weapon_sprite.position.x = 20.0
		weapon_sprite.scale = Vector2.ONE
		_swing_weapon_id = ""


func _setup_melee_animation() -> void:
	var slash_sheet: Texture2D = load("res://sprites/effects/melee_slash_sheet.png") as Texture2D
	if slash_sheet == null or slash_sheet.get_width() % 6 != 0:
		push_warning("Could not load the six-frame melee sprite")
		return
	var frames: SpriteFrames = SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("slash")
	frames.set_animation_speed("slash", 28.0)
	frames.set_animation_loop("slash", false)
	var frame_width: int = slash_sheet.get_width() / 6
	for frame_index: int in range(6):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = slash_sheet
		atlas.region = Rect2(frame_index * frame_width, 0, frame_width, slash_sheet.get_height())
		frames.add_frame("slash", atlas)
	melee_sprite.sprite_frames = frames
	melee_sprite.animation = "slash"
	melee_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _on_melee_animation_finished() -> void:
	melee_sprite.visible = false
	melee_pivot.position = Vector2.ZERO
	melee_pivot.rotation = 0.0
	melee_sprite.position = Vector2.ZERO


func get_melee_raycast_target(direction: Vector2) -> Node2D:
	if direction.length_squared() <= 0.001:
		return null
	var normalized_direction: Vector2 = direction.normalized()
	var best_target: Node2D = null
	var best_distance: float = MELEE_RANGE + 1.0
	var targets: Array[Node] = []
	targets.append_array(get_tree().get_nodes_in_group("enemy"))
	targets.append_array(get_tree().get_nodes_in_group("player"))
	for candidate: Node in targets:
		if candidate == self or not candidate is Node2D or not candidate.has_method("take_damage"):
			continue
		var target: Node2D = candidate as Node2D
		if target is GamePlayer:
			var target_player: GamePlayer = target as GamePlayer
			if target_player._dead or target_player.hp <= 0.0:
				continue
		elif target is GameZombie:
			var target_zombie: GameZombie = target as GameZombie
			if target_zombie.dead or target_zombie.hp <= 0.0:
				continue
		var offset: Vector2 = target.global_position - global_position
		var distance: float = offset.length()
		if distance <= 0.001 or distance > MELEE_RANGE + 20.0:
			continue
		if normalized_direction.dot(offset / distance) < cos(MELEE_HALF_ANGLE):
			continue

		# Use a broad frontal hit cone, but keep walls opaque so the wider hit
		# detection cannot punch through map geometry.
		var wall_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			global_position, target.global_position, WORLD_COLLISION_MASK, [get_rid()]
		)
		wall_query.collide_with_bodies = true
		wall_query.collide_with_areas = false
		if not get_world_2d().direct_space_state.intersect_ray(wall_query).is_empty():
			continue
		if distance < best_distance:
			best_distance = distance
			best_target = target
	return best_target


func take_damage(amount: float, source_pos: Vector2 = Vector2.ZERO, knockback_force: float = 0.0) -> bool:
	if NetworkManager.is_client or _dead or hp <= 0.0 or is_airborne or _invuln_timer > 0.0 or amount <= 0.0:
		return false
	var previous_hp: float = hp
	_invuln_timer = 0.1
	_hurt_flash_timer = 0.15
	if knockback_force > 0.0 and source_pos != Vector2.ZERO:
		var direction: Vector2 = (global_position - source_pos).normalized()
		apply_knockback(direction * knockback_force)
	_start_hurt_flash()
	var effective: float = mercy_adjusted_damage(
			amount * armor_damage_multiplier()
					* toughness_damage_multiplier(), hp, max_hp)
	var last_stand: bool = effective >= hp and not _last_stand_used
	if last_stand:
		_last_stand_used = true
		# Leave exactly 1 HP: cap the hit so health never reaches zero
		# (and never heals a sub-1-HP hero by more than the cap allows).
		effective = maxf(hp - 1.0, 0.0)
	health.call("take_damage", effective)
	if last_stand:
		health.set("current_health", 1.0)
		health.emit_signal("health_changed", 1.0)
	hp = float(health.get("current_health"))
	if is_local:
		UISoundManager.play_ui_sound("player_hurt.wav")
	if last_stand:
		_trigger_last_stand()
	elif hp <= 0.0:
		_on_death(source_pos)
	# Armor Shatter nova: a heavy hit (>=15% max HP before reductions,
	# armor actually worn) shoves every zombie around the hero back.
	if hp > 0.0 and has_perk("armor_nova") and _perk_nova_cooldown <= 0.0 \
			and amount >= max_hp * 0.15 and get_armor_reduction() > 0.0:
		_perk_nova_cooldown = 10.0
		_trigger_armor_nova()
	return hp < previous_hp or last_stand


func _trigger_armor_nova() -> void:
	UISoundManager.play_ui_sound("dash.wav")
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if node is GameZombie and not (node as GameZombie).dead:
			var zombie := node as GameZombie
			if global_position.distance_to(zombie.global_position) <= 180.0:
				zombie.knockback_velocity = (zombie.global_position \
						- global_position).normalized() * 620.0
				zombie.last_attacker_id = int(peer_id)


## Quiet low-HP softening: at or below the threshold (same 30% the HUD
## warning uses) incoming damage is scaled down, so a hero on the edge
## survives one hit more than the raw numbers suggest.
static func mercy_adjusted_damage(amount: float, current_hp: float, max_hp_value: float) -> float:
	if max_hp_value > 0.0 and current_hp <= max_hp_value * LOW_HP_MERCY_THRESHOLD:
		return amount * LOW_HP_DAMAGE_MULTIPLIER
	return amount


func is_last_stand_available() -> bool:
	return not _last_stand_used


func is_last_stand_active() -> bool:
	return _last_stand_timer > 0.0


## The lethal hit was converted into 1 HP: golden shield window to
## escape or finish the fight. Wordless feedback only (owner rule:
## never tell the player the game saved them). Runs on the
## authoritative copy (host/single); a remote hero's owner gets the
## same feedback over RPC, and HP=1 reaches everyone via the snapshot.
func _trigger_last_stand() -> void:
	_last_stand_timer = LAST_STAND_SHIELD_SECONDS
	grant_landing_shield(LAST_STAND_SHIELD_SECONDS)
	_hurt_flash_timer = 0.0
	modulate = Color(1.6, 1.25, 0.45, 1.0)
	if is_local:
		_trigger_camera_shake(6.0)
	elif NetworkManager.is_host:
		show_last_stand.rpc_id(get_multiplayer_authority())
	last_stand_triggered.emit(int(peer_id))


@rpc("any_peer", "call_remote", "reliable")
func show_last_stand() -> void:
	if multiplayer.get_remote_sender_id() != 1 or not is_local:
		return
	_last_stand_used = true
	_last_stand_timer = LAST_STAND_SHIELD_SECONDS
	grant_landing_shield(LAST_STAND_SHIELD_SECONDS)
	modulate = Color(1.6, 1.25, 0.45, 1.0)
	_trigger_camera_shake(6.0)


## Remote parachute: other players see a striped canopy + ground shadow
## over a descending hero (the local hero gets the screen-space canopy
## from BrDrop instead). Built in code, no extra assets.
func _setup_drop_visual() -> void:
	_canopy_shadow = Polygon2D.new()
	var ellipse := PackedVector2Array()
	for i: int in 20:
		var a: float = TAU * float(i) / 20.0
		ellipse.append(Vector2(cos(a) * 34.0, sin(a) * 13.0))
	_canopy_shadow.polygon = ellipse
	_canopy_shadow.color = Color(0, 0, 0, 0.3)
	_canopy_shadow.position = Vector2(0, 46)
	_canopy_shadow.z_index = -1
	_canopy_shadow.visible = false
	add_child(_canopy_shadow)
	_canopy = Polygon2D.new()
	var arc := PackedVector2Array()
	for i: int in 13:
		var a: float = PI + PI * float(i) / 12.0
		arc.append(Vector2(cos(a) * 52.0, sin(a) * 30.0))
	arc.append(Vector2(10, 26))
	arc.append(Vector2(-10, 26))
	_canopy.polygon = arc
	_canopy.color = Color("#d7794e")
	_canopy.position = Vector2(0, -52)
	_canopy.z_index = 5
	_canopy.visible = false
	add_child(_canopy)
	for edge_x: float in [-46.0, -16.0, 16.0, 46.0]:
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(edge_x, -52), Vector2(signf(edge_x) * 7.0, -16)])
		line.width = 2.0
		line.default_color = Color(0.157, 0.224, 0.29, 0.85)
		line.z_index = 4
		line.visible = false
		add_child(line)
		_canopy_strings.append(line)


func _update_drop_visual() -> void:
	if _canopy == null:
		return
	var show: bool = drop_phase == 2 and not is_local and not _dead
	_canopy.visible = show
	_canopy_shadow.visible = show
	for line: Line2D in _canopy_strings:
		line.visible = show
	if show:
		var sway: float = sin(Time.get_ticks_msec() * 0.0024) * 6.0
		_canopy.position = Vector2(sway, -52)
		_canopy_shadow.color.a = lerpf(0.42, 0.12, clampf(drop_height_ratio, 0.0, 1.0))
		var s: float = lerpf(1.0, 1.7, clampf(drop_height_ratio, 0.0, 1.0))
		scale = Vector2(s, s)
	elif not is_local and scale != Vector2.ONE and drop_phase == 0:
		scale = Vector2.ONE


## Landing shield after the BR parachute drop: a few seconds of
## invulnerability with a pulsing cyan tint so a hot landing is fair.
func grant_landing_shield(seconds: float) -> void:
	_shield_timer = maxf(_shield_timer, seconds)
	_invuln_timer = maxf(_invuln_timer, seconds)


## Set the shield to exactly this many seconds, replacing whatever
## is left. Granting only ever extends (maxf), so ending a long
## shield -- the safe tutorial's -- must go through here: granting
## the short grace shield on graduation left the tutorial's 9999 s
## running and zombies could not hurt the hero in the classic run
## that followed (owner playtest 2026-12-24).
func replace_shield(seconds: float) -> void:
	_shield_timer = maxf(0.0, seconds)
	_invuln_timer = maxf(0.0, seconds)
	if _shield_timer <= 0.0 and _last_stand_timer <= 0.0 and not _dead:
		modulate = Color.WHITE


func shield_seconds_left() -> float:
	return maxf(_shield_timer, _invuln_timer)


func is_shielded() -> bool:
	return _shield_timer > 0.0


func _process_hurt(delta: float) -> void:
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	if _last_stand_timer > 0.0:
		# Golden pulse wins over the cyan shield / red hurt tints so the
		# player reads "I survived on 1 HP" at a glance.
		_last_stand_timer = maxf(0.0, _last_stand_timer - delta)
		if _last_stand_timer > 0.0:
			var gold_pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.016)
			modulate = Color(1.25 + 0.45 * gold_pulse, 1.05 + 0.3 * gold_pulse, 0.45, 1.0)
		elif not _dead:
			modulate = Color.WHITE
	if _shield_timer > 0.0:
		_shield_timer = maxf(0.0, _shield_timer - delta)
		if _shield_timer > 0.0 and _last_stand_timer <= 0.0:
			var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)
			modulate = Color(0.55 + 0.45 * pulse, 1.0, 1.15, 1.0)
		elif not _dead and _last_stand_timer <= 0.0:
			modulate = Color.WHITE
	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)
		if _hurt_flash_timer <= 0.0 and not _dead:
			modulate = Color.WHITE
	if knockback_velocity.length() > 5.0:
		knockback_velocity = knockback_velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
	else:
		knockback_velocity = Vector2.ZERO


func _on_death(_source_pos: Vector2 = Vector2.ZERO) -> void:
	if hp <= 0.0 and not _dead:
		_on_died()


func apply_knockback(force: Vector2) -> void:
	if is_local:
		knockback_velocity = force
	elif NetworkManager.is_host:
		apply_network_knockback.rpc_id(get_multiplayer_authority(), force)


func _start_hurt_flash() -> void:
	modulate = Color(1.5, 0.3, 0.3, 1.0)
	_hurt_flash_timer = 0.15
	if NetworkManager.is_host and not is_local:
		show_hurt_flash.rpc_id(get_multiplayer_authority())


@rpc("any_peer", "call_remote", "reliable")
func show_hurt_flash() -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_local:
		modulate = Color(1.5, 0.3, 0.3, 1.0)
		_hurt_flash_timer = 0.15


func heal(amount: float) -> void:
	health.call("heal", amount)
	hp = float(health.get("current_health"))


@rpc("any_peer", "call_remote", "reliable")
func apply_network_knockback(force: Vector2) -> void:
	if multiplayer.get_remote_sender_id() == 1 and is_local:
		knockback_velocity = force


## A weapon the hero has never owned arrives ready to fire: full
## magazine loaded plus one reserve magazine (ItemDB starting_ammo =
## two magazines). Chest weapons used to spawn with an empty magazine
## and no reserve, so the best loot in the game could not shoot.
## Re-picking a dropped weapon grants nothing extra — its magazine
## state is remembered. grant_reserve is false when a client applies
## the host inventory snapshot, which already carries the reserve;
## only the loaded magazine is local state there.
func on_weapon_picked(weapon_id: String, grant_reserve: bool = true) -> void:
	if magazine.has(weapon_id):
		return
	var weapon: Dictionary = ItemDB.get_item(weapon_id)
	var magazine_size: int = maxi(1, int(weapon.get("magazine_size", 1)))
	var total_ammo: int = maxi(magazine_size, int(weapon.get("starting_ammo", magazine_size)))
	magazine[weapon_id] = magazine_size
	if grant_reserve and total_ammo > magazine_size:
		inventory.add_item("ammo_%s" % weapon_id, total_ammo - magazine_size)


func add_reserve_ammo(weapon_id: String, amount: int) -> void:
	if amount > 0:
		inventory.add_item("ammo_%s" % weapon_id, amount)


func get_current_weapon_data() -> Dictionary:
	if not current_weapon.is_empty():
		return current_weapon.duplicate(true)
	if network_weapon_id.is_empty():
		return {}
	var data: Dictionary = ItemDB.get_item(network_weapon_id).duplicate(true)
	data["id"] = network_weapon_id
	return data


## --- Armor -------------------------------------------------------
## Pieces live in the inventory like any loot; equipping marks one
## piece per slot as worn. The worn piece stays in its slot (gold
## star in the HUD), so swapping is just using another piece.

func _is_armor_id(item_id: String) -> bool:
	return str(ItemDB.get_item(item_id).get("type", "")) == "armor"


func armor_slot_of(item_id: String) -> String:
	return str(ItemDB.get_item(item_id).get("armor_slot", ""))


func armor_defense_of(item_id: String) -> float:
	if item_id.is_empty():
		return 0.0
	return clampf(float(ItemDB.get_item(item_id).get("defense", 0.0)), 0.0, 0.9)


func is_armor_equipped(item_id: String) -> bool:
	var slot_name: String = armor_slot_of(item_id)
	return not slot_name.is_empty() \
			and str(equipped_armor.get(slot_name, "")) == item_id


## Total incoming-damage reduction from both worn pieces (0..0.45).
## Armor Shatter adds +10% but never breaks the 45% cap.
func get_armor_reduction() -> float:
	var remaining: float = 1.0
	for slot_name: String in ARMOR_SLOTS:
		remaining *= 1.0 - armor_defense_of(str(equipped_armor.get(slot_name, "")))
	var reduction: float = 1.0 - remaining
	if has_perk("armor_nova") and reduction > 0.0:
		reduction += 0.10
	return minf(reduction, MAX_ARMOR_REDUCTION)


func armor_damage_multiplier() -> float:
	return 1.0 - get_armor_reduction()


func equip_armor(item_id: String) -> bool:
	var slot_name: String = armor_slot_of(item_id)
	if slot_name.is_empty() or not _inventory_has_item(item_id):
		return false
	var next: Dictionary = equipped_armor.duplicate()
	next[slot_name] = item_id
	equipped_armor = next
	return true


func unequip_armor(slot_name: String) -> void:
	if str(equipped_armor.get(slot_name, "")).is_empty():
		return
	var next: Dictionary = equipped_armor.duplicate()
	next[slot_name] = ""
	equipped_armor = next
	if is_local:
		UISoundManager.play_ui_sound("click.wav")


## Inventory use on an armor piece: wear it, or take it off if worn.
func toggle_armor(slot_index: int) -> void:
	var item_id: String = str(inventory.get_slot(slot_index).get("id", ""))
	if not _is_armor_id(item_id):
		return
	if is_armor_equipped(item_id):
		unequip_armor(armor_slot_of(item_id))
	else:
		equip_armor(item_id)


func _setup_armor_visual() -> void:
	# Chest under the head piece, both above the body (z 0) and below
	# the held weapon (z 3) and melee slash (z 4). Same frame grid/scale as the body sprite.
	for slot_name: String in ARMOR_SLOTS:
		var sprite := Sprite2D.new()
		sprite.name = "ArmorSprite_%s" % slot_name
		sprite.hframes = body_sprite.hframes
		sprite.vframes = body_sprite.vframes
		sprite.texture_filter = body_sprite.texture_filter
		sprite.z_index = 1 if slot_name == "chest" else 2
		sprite.visible = false
		add_child(sprite)
		_armor_sprites[slot_name] = sprite
	_sync_armor_visual()


func _refresh_armor_visual() -> void:
	if _armor_sprites.is_empty():
		return
	var concealed: bool = _is_concealed()
	for slot_name: String in ARMOR_SLOTS:
		var sprite: Sprite2D = _armor_sprites.get(slot_name) as Sprite2D
		if sprite == null:
			continue
		var item_id: String = str(equipped_armor.get(slot_name, ""))
		var overlay_path: String = str(
				ItemDB.get_item(item_id).get("overlay", ""))
		if item_id.is_empty() or overlay_path.is_empty() \
				or not ResourceLoader.exists(overlay_path):
			sprite.texture = null
			sprite.visible = false
			continue
		sprite.texture = load(overlay_path) as Texture2D
		sprite.visible = sprite.texture != null and not concealed
	_sync_armor_visual()


func _sync_armor_visual() -> void:
	if _armor_sprites.is_empty() or body_sprite == null:
		return
	for slot_name: String in ARMOR_SLOTS:
		var sprite: Sprite2D = _armor_sprites.get(slot_name) as Sprite2D
		if sprite == null:
			continue
		sprite.frame = body_sprite.frame
		sprite.flip_h = body_sprite.flip_h
		sprite.position = body_sprite.position
		sprite.scale = body_sprite.scale
		sprite.rotation = body_sprite.rotation


## "Steel Chestplate -30%" floats over the hero when a piece goes on,
## so the equip (and what it is worth) registers mid-fight.
func _spawn_armor_label(item_id: String) -> void:
	var world: Node = get_parent()
	if world == null:
		return
	var data: Dictionary = ItemDB.get_item(item_id)
	# One label at a time: looting a helmet and a vest back to back
	# must not stack two texts into an unreadable blob.
	var previous_label: Node = world.get_node_or_null("ArmorEquipLabel")
	if previous_label != null:
		previous_label.queue_free()
	var label := Label.new()
	label.name = "ArmorEquipLabel"
	label.size = Vector2(420, 44)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "%s -%d%%" % [tr(str(data.get("name", item_id))),
			roundi(armor_defense_of(item_id) * 100.0)]
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(0.62, 0.929, 0.925))
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.055, 0.094))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 90
	label.position = global_position + Vector2(-210, -96)
	world.add_child(label)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 40.0, 1.1)
	tween.tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.65)
	tween.chain().tween_callback(label.queue_free)


func _on_inventory_changed() -> void:
	if not _applying_network_inventory and not NetworkManager.is_client:
		network_inventory = inventory.make_snapshot()
		for slot_name: String in ARMOR_SLOTS:
			var worn_id: String = str(equipped_armor.get(slot_name, ""))
			if not worn_id.is_empty() and not _inventory_has_item(worn_id):
				unequip_armor(slot_name)
	_refresh_ammo_reserve()


func _refresh_ammo_reserve() -> void:
	for weapon_id: String in WEAPON_IDS:
		ammo_reserve[weapon_id] = _count_inventory_item("ammo_%s" % weapon_id)


func _count_inventory_item(item_id: String) -> int:
	var total: int = 0
	for slot: Dictionary in inventory.slots:
		if str(slot.get("id", "")) == item_id:
			total += int(slot.get("amount", 0))
	return total


func _is_weapon_id(item_id: String) -> bool:
	return item_id in WEAPON_IDS


func _surface_step_sound() -> String:
	var tilemap: TileMapLayer = get_tree().get_first_node_in_group("ground_tiles") as TileMapLayer
	if tilemap != null and tilemap.tile_set != null:
		var cell: Vector2i = tilemap.local_to_map(tilemap.to_local(global_position))
		var tile_data: TileData = tilemap.get_cell_tile_data(cell)
		if tile_data != null and tilemap.tile_set.get_custom_data_layer_by_name("surface") >= 0:
			var surface: String = str(tile_data.get_custom_data("surface"))
			if surface in ["grass", "stone", "wood"]:
				return "step_%s.wav" % surface
	return "step.wav"


func _on_health_changed(value: float) -> void:
	hp = value


func _apply_replicated_health() -> void:
	if absf(hp - _last_replicated_hp) < 0.01:
		return
	var was_hurt: bool = hp < _last_replicated_hp
	_last_replicated_hp = hp
	if was_hurt and hp > 0.0:
		_hurt_flash_timer = 0.15
		modulate = Color(1.5, 0.3, 0.3, 1.0)
	if health.has_method("set_network_health"):
		health.call("set_network_health", hp)
	if was_hurt and is_local and hp > 0.0:
		UISoundManager.play_ui_sound("player_hurt.wav")
	if hp <= 0.0:
		_on_died()


func _apply_replicated_inventory() -> void:
	var serialized: String = JSON.stringify(network_inventory)
	if serialized == _last_network_inventory_text:
		return
	_last_network_inventory_text = serialized
	_applying_network_inventory = true
	inventory.apply_snapshot(network_inventory, current_weapon_slot)
	_applying_network_inventory = false


func _apply_remote_weapon_visual() -> void:
	if network_weapon_id == _last_remote_weapon_id:
		return
	_last_remote_weapon_id = network_weapon_id
	if network_weapon_id.is_empty():
		weapon_sprite.texture = null
		weapon_sprite.visible = false
		return
	var data: Dictionary = ItemDB.get_item(network_weapon_id)
	var path: String = str(data.get("sprite", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		weapon_sprite.texture = load(path) as Texture2D
		weapon_sprite.visible = weapon_sprite.texture != null


func _drop_inventory_on_death() -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	var game: Node = get_tree().current_scene
	if game == null or not game.has_method("spawn_pickup"):
		return
	equipped_armor = {"head": "", "chest": ""}
	var slots: Array = inventory.make_snapshot()
	for slot_index: int in range(slots.size()):
		var slot_value: Variant = slots[slot_index]
		if not slot_value is Dictionary:
			continue
		var slot: Dictionary = slot_value as Dictionary
		var item_id: String = str(slot.get("id", ""))
		if not (item_id in WEAPON_IDS or item_id.begins_with("ammo_")
				or _is_armor_id(item_id)):
			continue
		var amount: int = int(slot.get("amount", 1))
		var direction: Vector2 = Vector2.from_angle(randf_range(0.0, TAU))
		var force: float = 300.0
		var drop_id: String = "Drop_%d_%d_%d" % [
			get_multiplayer_authority(),
			Time.get_ticks_msec(),
			slot_index,
		]
		game.call(
			"spawn_pickup",
			item_id,
			amount,
			global_position,
			direction * force,
			drop_id
		)
		if not NetworkManager.is_single:
			spawn_dropped_pickup.rpc(
				item_id,
				global_position,
				direction,
				force,
				amount,
				drop_id
			)
		inventory.remove_item(item_id, amount)


@rpc("any_peer", "call_remote", "reliable")
func spawn_dropped_pickup(
	item_id: String,
	p_position: Vector2,
	direction: Vector2,
	force: float,
	amount: int = 1,
	pickup_id: String = "",
	pickup_delay: float = 0.0
) -> void:
	var game: Node = get_tree().current_scene
	if game == null:
		return
	var pickup: GamePickup = null
	if not pickup_id.is_empty() and game.has_method("_find_pickup"):
		pickup = game.call("_find_pickup", pickup_id) as GamePickup
	if pickup == null:
		await get_tree().process_frame
		if not pickup_id.is_empty() and game.has_method("_find_pickup"):
			pickup = game.call("_find_pickup", pickup_id) as GamePickup
	if pickup == null and game.has_method("_spawn_pickup"):
		var data: Dictionary = {
			"id": pickup_id if not pickup_id.is_empty() else "Drop_%d" % Time.get_ticks_msec(),
			"item_id": item_id,
			"amount": amount,
			"position": p_position,
			"throw_velocity": Vector2.ZERO,
		}
		pickup = game.call("_spawn_pickup", data) as GamePickup
		var entities: Node = game.get_node_or_null("MapContainer/Entities")
		if pickup != null and entities != null:
			entities.call_deferred("add_child", pickup, true)
	if pickup != null:
		pickup.item_id = item_id
		pickup.amount = amount
		pickup.global_position = p_position
		pickup.pickup_delay_seconds = maxf(0.0, pickup_delay)
		pickup.start_flight(direction.normalized() * force)


func _on_died() -> void:
	if _dead:
		return
	_dead = true
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_pulse_detections.clear()
	_stealth_bushes.clear()
	_set_hidden_state(false)
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	modulate = Color(0.502, 0.502, 0.502, 0.5)
	visible = false
	collision_shape.set_deferred("disabled", true)
	set_physics_process(false)
	_drop_inventory_on_death()
	var current_game: Node = get_tree().current_scene
	var allow_respawn: bool = current_game == null or not current_game.has_method("can_respawn") or bool(current_game.call("can_respawn", get_multiplayer_authority()))
	if NetworkManager.is_single or NetworkManager.is_host:
		player_died.emit(get_multiplayer_authority())
	if is_local:
		UISoundManager.play_ui_sound("player_death.wav")
		var death_panel: Node = get_tree().current_scene.get_node_or_null("UI/DeathPanel")
		if not allow_respawn and death_panel != null and death_panel.has_method("show_defeat"):
			var defeat_reason: String = "You were eliminated"
			if current_game != null and current_game.has_method("get_classic_defeat_text") \
					and not bool(current_game.call("is_battle_royale_mode")):
				defeat_reason = str(current_game.call("get_classic_defeat_text"))
			elif current_game != null and current_game.has_method("get_br_defeat_text") \
					and bool(current_game.call("is_battle_royale_mode")):
				defeat_reason = str(current_game.call("get_br_defeat_text"))
			death_panel.show_defeat(defeat_reason)
		elif allow_respawn and death_panel != null and death_panel.has_method("show_death"):
			death_panel.show_death(5.0)
		elif allow_respawn and (NetworkManager.is_single or NetworkManager.is_host):
			await get_tree().create_timer(5.0).timeout
			if is_instance_valid(self) and _dead:
				_respawn()
	elif allow_respawn and NetworkManager.is_host:
		await get_tree().create_timer(5.0).timeout
		if is_instance_valid(self) and _dead:
			_respawn()


const RESPAWN_SHIELD_SECONDS: float = 3.0


func _respawn() -> void:
	if not NetworkManager.is_single and not NetworkManager.is_host:
		return
	# The host picks the safest point around the spawn clearing and tells
	# every peer, so clients do not restore a different position.
	var respawn_position: Vector2 = Vector2.INF
	var current_game: Node = get_tree().current_scene
	if current_game != null and current_game.has_method("get_safe_respawn_position"):
		respawn_position = current_game.call("get_safe_respawn_position", self)
	restore_respawn_state(respawn_position)
	if not NetworkManager.is_single:
		on_player_respawned.rpc(get_multiplayer_authority(), respawn_position)


func restore_respawn_state(respawn_position: Vector2 = Vector2.INF) -> void:
	_dead = false
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_pulse_detections.clear()
	_stealth_bushes.clear()
	_set_hidden_state(false)
	visible = true
	collision_shape.set_deferred("disabled", false)
	set_physics_process(true)
	velocity = Vector2.ZERO
	knockback_velocity = Vector2.ZERO
	_invuln_timer = 0.0
	_shield_timer = 0.0
	_hurt_flash_timer = 0.0
	_last_stand_timer = 0.0
	modulate = Color.WHITE
	if respawn_position.is_finite():
		global_position = respawn_position
	else:
		var spawn: Node2D = get_tree().get_first_node_in_group("player_spawn") as Node2D
		if spawn != null:
			global_position = spawn.global_position
	# Brief shield (same pulsing tint as the BR landing shield) so a
	# zombie or rival camping the spawn cannot kill you on the spot.
	grant_landing_shield(RESPAWN_SHIELD_SECONDS)
	if is_local:
		UISoundManager.play_ui_sound("heal.wav")
		_spawn_respawn_shield_label()
	health.set("_dead", false)
	max_hp = float(health.get("max_health"))
	health.set("current_health", max_hp)
	hp = max_hp
	health.emit_signal("health_changed", hp)
	_last_replicated_hp = hp


func _spawn_respawn_shield_label() -> void:
	var world: Node = get_parent()
	if world == null:
		return
	var label := Label.new()
	label.text = tr("Respawn shield!")
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color("#abe1e9"))
	label.add_theme_color_override("font_outline_color", Color(0.25, 0.15, 0.07, 0.55))
	label.add_theme_constant_override("outline_size", 8)
	label.position = global_position + Vector2(-95, -92)
	world.add_child(label)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 42.0, 1.4)
	tween.tween_property(label, "modulate:a", 0.0, 1.4)
	tween.chain().tween_callback(label.queue_free)


@rpc("any_peer", "call_remote", "reliable")
func on_player_respawned(player_id: int, respawn_position: Vector2 = Vector2.INF) -> void:
	var target: GamePlayer = null
	for node: Node in get_tree().get_nodes_in_group("player"):
		if node is GamePlayer and (node as GamePlayer).get_multiplayer_authority() == player_id:
			target = node as GamePlayer
			break
	if target == null:
		return
	target.restore_respawn_state(respawn_position)
	if target.is_local:
		var death_panel: Node = get_tree().current_scene.get_node_or_null("UI/DeathPanel")
		if death_panel != null and death_panel.has_method("hide_panel"):
			death_panel.call("hide_panel")
