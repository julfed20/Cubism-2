extends Node2D
class_name GameThrownItemVisual

signal landed(world_position: Vector2)

@onready var item_sprite: Sprite2D = $Sprite2D

var blast_radius: float = 0.0

var _start_position: Vector2 = Vector2.ZERO
var _target_position: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _flight_time: float = 0.48


func launch(item_id: String, start_position: Vector2, target_position: Vector2,
		p_blast_radius: float = 0.0) -> bool:
	var item_data: Dictionary = ItemDB.get_item(item_id)
	var sprite_path: String = str(item_data.get("sprite", ""))
	if sprite_path.is_empty() or not ResourceLoader.exists(sprite_path):
		push_warning("Thrown item sprite not found: %s" % item_id)
		return false
	var texture: Texture2D = load(sprite_path) as Texture2D
	if texture == null:
		push_warning("Could not load thrown item sprite: %s" % sprite_path)
		return false
	item_sprite.texture = texture
	item_sprite.visible = true
	item_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_start_position = start_position
	_target_position = target_position
	blast_radius = clampf(p_blast_radius, 0.0, 420.0) if is_finite(p_blast_radius) else 0.0
	_elapsed = 0.0
	global_position = start_position
	# The warning ring belongs on the ground; the flying sprite rises above it.
	z_index = -1 if blast_radius > 0.0 else 0
	set_process(true)
	queue_redraw()
	return true


func target_position() -> Vector2:
	return _target_position


func _draw() -> void:
	if blast_radius <= 0.0:
		return
	var center: Vector2 = _target_position - global_position
	var progress: float = clampf(_elapsed / _flight_time, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 18.0)
	draw_circle(center, blast_radius,
		Color(0.851, 0.349, 0.188, 0.10 + progress * 0.15 + pulse * 0.035))
	# Dashed boundary at the exact damage radius: everyone can read who is
	# inside the blast before the bomb lands.
	var segments: int = 22
	for index: int in range(segments):
		if index % 2 == 1:
			continue
		var start_angle: float = TAU * float(index) / float(segments) + _elapsed * 0.7
		var end_angle: float = TAU * float(index + 1) / float(segments) + _elapsed * 0.7
		draw_arc(center, blast_radius, start_angle, end_angle, 8,
			Color(0.165, 0.063, 0.035, 0.72), 8.0, true)
		draw_arc(center, blast_radius, start_angle, end_angle, 8,
			Color(0.855, 0.506, 0.224, 0.92), 4.5, true)
	var resin_radius: float = minf(92.0, blast_radius * 0.78)
	draw_arc(center, resin_radius, 0.0, TAU, 56,
		Color(0.882, 0.749, 0.357, 0.42 + progress * 0.3), 2.5, true)
	var marker: float = 13.0 + pulse * 3.0
	draw_line(center + Vector2(-marker, 0), center + Vector2(marker, 0),
		Color(0.91, 0.843, 0.51, 0.95), 4.0, true)
	draw_line(center + Vector2(0, -marker), center + Vector2(0, marker),
		Color(0.91, 0.843, 0.51, 0.95), 4.0, true)


func _process(delta: float) -> void:
	_elapsed += delta
	var progress: float = clampf(_elapsed / _flight_time, 0.0, 1.0)
	var arc: float = sin(progress * PI)
	global_position = _start_position.lerp(_target_position, progress)
	item_sprite.position = Vector2(0.0, -arc * 42.0)
	item_sprite.scale = Vector2.ONE * (0.78 + arc * 0.48)
	item_sprite.z_index = roundi(arc * 12.0)
	if blast_radius > 0.0:
		queue_redraw()
	if progress >= 1.0:
		set_process(false)
		landed.emit(_target_position)
		queue_free()
