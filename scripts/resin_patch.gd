extends Area2D
class_name ResinPatch

## Sticky resin puddle left by the fictional tar bomb. The puddle is a
## pre-rendered 4-frame animated texture (bubbling resin, baked gloss);
## the old version rebuilt its blob polygon and bubbles with vector draw
## calls every frame and lagged on the phone. Per-frame work now is just
## the intro scale and the fade-out alpha. Regenerate the sheet with
## tools/generate_tar_bomb_sprites.py.

const PUDDLE_SHEET_PATH: String = "res://sprites/effects/resin_puddle_sheet.png"
const FRAME_SIZE: int = 256
const FRAME_COUNT: int = 4
const ANIMATION_FPS: float = 5.0
# Puddle edge inside the 256 px texture frames.
const TEXTURE_RADIUS: float = 104.0

static var _cached_frames: SpriteFrames = null

@export var radius: float = 92.0
@export var duration: float = 6.0
@export var slow_multiplier: float = 0.55
var _remaining: float = 0.0
var _affected: Dictionary = {}
var _age: float = 0.0
var _entered_bodies: Dictionary = {}
var _fade_started: bool = false
var _sprite: AnimatedSprite2D

func _ready() -> void:
	_remaining = duration
	_age = 0.0
	# The detonation owns the landing sound; the puddle itself is silent.
	add_to_group("resin_patch")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = true
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "PuddleSprite"
	_sprite.sprite_frames = _puddle_frames()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)
	_sprite.play("bubble")
	_update_visual()


func remaining_seconds() -> float:
	return maxf(0.0, _remaining)


func _process(delta: float) -> void:
	_remaining -= delta
	_age += delta
	if _remaining <= 0.65 and not _fade_started:
		_fade_started = true
		UISoundManager.play_ui_sound("menu_close.wav")
	_update_visual()
	if _remaining <= 0.0:
		queue_free()


func _update_visual() -> void:
	if _sprite == null:
		return
	var intro: float = clampf(_age / 0.32, 0.0, 1.0)
	var fade: float = clampf(_remaining / 0.65, 0.0, 1.0)
	var draw_scale: float = lerpf(0.35, 1.0, ease(intro, 0.65))
	# A gentle breathing pulse while someone is stuck in the resin.
	if not _entered_bodies.is_empty():
		draw_scale *= 1.0 + sin(_age * 5.0) * 0.02
	_sprite.scale = Vector2.ONE * (radius / TEXTURE_RADIUS) * draw_scale
	_sprite.modulate.a = fade


static func _puddle_frames() -> SpriteFrames:
	if _cached_frames != null:
		return _cached_frames
	var sheet: Texture2D = load(PUDDLE_SHEET_PATH) as Texture2D
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("bubble")
	frames.set_animation_speed("bubble", ANIMATION_FPS)
	frames.set_animation_loop("bubble", true)
	if sheet != null:
		for index: int in range(FRAME_COUNT):
			var frame_texture := AtlasTexture.new()
			frame_texture.atlas = sheet
			frame_texture.region = Rect2i(index * FRAME_SIZE, 0,
				FRAME_SIZE, FRAME_SIZE)
			frames.add_frame("bubble", frame_texture)
	else:
		push_warning("Resin puddle sheet is missing: " + PUDDLE_SHEET_PATH)
	_cached_frames = frames
	return frames


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("add_resin_slow") and not _affected.has(body.get_instance_id()):
		var id: int = get_instance_id()
		_affected[body.get_instance_id()] = weakref(body)
		body.call("add_resin_slow", id, slow_multiplier)
		_entered_bodies[body.get_instance_id()] = true
		UISoundManager.play_ui_sound("hit.wav")

func _on_body_exited(body: Node2D) -> void:
	_remove_affected(body.get_instance_id())

func _remove_affected(instance_id: int) -> void:
	if not _affected.has(instance_id):
		return
	var ref: WeakRef = _affected[instance_id]
	var body: Object = ref.get_ref()
	if body != null and is_instance_valid(body) and body.has_method("remove_resin_slow"):
		body.call("remove_resin_slow", get_instance_id())
	_affected.erase(instance_id)
	_entered_bodies.erase(instance_id)

func _exit_tree() -> void:
	for instance_id: int in _affected.keys():
		_remove_affected(int(instance_id))
