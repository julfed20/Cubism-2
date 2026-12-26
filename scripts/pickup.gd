extends Area2D
class_name GamePickup

@export var item_id: String = "medkit"
@export var amount: int = 1
@export var pickup_id: String = ""
## Seconds before the drop fades away. Every ground item expires
## (owner 2026-12-24: dropped/chest loot used to lie forever and
## carpet the map with junk); spawn_pickup fills a per-item default
## when the caller passes 0 -- weapons/armor live longest.
@export var lifetime_seconds: float = 0.0
## Anti-cycle guard for the medkit swap drop: for this long the
## thrown item cannot be re-collected or magnet-pulled, so it
## cannot bounce straight back into the slot the medkit just took.
## After the delay (and once the hero steps onto it) it picks up
## normally again.
var pickup_delay_seconds: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var pickup_audio: AudioStreamPlayer2D = $PickupAudio
@onready var legacy_animation: AnimatedSprite2D = $AnimatedSprite2D

var _collected: bool = false
var _request_pending: bool = false
var velocity: Vector2 = Vector2.ZERO
# Новый выброшенный предмет стартует в режиме полёта; обычный предмет с
# нулевой скоростью освобождает мониторинг на первом физическом кадре.
var flying: bool = true
var throw_velocity: Vector2 = Vector2.ZERO
# Coin juice: pop-in, bob/pulse, and a magnet that flies the coin to the
# nearest living player so kills pay out without pixel-hunting pickups.
const COIN_MAGNET_RADIUS: float = 175.0
const COIN_MAGNET_MAX_SPEED: float = 560.0
# Ground-loot scale per weapon. The art canvases differ and the hero
# is ~50x63 px on screen, so one shared scale made the SMG ~96 px
# wide on the ground — bigger than the hero. These scales keep every
# dropped gun shorter than the hero is tall, in logical order
# pistol < SMG < shotgun < rifle, readable on grass. Retuned
# 2026-12-26 (visual debts v39): stray sheet fragments beside the
# pistol/shotgun/SMG art inflated their used rects (76/92/92 px);
# clean art is 55/82/68 px wide, so scales follow the real bodies.
const WEAPON_GROUND_SCALES: Dictionary = {
	"pistol": 0.6,
	"smg": 0.44,
	"shotgun": 0.58,
	"rifle": 0.58,
}


static func weapon_ground_scale(item_id: String) -> float:
	return float(WEAPON_GROUND_SCALES.get(item_id, 1.0))


var _age: float = 0.0
var _pop: float = 0.0
var _magnet_speed: float = 0.0
var _loot_base_scale: float = 1.0
# Cached in apply_item_visual: _process used to rebuild two array
# literals and query ItemDB for every pickup on every frame.
var _bobs: bool = false
# Magnet target cache: every coin used to scan the "player" group on
# every physics frame (dozens of coins x 60 fps of array allocations).
# Re-scan at 10 Hz, staggered per coin; between scans the cached hero
# is validated cheaply.  Worst case the magnet starts 0.1 s late.
var _magnet_target: GamePlayer = null
var _magnet_scan_timer: float = 0.0


func _is_coin() -> bool:
	return item_id == "coin"


## Weapons and armor are the finds worth walking back for; the cap
## sweep removes ordinary loot first and these only last.
func is_valuable() -> bool:
	return item_id in WEAPON_GROUND_SCALES \
			or str(ItemDB.get_item(item_id).get("type", "")) == "armor"


func age_seconds() -> float:
	return _age


func remaining_seconds() -> float:
	if lifetime_seconds <= 0.0:
		return 0.0
	return maxf(0.0, lifetime_seconds - _age)


## Blink warning window before expiry: 5 s for consumables, up to
## 10 s for the long-lived valuable loot.
func expiry_warning_seconds() -> float:
	return clampf(lifetime_seconds * 0.15, 5.0, 10.0)


## Host cap sweep removal: no collect sound/label, just gone.
func expire_now() -> void:
	if _collected:
		return
	_collected = true
	queue_free()


## Coins always magnet-fly; ammo packs and medkits only for the
## Greedy Magnet perk (checked per hero in _nearest_magnet_target).
func _is_magnet_pullable() -> bool:
	return _is_coin() or item_id == "medkit" or item_id.begins_with("ammo_")


func _ready() -> void:
	add_to_group("pickup")
	if pickup_id.is_empty():
		pickup_id = str(name)
	body_entered.connect(_on_body_entered)
	legacy_animation.visible = false
	apply_item_visual()
	if throw_velocity.length_squared() > 0.0:
		start_flight(throw_velocity)
	elif flying:
		set_deferred("monitoring", false)
		$CollisionShape2D.set_deferred("disabled", true)
	if _is_magnet_pullable():
		_magnet_scan_timer = float(absi(hash(pickup_id)) % 6) / 60.0
	if _is_coin():
		z_index = 5
		_pop = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(self, "_pop", 1.0, 0.28) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_pop = 1.0


func _process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	if lifetime_seconds > 0.0:
		if _age >= lifetime_seconds:
			queue_free()
			return
		# Blink-fade over the warning window: "grab me now or lose me".
		var remaining: float = lifetime_seconds - _age
		var warning: float = expiry_warning_seconds()
		if remaining < warning:
			modulate.a = clampf(remaining / warning, 0.15, 1.0) \
					* (0.75 + 0.25 * sin(_age * 10.0))
	if _is_coin():
		var pulse: float = 1.0 + 0.10 * sin(_age * 6.0)
		# 50 px coin art at full size dwarfs the hero; 0.55 reads as loot.
		sprite.scale = Vector2.ONE * 0.55 * _pop * pulse
		sprite.position.y = sin(_age * 4.0) * 3.0
	elif _bobs:
		# Weapon/ammo/armor loot gently bobs so it reads as "take me" on grass.
		var pulse: float = 1.0 + 0.06 * sin(_age * 5.0)
		sprite.scale = Vector2.ONE * _loot_base_scale * pulse
		sprite.position.y = sin(_age * 3.5) * 3.0


func _physics_process(delta: float) -> void:
	if flying:
		global_position += velocity * delta
		velocity = velocity.move_toward(Vector2.ZERO, 1200.0 * delta)
		throw_velocity = velocity
		if velocity.length() < 10.0:
			velocity = Vector2.ZERO
			throw_velocity = Vector2.ZERO
			flying = false
			set_deferred("monitoring", true)
			$CollisionShape2D.set_deferred("disabled", false)
		return
	if _collected or _age < pickup_delay_seconds \
			or not _is_magnet_pullable() or NetworkManager.is_client:
		# Clients only watch: the host moves the coin and its position
		# replicates on change, so every peer sees the same flight.
		return
	_magnet_scan_timer -= delta
	if _magnet_scan_timer <= 0.0:
		_magnet_scan_timer = 0.1
		_magnet_target = _nearest_magnet_target()
	var target: GamePlayer = _magnet_target
	if not is_instance_valid(target) or not target.visible \
			or target.is_hidden or target.is_airborne or target.hp <= 0.0 \
			or global_position.distance_to(target.global_position) \
				> target.coin_magnet_radius() + 40.0:
		target = null
	if target == null:
		_magnet_speed = 0.0
		return
	_magnet_speed = minf(_magnet_speed + 1600.0 * delta, COIN_MAGNET_MAX_SPEED)
	global_position = global_position.move_toward(
			target.global_position, _magnet_speed * delta)


func _nearest_magnet_target() -> GamePlayer:
	var nearest: GamePlayer = null
	var nearest_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group("player"):
		if not node is GamePlayer:
			continue
		var candidate := node as GamePlayer
		if not candidate.visible or candidate.is_hidden \
				or candidate.is_airborne or candidate.hp <= 0.0:
			continue
		# Greedy Magnet perk: ammo/medkit pickups only fly to heroes
		# who took it; coins fly to everyone as before.
		if not _is_coin() and not candidate.has_perk("magnet_greed"):
			continue
		var distance: float = global_position.distance_to(candidate.global_position)
		if distance <= candidate.coin_magnet_radius() \
				and distance < nearest_distance:
			nearest_distance = distance
			nearest = candidate
	return nearest


func start_flight(initial_velocity: Vector2) -> void:
	velocity = initial_velocity
	throw_velocity = initial_velocity
	flying = velocity.length_squared() > 0.0
	if flying:
		set_deferred("monitoring", false)
		$CollisionShape2D.set_deferred("disabled", true)


func apply_item_visual() -> void:
	var data: Dictionary = ItemDB.get_item(item_id)
	var sprite_path: String = str(data.get("sprite", ""))
	if not sprite_path.is_empty() and ResourceLoader.exists(sprite_path):
		sprite.texture = load(sprite_path) as Texture2D
	_bobs = item_id in ["pistol", "smg", "shotgun", "rifle", "medkit"] \
			or str(data.get("type", "")) in ["ammo", "armor"]
	if item_id in WEAPON_GROUND_SCALES:
		_loot_base_scale = weapon_ground_scale(item_id)
	elif str(data.get("type", "")) == "armor":
		# 64 px armor art at full size is as big as the hero.
		_loot_base_scale = 0.75
	else:
		_loot_base_scale = 1.0
	sprite.scale = Vector2.ONE * _loot_base_scale
	queue_redraw()


## Soft ground shadow under a dropped weapon: the thin dark gun art
## would otherwise vanish into the grass at its true-to-hero size.
## The sprite bobs above it, so the loot still reads as "take me".
func _draw() -> void:
	if not item_id in WEAPON_GROUND_SCALES or sprite == null \
			or sprite.texture == null or _collected:
		return
	var drawn_width: float = sprite.texture.get_size().x * _loot_base_scale
	# Layered ellipses fake a soft edge (no hard "plate" outline).
	for layer in 3:
		var t: float = float(layer) / 3.0
		_draw_ellipse(Vector2(0.0, 10.0),
				Vector2(drawn_width * lerpf(0.56, 0.42, t),
						lerpf(8.5, 5.0, t)),
				Color(0.031, 0.075, 0.024, 0.09))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle: float = TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x,
				sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _on_body_entered(body: Node2D) -> void:
	if flying or _collected or _request_pending \
			or _age < pickup_delay_seconds \
			or not body.is_in_group("player") or not body is GamePlayer:
		return
	var player: GamePlayer = body as GamePlayer
	if not player.is_local:
		return
	if NetworkManager.is_single:
		if player.collect_item(item_id, amount):
			play_collected()
		return
	if NetworkManager.is_host:
		var game: Node = get_tree().current_scene
		if game != null and game.has_method("collect_pickup_authoritative"):
			game.collect_pickup_authoritative(pickup_id, player.get_multiplayer_authority())
		return
	_request_pending = true
	NetworkManager.request_pickup(pickup_id)
	await get_tree().create_timer(0.75).timeout
	_request_pending = false


func server_collected() -> void:
	play_collected()


func play_collected() -> void:
	if _collected:
		return
	_collected = true
	flying = false
	velocity = Vector2.ZERO
	set_deferred("monitoring", false)
	$CollisionShape2D.set_deferred("disabled", true)
	sprite.visible = false
	UISoundManager.play_ui_sound("pickup.wav")
	if _is_coin():
		_spawn_coin_label()
	elif str(ItemDB.get_item(item_id).get("type", "")) in ["ammo", "armor"] \
			or item_id in ["pistol", "smg", "shotgun", "rifle", "medkit"]:
		_spawn_loot_label()
	queue_free()


## "+30 SMG Ammo" / "Shotgun" floats up where the loot was taken, so
## a bundle reads as a real gain instead of silently vanishing.
func _spawn_loot_label() -> void:
	var parent: Node = get_parent()
	if parent == null:
		return
	var data: Dictionary = ItemDB.get_item(item_id)
	var item_name: String = tr(str(data.get("name", item_id)))
	var label := Label.new()
	if str(data.get("type", "")) == "ammo":
		label.text = "+%d %s" % [amount, item_name]
	elif str(data.get("type", "")) == "armor":
		# "Bulletproof Vest -20%" — the defense is the point of the find.
		label.text = "%s -%d%%" % [item_name,
				roundi(float(data.get("defense", 0.0)) * 100.0)]
	else:
		label.text = item_name
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.62, 0.929, 0.925))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	parent.add_child(label)
	label.global_position = global_position + Vector2(-40.0, -52.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 42.0, 0.7) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


func _spawn_coin_label() -> void:
	# Gold "+N" floats up where the coin was collected, on every peer.
	var parent: Node = get_parent()
	if parent == null:
		return
	var label := Label.new()
	label.text = "+%d" % amount
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_color", Color(0.875, 0.745, 0.325))
	label.add_theme_color_override("font_outline_color", Color(0.082, 0.118, 0.157))
	label.add_theme_constant_override("outline_size", 8)
	label.z_index = 10
	parent.add_child(label)
	label.global_position = global_position + Vector2(-16.0, -44.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 42.0, 0.6) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)
