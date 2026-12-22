class_name BrDrop
extends Control
## Battle Royale entry: plane cutscene -> flight over the island with a
## JUMP button -> steerable parachute descent -> normal BR fight.
## Drawn in-engine (no video) so Web/APK stay light. The match tree is
## paused during the drop (single player), so waves/zone/timer wait.

signal landed

enum Phase { CUTSCENE, FLIGHT, PARACHUTE, DONE }

const CUTSCENE_SECONDS := 3.2
const FLIGHT_SECONDS := 14.0
const PARACHUTE_SECONDS := 6.0
const MAP_ZOOM := 0.38
const STEER_SPEED := 270.0
const DRIFT_SPEED := 55.0
const DROP_RADIUS := 1120.0
const LANDING_SHIELD_SECONDS := 2.5

var phase: int = Phase.CUTSCENE
var _online: bool = false
var _player: GamePlayer
var _center: Vector2 = Vector2.ZERO
var _path_from: Vector2
var _path_to: Vector2
var _elapsed: float = 0.0
var _base_zoom: Vector2 = Vector2(1.5, 1.5)
var _touch_dir: Vector2 = Vector2.ZERO
var _touch_active: bool = false

var _title: Label
var _hint: Label
var _jump_button: Button
var _audio: AudioStreamPlayer
var _loop_audio: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Child of a CanvasLayer: anchors alone leave size at zero, so pin
	# the rect to the viewport explicitly (also re-checked in _process).
	set_anchors_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _make_label(54, 92.0)
	_hint = _make_label(28, -178.0)
	_jump_button = Button.new()
	_jump_button.text = tr("JUMP!")
	_jump_button.add_theme_font_size_override("font_size", 40)
	_jump_button.custom_minimum_size = Vector2(300, 92)
	_jump_button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_jump_button.position = Vector2(-150, -210)
	_jump_button.visible = false
	_jump_button.pressed.connect(jump)
	add_child(_jump_button)
	_audio = AudioStreamPlayer.new()
	_audio.bus = &"SFX"
	add_child(_audio)
	_loop_audio = AudioStreamPlayer.new()
	_loop_audio.bus = &"SFX"
	add_child(_loop_audio)


func _make_label(font_size: int, y: float) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.position.y = y if y >= 0.0 else 0.0
	if y < 0.0:
		label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		label.position.y = y
	add_child(label)
	return label


## Online drops cannot pause the shared match tree: the world keeps
## running, the hero is airborne/untouchable and the host holds the
## timer/waves until everyone has landed (see game.gd).
func start(player: GamePlayer, center: Vector2, online: bool = false) -> void:
	_online = online
	_player = player
	_center = center
	_base_zoom = player.camera.zoom
	_path_from = center + Vector2(-880, -300)
	_path_to = center + Vector2(880, 300)
	phase = Phase.CUTSCENE
	_elapsed = 0.0
	_player.drop_phase = 1
	_player.drop_height_ratio = 1.0
	_player.global_position = _path_from
	_player.camera.zoom = Vector2(MAP_ZOOM, MAP_ZOOM)
	_title.text = tr("Battle Royale")
	_hint.text = tr("Tap to skip")
	if not _online:
		get_tree().paused = true
	_play("res://sounds/ui/menu_open.wav")
	_play_loop("res://sounds/br_plane.wav", -10.0)


func jump() -> void:
	if phase != Phase.FLIGHT or not is_instance_valid(_player):
		return
	phase = Phase.PARACHUTE
	_elapsed = 0.0
	_jump_button.visible = false
	_player.drop_phase = 2
	_player.scale = Vector2(1.7, 1.7)
	_title.text = ""
	_hint.text = tr("Steer with WASD / drag — land anywhere!")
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
			_touch_active = event.pressed
			if not event.pressed:
				_touch_dir = Vector2.ZERO
		elif event is InputEventScreenDrag:
			_touch_dir = ((event.position - size * 0.5) / 260.0).limit_length(1.0)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch_active = event.pressed
			if not event.pressed:
				_touch_dir = Vector2.ZERO
		elif event is InputEventMouseMotion and _touch_active:
			_touch_dir = ((event.position - size * 0.5) / 260.0).limit_length(1.0)


func _to_flight() -> void:
	if phase != Phase.CUTSCENE:
		return
	phase = Phase.FLIGHT
	_elapsed = 0.0
	_title.text = tr("Pick your landing spot!")
	_hint.text = ""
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
			var dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			if dir.length_squared() < 0.01 and _touch_active:
				dir = _touch_dir
			var drift: Vector2 = (_path_to - _path_from).normalized() * DRIFT_SPEED
			var pos: Vector2 = _player.global_position + (dir * STEER_SPEED + drift) * delta
			var offset: Vector2 = pos - _center
			if offset.length() > DROP_RADIUS:
				pos = _center + offset.normalized() * DROP_RADIUS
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
	_player.scale = Vector2.ONE
	_player.velocity = Vector2.ZERO
	_player.drop_height_ratio = 0.0
	_player.drop_phase = 0
	_player.grant_landing_shield(LANDING_SHIELD_SECONDS)
	_hint.text = ""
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
	dust.color = Color(0.85, 0.8, 0.65, 0.8)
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
	label.add_theme_color_override("font_color", Color("#7df9ff"))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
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


func _draw_cutscene() -> void:
	# Sky bands, sun, drifting clouds, island silhouette, chunky plane.
	var bands: Array[Color] = [Color("#2e7fd9"), Color("#4aa3e8"), Color("#79c4f2"), Color("#a8dcf7")]
	for i: int in bands.size():
		draw_rect(Rect2(0, size.y * i / bands.size(), size.x, size.y / bands.size() + 2), bands[i])
	draw_circle(Vector2(size.x * 0.84, size.y * 0.16), 52, Color("#ffd94d"))
	draw_circle(Vector2(size.x * 0.84, size.y * 0.16), 68, Color(1, 0.85, 0.3, 0.25))
	for i: int in 7:
		var cx: float = fmod(float(i) * 263.0 - _elapsed * (36.0 + i * 7.0), size.x + 320.0) - 160.0
		var cy: float = size.y * (0.12 + 0.11 * float(i % 4))
		_draw_cloud(Vector2(cx, cy), 0.7 + 0.16 * float(i % 3))
	# Island far below.
	var island := PackedVector2Array()
	for i: int in 25:
		var x: float = size.x * float(i) / 24.0
		var y: float = size.y * 0.9 - sin(float(i) / 24.0 * PI) * size.y * 0.13
		island.append(Vector2(x, y))
	island.append(Vector2(size.x, size.y))
	island.append(Vector2(0, size.y))
	draw_colored_polygon(island, Color("#3f9e4d"))
	draw_polyline(island, Color("#2c7a38"), 5.0)
	# Plane flies left -> right with a gentle bob.
	var t: float = clampf(_elapsed / CUTSCENE_SECONDS, 0.0, 1.0)
	var pos := Vector2(lerpf(-260.0, size.x + 260.0, t), size.y * 0.42 + sin(_elapsed * 2.2) * 14.0)
	_draw_plane_side(pos, 1.0)


func _draw_cloud(at: Vector2, scale_factor: float) -> void:
	var white := Color(1, 1, 1, 0.92)
	draw_circle(at, 34 * scale_factor, white)
	draw_circle(at + Vector2(38, 6) * scale_factor, 26 * scale_factor, white)
	draw_circle(at + Vector2(-38, 8) * scale_factor, 24 * scale_factor, white)
	draw_circle(at + Vector2(4, 14) * scale_factor, 28 * scale_factor, white)


func _draw_plane_side(at: Vector2, s: float) -> void:
	var body := Color("#f4f6f8")
	var accent := Color("#ff8c2e")
	var dark := Color("#22304a")
	# Tail fin + wing behind body.
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-150, -18) * s, at + Vector2(-196, -86) * s,
		at + Vector2(-128, -84) * s, at + Vector2(-104, -24) * s]), accent)
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-6, 16) * s, at + Vector2(-64, 84) * s,
		at + Vector2(-8, 88) * s, at + Vector2(52, 22) * s]), Color("#d7dee8"))
	# Fuselage: chunky rounded capsule.
	draw_circle(at + Vector2(-140, 0) * s, 34 * s, body)
	draw_circle(at + Vector2(140, 0) * s, 38 * s, body)
	draw_rect(Rect2(at + Vector2(-140, -38) * s, Vector2(280, 76) * s), body)
	draw_rect(Rect2(at + Vector2(-140, 14) * s, Vector2(280, 16) * s), accent)
	# Nose + cockpit + windows.
	draw_circle(at + Vector2(150, -6) * s, 30 * s, accent)
	for i: int in 6:
		draw_circle(at + Vector2(-96 + i * 38, -14) * s, 11 * s, Color("#7fd4f7"))
		draw_arc(at + Vector2(-96 + i * 38, -14) * s, 11 * s, 0, TAU, 20, dark, 3.0 * s)
	# Propeller blur at the nose.
	var spin: float = _elapsed * 40.0
	for i: int in 3:
		var dir := Vector2.from_angle(spin + TAU * float(i) / 3.0)
		draw_line(at + Vector2(182, 0) * s - dir * 46 * s, at + Vector2(182, 0) * s + dir * 46 * s, Color(0.15, 0.2, 0.3, 0.55), 7.0 * s)
	draw_circle(at + Vector2(182, 0) * s, 10 * s, dark)
	# Speed lines.
	for i: int in 4:
		var y: float = at.y + (-52.0 + i * 34.0) * s
		draw_line(Vector2(at.x - 300 * s, y), Vector2(at.x - 215 * s, y), Color(1, 1, 1, 0.5), 5.0 * s)


func _draw_flight() -> void:
	# Map view: world is visible under us; draw path + top-down plane.
	if _player == null:
		return
	var from_screen: Vector2 = _world_to_screen(_path_from)
	var to_screen: Vector2 = _world_to_screen(_path_to)
	var steps: int = 42
	for i: int in steps:
		var p: Vector2 = from_screen.lerp(to_screen, float(i) / float(steps))
		draw_circle(p, 4.0, Color(1, 1, 1, 0.75))
	var plane_at: Vector2 = _world_to_screen(_player.global_position)
	var heading: float = (_path_to - _path_from).angle()
	_draw_plane_top(plane_at, heading)
	# Landing marker under the plane.
	draw_arc(plane_at + Vector2(0, 64), 26, 0, TAU, 32, Color("#ffd94d"), 5.0)
	draw_line(plane_at + Vector2(0, 30), plane_at + Vector2(0, 50), Color("#ffd94d"), 5.0)


func _world_to_screen(world: Vector2) -> Vector2:
	# Camera is centered on the player at MAP_ZOOM during flight.
	return size * 0.5 + (world - _player.global_position) * MAP_ZOOM


func _draw_plane_top(at: Vector2, heading: float) -> void:
	var fwd := Vector2.from_angle(heading)
	var side := fwd.orthogonal()
	var body := Color("#f4f6f8")
	var accent := Color("#ff8c2e")
	# Wings + tail.
	draw_colored_polygon(PackedVector2Array([
		at + fwd * 6 - side * 92, at + fwd * 6 + side * 92,
		at - fwd * 22 + side * 92, at - fwd * 22 - side * 92]), accent)
	draw_colored_polygon(PackedVector2Array([
		at - fwd * 62 - side * 40, at - fwd * 62 + side * 40,
		at - fwd * 82 + side * 40, at - fwd * 82 - side * 40]), accent)
	# Fuselage.
	draw_colored_polygon(PackedVector2Array([
		at + fwd * 86, at + side * 17, at - fwd * 78, at - side * 17]), body)
	draw_circle(at + fwd * 52, 13, Color("#7fd4f7"))
	draw_circle(at + fwd * 86, 9, accent)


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
	draw_arc(shadow_at, shadow_r + 10.0, 0, TAU, 40, Color(1, 0.85, 0.3, 0.35 + 0.5 * descend_t), 4.0)
	var canopy_center := hero + Vector2(sway, -150)
	var radius: float = 118.0
	var stripes: Array[Color] = [Color("#ff8c2e"), Color("#f4f6f8"), Color("#ff5252"), Color("#f4f6f8"), Color("#ff8c2e")]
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
		draw_line(edge, hero + Vector2(0, -18), Color(0.15, 0.2, 0.3, 0.8), 3.0)
	# Altitude bar on the right.
	var t: float = clampf(_elapsed / PARACHUTE_SECONDS, 0.0, 1.0)
	var bar := Rect2(size.x - 54, size.y * 0.25, 18, size.y * 0.5)
	draw_rect(bar, Color(0, 0, 0, 0.35))
	draw_rect(Rect2(bar.position + Vector2(0, bar.size.y * t), Vector2(bar.size.x, bar.size.y * (1.0 - t))), Color("#7ee787"))
