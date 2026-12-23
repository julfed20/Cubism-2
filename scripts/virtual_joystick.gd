extends Control
class_name ScreenJoystick

## Floating movement joystick with a dedicated touch activation zone.

@export var radius: float = 92.0
@export var knob_radius: float = 36.0
@export var deadzone: float = 0.12
@export var zone_margin: float = 24.0
@export_range(0.25, 0.75, 0.01) var zone_width_ratio: float = 0.32
@export_range(0.35, 0.9, 0.01) var zone_height_ratio: float = 0.45

signal value_changed(direction: Vector2)

signal aim_position_changed(screen_position: Vector2)

## Tap-and-hold on the playfield fires toward the tap point (twin-stick
## style): pressing starts firing, dragging re-aims, releasing stops.
signal aim_fire_changed(held: bool, screen_position: Vector2)

var value: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _aim_touch_index: int = -1
var _mouse_active: bool = false
var _base_position: Vector2


func _ready() -> void:
	add_to_group("virtual_joystick")
	set_controls_enabled(SettingsManager.mobile_controls_enabled())
	if not SettingsManager.control_mode_changed.is_connected(_on_control_mode_changed):
		SettingsManager.control_mode_changed.connect(_on_control_mode_changed)
	_base_position = _zone_rect().get_center()
	queue_redraw()


func set_controls_enabled(enabled: bool) -> void:
	visible = enabled
	mouse_filter = Control.MOUSE_FILTER_PASS if enabled else Control.MOUSE_FILTER_IGNORE
	if not enabled:
		_touch_index = -1
		if _aim_touch_index != -1:
			aim_fire_changed.emit(false, Vector2.ZERO)
		_aim_touch_index = -1
		_mouse_active = false
		_reset_value()
	queue_redraw()


func _on_control_mode_changed(_mode: String) -> void:
	set_controls_enabled(SettingsManager.mobile_controls_enabled())


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


## Idle ghost: a faint base+knob at the zone centre shows where the
## movement thumb goes before the first touch (it used to be invisible
## until touched, so new players tapped the playfield and only fired).
## Real on-screen centre of the idle ghost base, for the tutorial
## spotlight hole (a viewport-ratio guess landed beside it on phones).
func ghost_center_global() -> Vector2:
	return global_position + _zone_rect().get_center()


func is_ghost_visible() -> bool:
	return visible and not is_input_active() and SettingsManager.mobile_controls_enabled()


func _draw() -> void:
	if not is_input_active():
		if is_ghost_visible():
			var ghost_center: Vector2 = _zone_rect().get_center()
			draw_circle(ghost_center, radius, Color(0.039, 0.063, 0.078, 0.16))
			draw_arc(ghost_center, radius, 0.0, TAU, 64, Color(0.561, 0.729, 0.808, 0.30), 3.0, true)
			draw_circle(ghost_center, knob_radius, Color(0.882, 0.953, 0.976, 0.28))
			draw_arc(ghost_center, knob_radius, 0.0, TAU, 48, Color(0.169, 0.306, 0.373, 0.35), 3.0, true)
		return
	var outer_color := Color(0.039, 0.063, 0.078, 0.58)
	var ring_color := Color(0.561, 0.729, 0.808, 0.82)
	var knob_color := Color(0.882, 0.953, 0.976, 0.9)
	draw_circle(_base_position, radius + 4.0, Color(0.012, 0.024, 0.031, 0.32))
	draw_circle(_base_position, radius, outer_color)
	draw_arc(_base_position, radius, 0.0, TAU, 64, ring_color, 3.0, true)
	draw_circle(_base_position + value * radius * 0.62, knob_radius, knob_color)
	draw_arc(_base_position + value * radius * 0.62, knob_radius, 0.0, TAU, 48, Color(0.169, 0.306, 0.373, 0.95), 3.0, true)


func _gui_input(event: InputEvent) -> void:
	if not SettingsManager.mobile_controls_enabled():
		return
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local_position := _to_local_position(touch.position)
		if touch.pressed and _touch_index == -1 and is_position_in_zone(touch.position):
			_touch_index = touch.index
			_begin_at_position(local_position)
			accept_event()
		elif touch.pressed and _aim_touch_index == -1 and _is_aim_position_allowed(touch.position):
			_aim_touch_index = touch.index
			_emit_aim_position(touch.position)
			aim_fire_changed.emit(true, touch.position)
			accept_event()
		elif not touch.pressed and touch.index == _touch_index:
			_touch_index = -1
			_reset_value()
			accept_event()
		elif not touch.pressed and touch.index == _aim_touch_index:
			_aim_touch_index = -1
			aim_fire_changed.emit(false, touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_set_value_from_position(_to_local_position(drag.position))
			accept_event()
		elif drag.index == _aim_touch_index and _is_aim_position_allowed(drag.position):
			_emit_aim_position(drag.position)
	elif event is InputEventMouseButton:
		# Phones may synthesize mouse events for the same finger already driving
		# the joystick. Do not reinterpret those events as a separate aim pointer.
		if _touch_index != -1 or _aim_touch_index != -1:
			return
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index != MOUSE_BUTTON_LEFT:
			return
		var screen_position: Vector2 = get_viewport().get_mouse_position()
		if mouse_button.pressed and not _mouse_active and _touch_index == -1 and is_position_in_zone(screen_position):
			_mouse_active = true
			_begin_at_position(_to_local_position(screen_position))
			accept_event()
		elif not mouse_button.pressed and _mouse_active:
			_mouse_active = false
			_reset_value()
			accept_event()
		elif mouse_button.pressed and not _mouse_active and _is_aim_position_allowed(screen_position):
			_emit_aim_position(screen_position)
			aim_fire_changed.emit(true, screen_position)
			accept_event()
		elif not mouse_button.pressed:
			aim_fire_changed.emit(false, screen_position)
	elif event is InputEventMouseMotion:
		if _touch_index != -1:
			return
		var screen_position: Vector2 = get_viewport().get_mouse_position()
		if _mouse_active:
			_set_value_from_position(_to_local_position(screen_position))
			accept_event()


func is_input_active() -> bool:
	return _touch_index != -1 or _mouse_active


func is_position_in_zone(p_position: Vector2) -> bool:
	return _zone_rect().has_point(_to_local_position(p_position))


func get_touch_index() -> int:
	return _touch_index


func _emit_aim_position(screen_position: Vector2) -> void:
	# The movement finger and touches over HUD buttons never update aim.
	aim_position_changed.emit(screen_position)


func _is_aim_position_allowed(screen_position: Vector2) -> bool:
	var local_position: Vector2 = _to_local_position(screen_position)
	# Tap-to-fire works over the whole playfield (tap the zombie wherever it
	# is); only the movement-joystick zone and HUD controls are excluded.
	if is_position_in_zone(screen_position):
		return false
	var root: Node = get_parent()
	if root == null:
		return true
	for child: Node in root.get_children():
		if child == self or not child is Control:
			continue
		var control: Control = child as Control
		if not control.is_visible_in_tree():
			continue
		# Labels default to MOUSE_FILTER_IGNORE, but a tap on HUD text
		# (weapon/ammo/coins) is a tap on the HUD, not on the playfield.
		if control.mouse_filter == Control.MOUSE_FILTER_IGNORE and not control is Label:
			continue
		var point_in_control: Vector2 = control.get_global_transform_with_canvas().affine_inverse() * screen_position
		if Rect2(Vector2.ZERO, control.size).has_point(point_in_control):
			return false
	return true


func _begin_at_position(p_position: Vector2) -> void:
	_base_position = _clamp_base_position(p_position)
	_set_value_from_position(p_position)


func _set_value_from_position(p_position: Vector2) -> void:
	var offset: Vector2 = p_position - _base_position
	if offset.length() > radius:
		offset = offset.normalized() * radius
	var next_value: Vector2 = offset / radius
	if next_value.length() < deadzone:
		next_value = Vector2.ZERO
	if next_value.distance_squared_to(value) > 0.000001:
		value = next_value
		value_changed.emit(value)
	queue_redraw()


func _reset_value() -> void:
	_base_position = _zone_rect().get_center()
	if value == Vector2.ZERO:
		queue_redraw()
		return
	value = Vector2.ZERO
	value_changed.emit(value)
	queue_redraw()


func _clamp_base_position(p_position: Vector2) -> Vector2:
	var zone := _zone_rect()
	var padding := Vector2(radius + zone_margin, radius + zone_margin)
	var min_position := zone.position + padding
	var max_position := zone.end - padding
	return Vector2(
		clampf(p_position.x, min_position.x, max_position.x),
		clampf(p_position.y, min_position.y, max_position.y)
	)


func _zone_rect() -> Rect2:
	var zone_size := Vector2(size.x * zone_width_ratio, size.y * zone_height_ratio)
	return Rect2(Vector2(zone_margin, size.y - zone_size.y - zone_margin), zone_size)


func _to_local_position(p_position: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p_position
