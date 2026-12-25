class_name BrDrop
extends Control
## Battle Royale entry: plane cutscene -> flight over the island with a
## JUMP button -> steerable parachute descent -> normal BR fight.
## The plane body is a generated sprite (Creative Studio, chroma-keyed by
## tools/process_plane_sprites.py); the propeller, navigation lights,
## strobe, exhaust puffs and bobbing are separate animated parts drawn
## in-engine over it, so Web/APK stay light. The match tree is paused
## during the drop (single player), so waves/zone/timer wait. No HUD
## or labels during the drop: only the big JUMP button in flight
## and, under the parachute, one big steering joystick (the HUD
## joystick is hidden with the rest of the HUD, so without this
## the descent had no visible control on a phone -- owner
## playtest 2026-12-24). The cutscene follows the winter event:
## snow ground, twilight sky and the frosted plane sprites, never
## summer grass under a winter map.

signal landed

enum Phase { CUTSCENE, FLIGHT, PARACHUTE, DONE }

const CUTSCENE_SECONDS := 3.2
const FLIGHT_SECONDS := 11.0
const PARACHUTE_SECONDS := 6.0
## 0.44 (was 0.38): at 0.38 a 50px tile is 19 screen px and its
## 1-2px details shimmer/judder as the ground scrolls under the
## plane -- the owner read that shimmer as lag in the flight clip
## even though every frame moved evenly. Bigger tiles scroll clean;
## city_map_test still guards borders out of frame at this zoom.
const MAP_ZOOM := 0.44
const STEER_SPEED := 270.0
const DRIFT_SPEED := 55.0
## Default landing clamp; game.gd widens it on huge maps (City) via
## start() so outer districts are real landing choices.
const DROP_RADIUS := 1120.0
const LANDING_SHIELD_SECONDS := 2.5

## Generated plane sprites (same aircraft, side + top view, nose right,
## no baked propeller blades — the propeller is an animated part below).
const PLANE_SIDE: Texture2D = preload("res://sprites/plane_side.png")
const PLANE_TOP: Texture2D = preload("res://sprites/plane_top.png")
## Frosted winter twins (already in WinterTheme.TEXTURE_SWAPS, but
## _draw() textures are not Sprite2D/TextureRect, so the winter
## driver never swapped them and the plane flew summer all event).
const PLANE_SIDE_WINTER: Texture2D = preload("res://sprites/winter/plane_side.png")
const PLANE_TOP_WINTER: Texture2D = preload("res://sprites/winter/plane_top.png")
## Spinner centre as a fraction of each sprite (measured on the art).
const SIDE_PROP_ANCHOR := Vector2(0.872, 0.514)
const TOP_PROP_ANCHOR := Vector2(0.985, 0.5)
## 34 rad/s + ghost blades below: at 52 rad/s the two blades stepped
## ~50 degrees per 60fps frame and strobed like a lagging animation.
const PROP_SPEED := 34.0
## Motion-blur ghosts: extra blade/plane copies trailing the real
## one, so fast sharp-edged movement reads smooth instead of
## strobing frame to frame (no real motion blur in compatibility).
const PROP_GHOSTS := 3
const PLANE_GHOSTS := 3
## Parachute steering joystick: same size as the HUD movement
## joystick (radius 92 / knob 36), so the thumb finds the same
## control it uses in combat, in the same bottom-left spot.
const JOYSTICK_RADIUS := 92.0
const JOYSTICK_KNOB_RADIUS := 36.0
const JOYSTICK_DEADZONE := 0.12


## Propeller rotation angle at time t (separate animated part).
static func prop_angle(t: float) -> float:
	return t * PROP_SPEED


## White tail strobe: double flash every 1.1 s, like a real aircraft.
static func strobe_on(t: float) -> bool:
	var cycle: float = fmod(t, 1.1)
	return cycle < 0.06 or (cycle > 0.14 and cycle < 0.2)


## Red anti-collision beacon: smooth pulse, 0..1.
static func beacon_level(t: float) -> float:
	return pow(maxf(sin(t * 4.2), 0.0), 3.0)


## Cutscene plane length: big and readable on a phone, capped so it
## never swallows the whole 20:9 frame.
static func cutscene_plane_width(viewport_width: float) -> float:
	return clampf(viewport_width * 0.58, 540.0, 860.0)


## Flight-phase wingspan in viewport px: large, but the map and the
## JUMP button stay readable around it.
static func flight_wingspan() -> float:
	return 302.0


## Cutscene ground: green island in summer, snowfield in the
## winter event (owner 2026-12-24: "когда самолёт летит там у
## него зелёная трава, а не снежная").
static func cutscene_ground_color(winter: bool) -> Color:
	return Color("#edf5f8") if winter else Color("#69a057")


static func cutscene_ground_outline(winter: bool) -> Color:
	return Color("#9fc6d8") if winter else Color("#4d7843")


## Analog steering vector from a joystick drag: offset from the
## base over the radius, deadzoned, clamped to length 1.
static func joystick_vector(base: Vector2, at: Vector2) -> Vector2:
	var value: Vector2 = ((at - base) / JOYSTICK_RADIUS).limit_length(1.0)
	return Vector2.ZERO if value.length() < JOYSTICK_DEADZONE else value

var phase: int = Phase.CUTSCENE
var _online: bool = false
var _player: GamePlayer
var _center: Vector2 = Vector2.ZERO
var _drop_radius: float = DROP_RADIUS
var _path_from: Vector2
var _path_to: Vector2
var _elapsed: float = 0.0
var _base_zoom: Vector2 = Vector2(1.5, 1.5)
var _base_smoothing_enabled: bool = true
var _base_smoothing_speed: float = 5.0
var _winter: bool = false
var _touch_dir: Vector2 = Vector2.ZERO
var _touch_active: bool = false
var _stick_base: Vector2 = Vector2.ZERO
var _stick_touch_index: int = -1
var _stick_mouse: bool = false
var _keyboard_dir: Vector2 = Vector2.ZERO

var _jump_button: Button
var _audio: AudioStreamPlayer
var _loop_audio: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_winter = WinterTheme.is_active()
	# Child of a CanvasLayer: anchors alone leave size at zero, so pin
	# the rect to the viewport explicitly (also re-checked in _process).
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jump_button = Button.new()
	_jump_button.text = tr("JUMP!")
	_jump_button.add_theme_font_size_override("font_size", 48)
	_jump_button.custom_minimum_size = Vector2(380, 120)
	_jump_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_jump_button.position = Vector2(-190, -232)
	_jump_button.visible = false
	_jump_button.focus_mode = Control.FOCUS_NONE
	var jump_style := StyleBoxFlat.new()
	jump_style.bg_color = Color("#d7794e")
	jump_style.border_color = Color("#2b3746")
	jump_style.set_border_width_all(5)
	jump_style.set_corner_radius_all(30)
	jump_style.shadow_color = Color(0, 0, 0, 0.35)
	jump_style.shadow_size = 8
	jump_style.shadow_offset = Vector2(0, 4)
	_jump_button.add_theme_stylebox_override("normal", jump_style)
	var jump_hover := jump_style.duplicate() as StyleBoxFlat
	jump_hover.bg_color = Color("#e0996c")
	_jump_button.add_theme_stylebox_override("hover", jump_hover)
	_jump_button.add_theme_stylebox_override("pressed", jump_hover)
	_jump_button.add_theme_color_override("font_color", Color.WHITE)
	_jump_button.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.45))
	_jump_button.add_theme_constant_override("shadow_offset_x", 2)
	_jump_button.add_theme_constant_override("shadow_offset_y", 3)
	_jump_button.pressed.connect(jump)
	add_child(_jump_button)
	_audio = AudioStreamPlayer.new()
	_audio.bus = &"SFX"
	add_child(_audio)
	_loop_audio = AudioStreamPlayer.new()
	_loop_audio.bus = &"SFX"
	add_child(_loop_audio)




## Online drops cannot pause the shared match tree: the world keeps
## running, the hero is airborne/untouchable and the host holds the
## timer/waves until everyone has landed (see game.gd).
func start(player: GamePlayer, center: Vector2, online: bool = false,
		drop_radius: float = DROP_RADIUS) -> void:
	_online = online
	_drop_radius = drop_radius
	_player = player
	_center = center
	_base_zoom = player.camera.zoom
	_base_smoothing_enabled = player.camera.position_smoothing_enabled
	_base_smoothing_speed = player.camera.position_smoothing_speed
	# Wider route on huge maps (City): the old +-880 span at 14 s
	# scrolled the ground at ~48 screen px/s and read as lag.
	# 1300 keeps map borders out of frame at MAP_ZOOM on a phone
	# (city_map_test guards the geometry) and stays inside the
	# landing clamp, so auto-jump never snaps.
	var half_span := 1300.0 if _drop_radius > 1300.0 else 880.0
	_path_from = center + Vector2(-half_span, -half_span * 0.34)
	_path_to = center + Vector2(half_span, half_span * 0.34)
	_winter = WinterTheme.is_active()
	_reset_stick()
	phase = Phase.CUTSCENE
	_elapsed = 0.0
	_player.drop_phase = 1
	_player.drop_height_ratio = 1.0
	_player.global_position = _path_from
	_player.camera.zoom = Vector2(MAP_ZOOM, MAP_ZOOM)
	# The flight/parachute overlays are drawn assuming the hero is
	# exactly screen-centred. Camera position smoothing (speed 5)
	# lags behind the fast airborne movement, so the hero sprite
	# drifted away from the canopy/reticle drawn at screen centre
	# (spotted filming Short #3). Lock the camera to the hero for
	# the whole drop; combat smoothing returns on landing.
	_player.camera.position_smoothing_enabled = false
	_player.camera.reset_smoothing()
	if not _online:
		get_tree().paused = true
	_play("res://sounds/ui/menu_open.wav")
	_play_loop("res://sounds/br_plane.wav", -10.0)


func jump() -> void:
	if phase != Phase.FLIGHT or not is_instance_valid(_player):
		return
	phase = Phase.PARACHUTE
	_elapsed = 0.0
	_reset_stick()
	_jump_button.visible = false
	_player.drop_phase = 2
	_player.scale = Vector2(1.7, 1.7)
	# Snap any residual camera offset so the canopy drawn at screen
	# centre sits exactly over the hero from the first frame.
	_player.camera.reset_smoothing()
	_play("res://sounds/ui/dash.wav")
	_play_loop("res://sounds/br_wind.wav", -8.0)


func _play_loop(path: String, volume_db: float) -> void:
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_loop_audio.stream = stream
	_loop_audio.volume_db = volume_db
	_loop_audio.play()


func _play(path: String) -> void:
	var stream: AudioStream = load(path) as AudioStream
	if stream != null:
		_audio.stream = stream
		_audio.play()


## Idle joystick spot: the HUD movement joystick's ghost centre
## (zone 32% x 45% at the bottom-left, 24px margin), so the
## parachute stick sits exactly where the combat stick will
## reappear on landing.
func _stick_home() -> Vector2:
	return Vector2(size.x * 0.16 + 12.0, size.y * 0.775 - 12.0)


func _reset_stick() -> void:
	_touch_active = false
	_touch_dir = Vector2.ZERO
	_stick_touch_index = -1
	_stick_mouse = false
	_keyboard_dir = Vector2.ZERO
	_stick_base = _stick_home()


func _begin_stick(at: Vector2) -> void:
	# Floating base where the thumb lands, clamped so the whole
	# ring stays on screen; steering is the drag offset from
	# there, like the combat joystick. The old scheme measured
	# the finger's distance from screen centre with no visible
	# control at all, so on a phone there was nothing to grab.
	var pad: float = JOYSTICK_RADIUS + 16.0
	_stick_base = Vector2(clampf(at.x, pad, maxf(size.x - pad, pad)),
		clampf(at.y, pad, maxf(size.y - pad, pad)))
	_touch_active = true
	_touch_dir = joystick_vector(_stick_base, at)


func _plane_side_texture() -> Texture2D:
	return PLANE_SIDE_WINTER if _winter else PLANE_SIDE


func _plane_top_texture() -> Texture2D:
	return PLANE_TOP_WINTER if _winter else PLANE_TOP


func _input(event: InputEvent) -> void:
	if phase == Phase.CUTSCENE:
		if event is InputEventScreenTouch and event.pressed:
			_to_flight()
		elif event is InputEventMouseButton and event.pressed:
			_to_flight()
		elif event is InputEventKey and event.pressed:
			_to_flight()
		return
	if phase == Phase.PARACHUTE:
		if event is InputEventScreenTouch:
			if event.pressed and _stick_touch_index == -1 and not _stick_mouse:
				_stick_touch_index = event.index
				_begin_stick(event.position)
			elif not event.pressed and event.index == _stick_touch_index:
				_reset_stick()
		elif event is InputEventScreenDrag:
			if event.index == _stick_touch_index:
				_touch_dir = joystick_vector(_stick_base, event.position)
			elif _stick_touch_index == -1 and not _stick_mouse:
				# The finger that pressed JUMP is still down and
				# dragging: its press happened in the flight phase,
				# so adopt the drag as the stick instead of
				# ignoring it until the next touch.
				_stick_touch_index = event.index
				_begin_stick(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and _stick_touch_index == -1 and not _stick_mouse:
				_stick_mouse = true
				_begin_stick(event.position)
			elif not event.pressed and _stick_mouse:
				_reset_stick()
		elif event is InputEventMouseMotion:
			if _stick_mouse:
				_touch_dir = joystick_vector(_stick_base, event.position)
			elif _stick_touch_index == -1 \
					and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				_stick_mouse = true
				_begin_stick(event.position)


func _to_flight() -> void:
	if phase != Phase.CUTSCENE:
		return
	phase = Phase.FLIGHT
	_elapsed = 0.0
	_jump_button.visible = true


func _process(delta: float) -> void:
	if size != get_viewport_rect().size:
		size = get_viewport_rect().size
	if _player == null or phase == Phase.DONE:
		return
	_elapsed += delta
	match phase:
		Phase.CUTSCENE:
			if _elapsed >= CUTSCENE_SECONDS:
				_to_flight()
		Phase.FLIGHT:
			var t: float = clampf(_elapsed / FLIGHT_SECONDS, 0.0, 1.0)
			_player.global_position = _path_from.lerp(_path_to, t)
			if t >= 1.0:
				jump()
		Phase.PARACHUTE:
			_keyboard_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			var dir: Vector2 = _keyboard_dir
			if dir.length_squared() < 0.01 and _touch_active:
				dir = _touch_dir
			var drift: Vector2 = (_path_to - _path_from).normalized() * DRIFT_SPEED
			var pos: Vector2 = _player.global_position + (dir * STEER_SPEED + drift) * delta
			var offset: Vector2 = pos - _center
			if offset.length() > _drop_radius:
				pos = _center + offset.normalized() * _drop_radius
			_player.global_position = pos
			var t: float = clampf(_elapsed / PARACHUTE_SECONDS, 0.0, 1.0)
			var eased: float = 1.0 - pow(1.0 - t, 2.0)
			var zoom: float = lerpf(MAP_ZOOM, _base_zoom.x, eased)
			_player.camera.zoom = Vector2(zoom, zoom)
			var s: float = lerpf(1.7, 1.0, eased)
			_player.scale = Vector2(s, s)
			_player.drop_height_ratio = 1.0 - eased
			if t >= 1.0:
				_land()
	queue_redraw()


func _land() -> void:
	phase = Phase.DONE
	if not is_instance_valid(_player):
		if not _online:
			get_tree().paused = false
		queue_free()
		return
	_player.camera.zoom = _base_zoom
	# Restore combat camera smoothing, snapped to the hero first so
	# re-enabling it does not swing the view back from a stale point.
	_player.camera.reset_smoothing()
	_player.camera.position_smoothing_speed = _base_smoothing_speed
	_player.camera.position_smoothing_enabled = _base_smoothing_enabled
	_player.scale = Vector2.ONE
	_player.velocity = Vector2.ZERO
	_player.drop_height_ratio = 0.0
	_player.drop_phase = 0
	_player.grant_landing_shield(LANDING_SHIELD_SECONDS)
	_loop_audio.stop()
	_spawn_landing_fx()
	if not _online:
		get_tree().paused = false
	landed.emit()
	queue_free()


## Dust burst, thud and a floating "Landing shield!" label. Spawned in
## the world (not as our children) so they survive queue_free().
func _spawn_landing_fx() -> void:
	var world: Node = _player.get_parent()
	if world == null:
		return
	var dust := CPUParticles2D.new()
	dust.global_position = _player.global_position + Vector2(0, 18)
	dust.amount = 26
	dust.lifetime = 0.55
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.direction = Vector2(0, -1)
	dust.spread = 80.0
	dust.initial_velocity_min = 60.0
	dust.initial_velocity_max = 170.0
	dust.gravity = Vector2(0, 260)
	dust.scale_amount_min = 3.0
	dust.scale_amount_max = 6.0
	dust.color = Color(0.843, 0.792, 0.659, 0.8)
	world.add_child(dust)
	dust.emitting = true
	dust.finished.connect(dust.queue_free)
	var thud := AudioStreamPlayer.new()
	thud.bus = &"SFX"
	thud.stream = load("res://sounds/br_land.wav") as AudioStream
	world.add_child(thud)
	thud.play()
	thud.finished.connect(thud.queue_free)
	var label := Label.new()
	label.text = tr("Landing shield!")
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color("#abe1e9"))
	label.add_theme_color_override("font_outline_color", Color(0.25, 0.15, 0.07, 0.55))
	label.add_theme_constant_override("outline_size", 8)
	label.position = _player.global_position + Vector2(-110, -96)
	world.add_child(label)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 56.0, 1.4)
	tween.tween_property(label, "modulate:a", 0.0, 1.4).set_delay(0.35)
	tween.chain().tween_callback(label.queue_free)


## Ground shadow under the parachute: small/faint high up, big/dark low.
static func shadow_radius(t: float) -> float:
	return lerpf(26.0, 62.0, clampf(t, 0.0, 1.0))


static func shadow_alpha(t: float) -> float:
	return lerpf(0.12, 0.42, clampf(t, 0.0, 1.0))


func _draw() -> void:
	match phase:
		Phase.CUTSCENE:
			_draw_cutscene()
		Phase.FLIGHT:
			_draw_flight()
		Phase.PARACHUTE:
			_draw_parachute()


func _cutscene_hill_y(x_fraction: float) -> float:
	return size.y * 0.9 - sin(x_fraction * PI) * size.y * 0.13


func _draw_cutscene() -> void:
	# Sky bands, sun (moon + stars in winter), drifting clouds,
	# island silhouette far below, chunky plane. Winter matches
	# the menu/map dressing: twilight sky, snow ground with firs
	# and a snowman, falling snow -- never green grass.
	var bands: Array[Color] = [Color("#539dbf"), Color("#73b5d4"),
		Color("#a2d4e5"), Color("#c6eaf0")]
	if _winter:
		bands = [Color("#2f4e6d"), Color("#4a7196"),
			Color("#7fb0cc"), Color("#a2d4e5")]
	# 48 interpolated bands: 4 hard stripes read as steps in the
	# darker winter sky.
	for i: int in 48:
		var band_t: float = float(i) / 47.0
		var seg: float = band_t * float(bands.size() - 1)
		var band_color: Color = bands[mini(int(seg), bands.size() - 2)].lerp(
			bands[mini(int(seg) + 1, bands.size() - 1)], seg - floorf(seg))
		draw_rect(Rect2(0, size.y * i / 48.0, size.x, size.y / 48.0 + 2), band_color)
	if _winter:
		for i: int in 40:
			var sx: float = fmod(float(i) * 173.0 + 61.0, size.x)
			var sy: float = fmod(float(i) * 97.0 + 23.0, size.y * 0.55)
			var twinkle: float = 0.35 + 0.65 * absf(sin(_elapsed * 1.7 + float(i) * 1.3))
			draw_circle(Vector2(sx, sy), 2.2, Color(1, 1, 1, 0.75 * twinkle))
		# Crescent moon where the summer sun sits.
		var moon := Vector2(size.x * 0.84, size.y * 0.16)
		draw_circle(moon, 68, Color(0.85, 0.93, 0.98, 0.18))
		draw_circle(moon, 50, Color("#eef6fa"))
		draw_circle(moon + Vector2(24, -12), 44, bands[0].lerp(bands[1], 0.35))
	else:
		draw_circle(Vector2(size.x * 0.84, size.y * 0.16), 52, Color("#e1b868"))
		draw_circle(Vector2(size.x * 0.84, size.y * 0.16), 68, Color(0.89, 0.784, 0.408, 0.25))
	for i: int in 7:
		var cx: float = fmod(float(i) * 263.0 - _elapsed * (36.0 + i * 7.0), size.x + 320.0) - 160.0
		var cy: float = size.y * (0.12 + 0.11 * float(i % 4))
		_draw_cloud(Vector2(cx, cy), 0.7 + 0.16 * float(i % 3))
	# Island far below.
	var island := PackedVector2Array()
	for i: int in 25:
		var x: float = size.x * float(i) / 24.0
		island.append(Vector2(x, _cutscene_hill_y(float(i) / 24.0)))
	island.append(Vector2(size.x, size.y))
	island.append(Vector2(0, size.y))
	draw_colored_polygon(island, cutscene_ground_color(_winter))
	if _winter:
		# Blue snow shade under the crest + soft drifts, so the
		# hill reads as snow volume, not a white void.
		var shade := PackedVector2Array()
		for i: int in 25:
			var x: float = size.x * float(i) / 24.0
			shade.append(Vector2(x, _cutscene_hill_y(float(i) / 24.0) + size.y * 0.045))
		shade.append(Vector2(size.x, size.y))
		shade.append(Vector2(0, size.y))
		draw_colored_polygon(shade, Color("#c8e1eb"))
		for i: int in 6:
			var fx: float = 0.08 + 0.16 * float(i)
			var drift := Vector2(size.x * fx, _cutscene_hill_y(fx) + size.y * 0.085)
			# Flattened ellipses: round white circles read as bubbles.
			for part: Array in [[Vector2.ZERO, 74.0], [Vector2(66, 10), 52.0]]:
				var centre: Vector2 = drift + (part[0] as Vector2)
				var rx: float = float(part[1])
				var ellipse := PackedVector2Array()
				for k: int in 24:
					var a: float = TAU * float(k) / 24.0
					ellipse.append(centre + Vector2(cos(a) * rx, sin(a) * rx * 0.30))
				draw_colored_polygon(ellipse, Color(1, 1, 1, 0.38))
		draw_polyline(island, cutscene_ground_outline(_winter), 5.0)
		# Decorated firs + snowman standing on the crest.
		for spot: Array in [[0.14, 128.0], [0.30, 94.0], [0.66, 112.0], [0.84, 144.0]]:
			var fx2: float = float(spot[0])
			var tree_h: float = float(spot[1])
			var tree_w: float = tree_h * 0.72
			var base := Vector2(size.x * fx2, _cutscene_hill_y(fx2) + 6.0)
			draw_texture_rect(WinterTheme.CHRISTMAS_TREE,
				Rect2(base.x - tree_w * 0.5, base.y - tree_h, tree_w, tree_h), false)
		var snowman_base := Vector2(size.x * 0.47, _cutscene_hill_y(0.47) + 8.0)
		draw_texture_rect(WinterTheme.SNOWMAN,
			Rect2(snowman_base.x - 40.0, snowman_base.y - 112.0, 80.0, 112.0), false)
	else:
		draw_polyline(island, cutscene_ground_outline(_winter), 5.0)
	# Plane flies left -> right, large in frame, bobbing and tilting.
	var t: float = clampf(_elapsed / CUTSCENE_SECONDS, 0.0, 1.0)
	var plane_w: float = cutscene_plane_width(size.x)
	var pos := Vector2(
		lerpf(-plane_w * 0.55, size.x + plane_w * 0.55, t),
		size.y * 0.45 + sin(_elapsed * 2.1) * 12.0)
	_draw_plane_side(pos, plane_w)
	if _winter:
		# Snowfall in front of the plane, like the match overlay.
		for i: int in 70:
			var speed: float = 55.0 + fmod(float(i) * 37.0, 70.0)
			var fx3: float = fmod(float(i) * 211.0 + sin(_elapsed * 0.9 + float(i)) * 26.0, size.x)
			var fy: float = fmod(float(i) * 149.0 + _elapsed * speed, size.y)
			draw_circle(Vector2(fx3, fy), 2.0 + fmod(float(i) * 13.0, 2.6),
				Color(1, 1, 1, 0.8))


func _draw_cloud(at: Vector2, scale_factor: float) -> void:
	var white := Color(1, 1, 1, 0.92)
	draw_circle(at, 34 * scale_factor, white)
	draw_circle(at + Vector2(38, 6) * scale_factor, 26 * scale_factor, white)
	draw_circle(at + Vector2(-38, 8) * scale_factor, 24 * scale_factor, white)
	draw_circle(at + Vector2(4, 14) * scale_factor, 28 * scale_factor, white)


func _draw_plane_side(at: Vector2, plane_w: float) -> void:
	var tex_size: Vector2 = _plane_side_texture().get_size()
	var plane_h: float = plane_w * tex_size.y / tex_size.x
	var tilt: float = sin(_elapsed * 1.7) * 0.028
	# Exhaust puffs trailing behind/below the nose, expanding and fading.
	var exhaust := at + Vector2(plane_w * 0.3, plane_h * 0.22)
	for i: int in 8:
		var age: float = fmod(_elapsed * 0.9 + float(i) / 8.0, 1.0)
		var puff := exhaust + Vector2(-age * plane_w * 0.62, age * plane_h * 0.3
			+ sin(_elapsed * 3.0 + float(i)) * 4.0)
		draw_circle(puff, lerpf(7.0, 30.0, age), Color(1, 1, 1, 0.34 * (1.0 - age)))
	# Wingtip contrail.
	var tip := at + Vector2(plane_w * 0.47, -plane_h * 0.13)
	for i: int in 6:
		var age2: float = float(i) / 6.0
		draw_circle(tip + Vector2(-age2 * plane_w * 0.7, age2 * 14.0),
			lerpf(4.0, 13.0, age2), Color(1, 1, 1, 0.4 * (1.0 - age2)))
	# Motion-blur ghosts trailing behind: the cutscene plane crosses
	# ~11 viewport px per frame, and a sharp sprite at that step
	# strobes. Fading copies at previous positions smooth it out.
	for g: int in PLANE_GHOSTS:
		var back: float = float(g + 1) * plane_w * 0.035
		draw_set_transform(at + Vector2(-back, sin((_elapsed - 0.03 * float(g + 1)) * 2.1) * 12.0
			- sin(_elapsed * 2.1) * 12.0), tilt, Vector2.ONE)
		draw_texture_rect(_plane_side_texture(),
			Rect2(-plane_w * 0.5, -plane_h * 0.5, plane_w, plane_h), false,
			Color(1, 1, 1, 0.16 - 0.04 * float(g)))
	draw_set_transform(at, tilt, Vector2.ONE)
	draw_texture_rect(_plane_side_texture(),
		Rect2(-plane_w * 0.5, -plane_h * 0.5, plane_w, plane_h), false)
	# Separate animated propeller over the spinner: translucent blur
	# disc (seen edge-on, so squashed), two spinning blades, hub.
	var prop_at := Vector2((SIDE_PROP_ANCHOR.x - 0.5) * plane_w,
		(SIDE_PROP_ANCHOR.y - 0.5) * plane_h)
	var prop_r: float = plane_h * 0.44
	draw_set_transform(at + prop_at.rotated(tilt), tilt, Vector2(0.2, 1.0))
	draw_circle(Vector2.ZERO, prop_r, Color(0.106, 0.165, 0.235, 0.15))
	draw_arc(Vector2.ZERO, prop_r, 0, TAU, 40, Color(0.106, 0.165, 0.235, 0.35), 3.0)
	var angle: float = prop_angle(_elapsed)
	for g: int in PROP_GHOSTS + 1:
		var ghost_angle: float = angle - float(g) * 0.38
		var alpha: float = 0.8 if g == 0 else 0.28 - 0.07 * float(g)
		for k: int in 2:
			var dir := Vector2.from_angle(ghost_angle + PI * float(k))
			draw_line(-dir * prop_r * 0.96, dir * prop_r * 0.96,
				Color(0.094, 0.157, 0.227, alpha), plane_h * 0.045)
			if g == 0:
				draw_circle(dir * prop_r * 0.92, plane_h * 0.032, Color("#d7794e"))
	draw_set_transform(at, tilt, Vector2.ONE)
	draw_circle(prop_at, plane_h * 0.05, Color("#d7794e"))
	draw_arc(prop_at, plane_h * 0.05, 0, TAU, 24, Color("#2b3746"), 3.0)
	# Pulsing red beacon on the cabin roof + white tail strobe.
	var beacon := Vector2(plane_w * 0.17, -plane_h * 0.17)
	var level: float = beacon_level(_elapsed)
	if level > 0.03:
		draw_circle(beacon, 26.0 * level + 6.0, Color(0.867, 0.329, 0.294, 0.4 * level))
		draw_circle(beacon, 7.0, Color(0.89, 0.439, 0.408, 0.95))
	if strobe_on(_elapsed):
		var tail := Vector2(-plane_w * 0.47, -plane_h * 0.06)
		draw_circle(tail, 30.0, Color(1, 1, 1, 0.45))
		draw_circle(tail, 8.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_flight() -> void:
	# Map view: world is visible under us; draw path + top-down plane.
	if _player == null:
		return
	var from_screen: Vector2 = _world_to_screen(_path_from)
	var to_screen: Vector2 = _world_to_screen(_path_to)
	# 24 plain dots (was 42 dots + 42 outline arcs redrawn every
	# frame): same dotted route, ~70 fewer draw calls per frame.
	var steps: int = 24
	for i: int in steps:
		var p: Vector2 = from_screen.lerp(to_screen, float(i) / float(steps))
		if p.x < -20.0 or p.y < -20.0 or p.x > size.x + 20.0 or p.y > size.y + 20.0:
			continue
		draw_circle(p, 5.0, Color(1, 1, 1, 0.8))
	var plane_at: Vector2 = _world_to_screen(_player.global_position)
	var heading: float = (_path_to - _path_from).angle()
	# Rotating dashed reticle: this spot is where you land if you jump.
	var reticle_r: float = flight_wingspan() * 0.58
	for i: int in 12:
		var a0: float = _elapsed * 0.7 + TAU * float(i) / 12.0
		draw_arc(plane_at, reticle_r, a0, a0 + TAU / 24.0, 12,
			Color(0.89, 0.784, 0.408, 0.75), 5.0)
	_draw_plane_top(plane_at, heading)

func _world_to_screen(world: Vector2) -> Vector2:
	# Camera is centered on the player at MAP_ZOOM during flight.
	return size * 0.5 + (world - _player.global_position) * MAP_ZOOM


func _draw_plane_top(at: Vector2, heading: float) -> void:
	var tex_size: Vector2 = _plane_top_texture().get_size()
	var s: float = flight_wingspan() / tex_size.y
	var bob: float = 1.0 + sin(_elapsed * 2.3) * 0.015
	# Gentle bank: wingspan squashes a touch as the plane rolls.
	var bank: float = 1.0 - 0.05 * (0.5 + 0.5 * sin(_elapsed * 1.9))
	var rect := Rect2(-tex_size * 0.5, tex_size)
	var fwd := Vector2.from_angle(heading)
	# Exhaust puffs streaming from the tail.
	for i: int in 8:
		var age: float = fmod(_elapsed * 0.8 + float(i) / 8.0, 1.0)
		var puff: Vector2 = at - fwd * (120.0 + age * 230.0) \
			+ fwd.orthogonal() * sin(_elapsed * 2.6 + float(i) * 1.7) * 10.0 * age
		draw_circle(puff, lerpf(6.0, 26.0, age), Color(1, 1, 1, 0.3 * (1.0 - age)))
	# Soft shadow on the ground far below, offset from the plane.
	draw_set_transform(at + Vector2(34, 48), heading, Vector2(s, s * bank) * bob)
	draw_texture_rect(_plane_top_texture(), rect, false, Color(0, 0, 0, 0.2))
	# The plane itself, drawn in texture-pixel coordinates.
	draw_set_transform(at, heading, Vector2(s, s * bank) * bob)
	draw_texture_rect(_plane_top_texture(), rect, false)
	# Separate animated propeller at the nose: blur disc + 2 blades.
	var prop_at := Vector2((TOP_PROP_ANCHOR.x - 0.5) * tex_size.x, 0.0)
	var prop_r: float = tex_size.y * 0.19
	draw_circle(prop_at, prop_r, Color(0.106, 0.165, 0.235, 0.14))
	draw_arc(prop_at, prop_r, 0, TAU, 40, Color(0.106, 0.165, 0.235, 0.3), 5.0)
	var angle: float = prop_angle(_elapsed)
	for g: int in PROP_GHOSTS + 1:
		var ghost_angle: float = angle - float(g) * 0.38
		var alpha: float = 0.8 if g == 0 else 0.28 - 0.07 * float(g)
		for k: int in 2:
			var dir := Vector2.from_angle(ghost_angle + PI * float(k))
			draw_line(prop_at - dir * prop_r * 0.96, prop_at + dir * prop_r * 0.96,
				Color(0.094, 0.157, 0.227, alpha), 17.0)
			if g == 0:
				draw_circle(prop_at + dir * prop_r * 0.9, 13.0, Color("#d7794e"))
	draw_circle(prop_at, 19.0, Color("#d7794e"))
	draw_arc(prop_at, 19.0, 0, TAU, 24, Color("#2b3746"), 5.0)
	# Navigation lights: red left wingtip, green right, white tail strobe.
	var pulse: float = 0.55 + 0.45 * sin(_elapsed * 5.0)
	var wing_x: float = tex_size.x * 0.04
	draw_circle(Vector2(wing_x, -tex_size.y * 0.48), 30.0,
		Color(0.867, 0.322, 0.282, 0.4 * pulse))
	draw_circle(Vector2(wing_x, -tex_size.y * 0.48), 11.0, Color(0.882, 0.404, 0.369))
	draw_circle(Vector2(wing_x, tex_size.y * 0.48), 30.0,
		Color(0.373, 0.867, 0.282, 0.4 * pulse))
	draw_circle(Vector2(wing_x, tex_size.y * 0.48), 11.0, Color(0.451, 0.882, 0.369))
	if strobe_on(_elapsed):
		draw_circle(Vector2(-tex_size.x * 0.49, 0), 36.0, Color(1, 1, 1, 0.45))
		draw_circle(Vector2(-tex_size.x * 0.49, 0), 12.0, Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_parachute() -> void:
	# Player is screen-centered (camera follows); canopy above the hero.
	var sway: float = sin(_elapsed * 2.4) * 16.0
	var hero := size * 0.5
	# Ground shadow + landing ring below the hero, growing as we descend.
	var descend_t: float = clampf(_elapsed / PARACHUTE_SECONDS, 0.0, 1.0)
	var shadow_at: Vector2 = hero + Vector2(sway * 0.4, 92)
	var shadow_r: float = shadow_radius(descend_t)
	var ellipse := PackedVector2Array()
	for i: int in 28:
		var a: float = TAU * float(i) / 28.0
		ellipse.append(shadow_at + Vector2(cos(a) * shadow_r, sin(a) * shadow_r * 0.38))
	draw_colored_polygon(ellipse, Color(0, 0, 0, shadow_alpha(descend_t)))
	draw_arc(shadow_at, shadow_r + 10.0, 0, TAU, 40, Color(0.89, 0.784, 0.408, 0.35 + 0.5 * descend_t), 4.0)
	var canopy_center := hero + Vector2(sway, -150)
	var radius: float = 118.0
	var stripes: Array[Color] = [Color("#d7794e"), Color("#f4f6f8"), Color("#d76554"), Color("#f4f6f8"), Color("#d7794e")]
	var segments: int = 24
	for i: int in segments:
		var a0: float = PI + PI * float(i) / float(segments)
		var a1: float = PI + PI * float(i + 1) / float(segments)
		var stripe: Color = stripes[mini(int(float(i) / float(segments) * stripes.size()), stripes.size() - 1)]
		draw_colored_polygon(PackedVector2Array([
			canopy_center,
			canopy_center + Vector2(cos(a0), sin(a0) * 0.62) * radius,
			canopy_center + Vector2(cos(a1), sin(a1) * 0.62) * radius]), stripe)
	for i: int in 5:
		var a: float = PI + PI * float(i) / 4.0
		var edge: Vector2 = canopy_center + Vector2(cos(a), sin(a) * 0.62) * radius
		draw_line(edge, hero + Vector2(0, -18), Color(0.157, 0.224, 0.29, 0.8), 3.0)
	_draw_steering_joystick()


## The one control under the parachute: a big visible joystick,
## same look/size/spot as the combat movement joystick. Idle it
## pulses with direction ticks so it reads as "grab and steer";
## held, the knob follows the thumb (or WASD/arrows on desktop).
func _draw_steering_joystick() -> void:
	var base: Vector2 = _stick_base if _touch_active else _stick_home()
	var steer: Vector2 = _keyboard_dir if _keyboard_dir.length_squared() > 0.01 \
		else _touch_dir
	var active: bool = _touch_active or steer.length_squared() > 0.01
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 3.2)
	draw_circle(base + Vector2(0, 4), JOYSTICK_RADIUS + 4.0,
		Color(0.012, 0.024, 0.031, 0.32))
	draw_circle(base, JOYSTICK_RADIUS,
		Color(0.039, 0.063, 0.078, 0.44 if active else 0.30 + 0.10 * pulse))
	draw_arc(base, JOYSTICK_RADIUS, 0.0, TAU, 64,
		Color(0.561, 0.729, 0.808, 0.9 if active else 0.55 + 0.3 * pulse), 4.0, true)
	if not active:
		# Four direction ticks: this stick steers the descent.
		for i: int in 4:
			var dir := Vector2.from_angle(TAU * float(i) / 4.0)
			var tip: Vector2 = base + dir * (JOYSTICK_RADIUS - 14.0)
			var side: Vector2 = dir.orthogonal() * 13.0
			draw_colored_polygon(PackedVector2Array([
				tip, tip - dir * 24.0 + side, tip - dir * 24.0 - side]),
				Color(0.882, 0.953, 0.976, 0.55 + 0.35 * pulse))
	var knob: Vector2 = base + steer.limit_length(1.0) * JOYSTICK_RADIUS * 0.56
	draw_circle(knob, JOYSTICK_KNOB_RADIUS, Color(0.882, 0.953, 0.976, 0.95))
	draw_arc(knob, JOYSTICK_KNOB_RADIUS, 0.0, TAU, 48,
		Color(0.169, 0.306, 0.373, 0.95), 3.0, true)
	# Parachute glyph on the knob: this stick flies the canopy.
	draw_arc(knob + Vector2(0, 2), 17.0, PI, TAU, 20, Color("#d76554"), 5.0, true)
	draw_line(knob + Vector2(-16, 2), knob + Vector2(0, 16), Color("#2b3746"), 3.0)
	draw_line(knob + Vector2(16, 2), knob + Vector2(0, 16), Color("#2b3746"), 3.0)
	draw_circle(knob + Vector2(0, 17), 4.5, Color("#2b3746"))
