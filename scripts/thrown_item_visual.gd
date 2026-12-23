extends Node2D
class_name GameThrownItemVisual

signal landed(world_position: Vector2)

## The blast warning ring is a pre-rendered texture sprite, not vector
## arcs rebuilt every frame: the old dashed ring (22 arc segments plus
## fill, redrawn 60x/s during the flight) was part of the tar-bomb lag
## on the phone. The dashed boundary in the texture sits at r=114 of
## 256 px, scaled so it marks the exact damage radius. Regenerate with
## tools/generate_tar_bomb_sprites.py.

const WARNING_RING_PATH: String = "res://sprites/effects/blast_warning_ring.png"
const RING_TEXTURE_RADIUS: float = 114.0

@onready var item_sprite: Sprite2D = $Sprite2D

var blast_radius: float = 0.0

var _start_position: Vector2 = Vector2.ZERO
var _target_position: Vector2 = Vector2.ZERO
var _elapsed: float = 0.0
var _flight_time: float = 0.48
var _ring_sprite: Sprite2D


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
	if blast_radius > 0.0:
		_ring_sprite = Sprite2D.new()
		_ring_sprite.name = "BlastWarningRing"
		_ring_sprite.texture = load(WARNING_RING_PATH) as Texture2D
		_ring_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_ring_sprite)
		_update_ring(0.0)
	set_process(true)
	return true


func target_position() -> Vector2:
	return _target_position


func _update_ring(progress: float) -> void:
	if _ring_sprite == null:
		return
	var pulse: float = 0.5 + 0.5 * sin(_elapsed * 18.0)
	_ring_sprite.position = _target_position - global_position
	_ring_sprite.rotation = _elapsed * 0.7
	var ring_scale: float = blast_radius / RING_TEXTURE_RADIUS
	_ring_sprite.scale = Vector2.ONE * ring_scale * (1.0 + pulse * 0.015)
	_ring_sprite.modulate.a = 0.72 + progress * 0.28


func _process(delta: float) -> void:
	_elapsed += delta
	var progress: float = clampf(_elapsed / _flight_time, 0.0, 1.0)
	var arc: float = sin(progress * PI)
	global_position = _start_position.lerp(_target_position, progress)
	item_sprite.position = Vector2(0.0, -arc * 42.0)
	item_sprite.scale = Vector2.ONE * (0.78 + arc * 0.48)
	item_sprite.z_index = roundi(arc * 12.0)
	_update_ring(progress)
	if progress >= 1.0:
		set_process(false)
		landed.emit(_target_position)
		queue_free()
