class_name WinterSnowfall
extends Control
## Screen-space snowfall + a twinkling garland along the top edge, used
## as a mouse-transparent overlay on every menu screen during the winter
## event (and, garland-free, over the match HUD).
##
## Flakes and bulbs are MultiMesh instances of one soft-dot texture:
## the whole snowfall is one draw call and the garland another, so the
## winter menu stays at the summer menu's draw-call budget (the owner
## already had a laggy menu once; winter must not bring it back).

var flake_count: int = 110
var show_garland: bool = true
var flake_alpha: float = 0.95

const BULB_COLORS: Array[Color] = [
	Color("da7162"), Color("e2b773"), Color("83c1d5"),
	Color("e59e87"), Color("95cb7d"), Color("e1975b"),
]
const SWAGS: int = 3
const BULBS_PER_SWAG: int = 13

var _time: float = 0.0
var _dot: ImageTexture
# x fraction, y fraction, fall speed px/s, size px, sway phase, depth.
var _flakes: Array[Array] = []
var _snow_mesh: MultiMesh
var _bulb_mesh: MultiMesh


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_dot = _make_dot_texture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	for i in range(flake_count):
		var depth: float = rng.randf()
		_flakes.append([
			rng.randf(), rng.randf(),
			lerpf(28.0, 95.0, depth), lerpf(3.0, 9.0, depth),
			rng.randf_range(0.0, TAU), depth,
		])
	_snow_mesh = _make_multimesh(flake_count)
	for i in range(_flakes.size()):
		var depth: float = _flakes[i][5]
		_snow_mesh.set_instance_color(i,
			Color(1, 1, 1, flake_alpha * lerpf(0.35, 0.95, depth)))
	if show_garland:
		_bulb_mesh = _make_multimesh(SWAGS * BULBS_PER_SWAG)
		_place_bulbs()
	resized.connect(_place_bulbs)


func _make_multimesh(count: int) -> MultiMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var mesh := MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.mesh = quad
	mesh.instance_count = count
	var instance := MultiMeshInstance2D.new()
	instance.multimesh = mesh
	instance.texture = _dot
	add_child(instance)
	return mesh


func _process(delta: float) -> void:
	_time += delta
	if size.x < 50.0 or size.y < 50.0:
		return
	for i in range(_flakes.size()):
		var flake: Array = _flakes[i]
		var fall: float = fposmod(
			flake[1] * (size.y + 40.0) + _time * flake[2],
			size.y + 40.0) - 20.0
		var x: float = size.x * flake[0] \
			+ sin(_time * (0.7 + flake[5]) + flake[4]) \
				* (8.0 + 14.0 * flake[5]) \
			+ _time * 6.0
		x = fposmod(x, size.x + 40.0) - 20.0
		var s: float = flake[3]
		_snow_mesh.set_instance_transform_2d(i,
			Transform2D(0.0, Vector2(s, s), 0.0, Vector2(x, fall)))
	if _bulb_mesh != null:
		for i in range(SWAGS * BULBS_PER_SWAG):
			var twinkle: float = 0.55 + 0.45 * sin(
				_time * 3.2 + float(i) * 1.7)
			var color: Color = BULB_COLORS[i % BULB_COLORS.size()]
			_bulb_mesh.set_instance_color(i,
				Color(color, 0.45 + 0.55 * twinkle))


func _place_bulbs() -> void:
	if _bulb_mesh == null or size.x < 50.0:
		return
	for swag in range(SWAGS):
		var x0: float = size.x * float(swag) / float(SWAGS)
		var x1: float = size.x * float(swag + 1) / float(SWAGS)
		for i in range(BULBS_PER_SWAG):
			var t: float = (float(i) + 0.5) / float(BULBS_PER_SWAG)
			var pos := Vector2(lerpf(x0, x1, t),
				6.0 + sin(t * PI) * 44.0 + 7.0)
			_bulb_mesh.set_instance_transform_2d(
				swag * BULBS_PER_SWAG + i,
				Transform2D(0.0, Vector2(11, 11), 0.0, pos))
	queue_redraw()


func _make_dot_texture() -> ImageTexture:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d: float = Vector2(x - 15.5, y - 15.5).length() / 15.5
			var a: float = clampf(1.0 - d * d, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(image)


func _draw() -> void:
	# Only the garland wire is canvas-drawn (3 polylines); bulbs and
	# snow are the MultiMeshes above.
	if not show_garland or size.x < 50.0:
		return
	for swag in range(SWAGS):
		var x0: float = size.x * float(swag) / float(SWAGS)
		var x1: float = size.x * float(swag + 1) / float(SWAGS)
		var points := PackedVector2Array()
		for i in range(25):
			var t: float = float(i) / 24.0
			points.append(Vector2(lerpf(x0, x1, t),
				6.0 + sin(t * PI) * 44.0))
		draw_polyline(points, Color(0.086, 0.29, 0.098, 0.9), 3.0, true)
