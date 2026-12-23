extends Control
## Living main-menu background (design v2): a small animated scene of the
## game world instead of a static splash. Day sky, slow parallax drift,
## blocky clouds, bobbing floating cube islands, rising cube sparkles,
## the hero and a zombie breathing on ledges at the sides, and a
## parachutist crossing the sky every ~26 s. The centre column stays
## calm behind a soft dark vignette so the buttons read first.
## Winter event (December-January, WinterTheme): the same scene at
## twilight -- aurora and stars, a moon, snow-capped islands and ledges,
## a decorated Christmas tree, a snowman, gifts, and Santa hats on the
## hero and the zombie. Snowfall + garland come from the WinterEvent
## overlay. Everything is procedural _draw() with the existing sprites:
## no shaders. The sky and centre vignette are cached gradient textures
## (one draw each, not 48 + 200 alpha rects), so the background can
## redraw every frame and the menu animation runs at a full 60 fps.
## Spot tables are constants: no per-frame array allocations in _draw.

const HERO_TEXTURE := preload("res://sprites/player.png")
const ZOMBIE_TEXTURE := preload("res://sprites/entities/zombie/zombie.png")

const SKY_TOP := Color("2865af")
const SKY_BOTTOM := Color("8fd4ee")
const FAR_ISLAND := Color(0.4, 0.58, 0.72, 0.30)
const GRASS := Color("70b957")
const GRASS_DARK := Color("4c9440")
const DIRT_LIGHT := Color("a9744a")
const DIRT_DARK := Color("7d5233")
const CLOUD := Color(0.94, 0.98, 1.0, 0.92)
const INK := Color(0.094, 0.141, 0.239)
# Winter palette.
const W_SKY_TOP := Color("10265c")
const W_SKY_BOTTOM := Color("79bde0")
const W_SNOW := Color("f4faff")
const W_SNOW_SHADE := Color("b9d9f2")
const W_DIRT_LIGHT := Color("8a6a58")
const W_DIRT_DARK := Color("5d4a52")
const W_SPRUCE := Color("17684e")
const W_SPRUCE_DARK := Color("0f4d3a")

const REDRAW_INTERVAL := 0.0 # redraw every frame: 60 fps menu animation

const FAR_SPOTS := [[0.10, 0.34, 150.0], [0.38, 0.20, 105.0], [0.66, 0.28, 130.0],
	[0.92, 0.42, 165.0], [0.24, 0.62, 120.0], [0.80, 0.66, 110.0]]
const CLOUD_FAR_SPOTS := [[0.06, 0.10, 1.15], [0.30, 0.06, 0.8], [0.55, 0.13, 1.0],
	[0.78, 0.07, 0.85], [0.95, 0.18, 1.2], [0.16, 0.26, 0.7], [0.88, 0.30, 0.75]]
const CLOUD_NEAR_SPOTS := [[-0.02, 0.44, 0.75], [1.01, 0.50, 0.85],
	[0.03, 0.74, 0.6], [0.98, 0.78, 0.65]]
const ISLAND_SPOTS := [
	[0.10, 0.225, 175.0, 0.0, true, false],
	[0.90, 0.21, 190.0, 2.1, false, true],
	[0.035, 0.52, 105.0, 4.0, false, false],
	[0.97, 0.47, 105.0, 1.2, false, false],
	[0.20, 0.12, 110.0, 3.3, false, false],
	[0.80, 0.10, 100.0, 5.1, false, false],
]

var _time: float = 0.0
var _sky_texture: GradientTexture2D
var _vignette_texture: GradientTexture1D
var _cloud_texture: ImageTexture
# Seeded sparkles: x fraction, y fraction, speed, size, phase.
var _sparkles: Array[Array] = []
var _winter: bool = false
var _star_texture: ImageTexture


func _ready() -> void:
	_winter = WinterTheme.is_active()
	_sky_texture = _make_sky_texture()
	_vignette_texture = _make_vignette_texture()
	_cloud_texture = _make_cloud_texture()
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	for i in range(12):
		# Keep sparkles mostly at the sides/top so the centre stays clean.
		var side := rng.randf()
		var x := rng.randf_range(0.02, 0.24) if side < 0.42 else \
			(rng.randf_range(0.76, 0.98) if side < 0.84 else rng.randf_range(0.3, 0.7))
		_sparkles.append([x, rng.randf(), rng.randf_range(10.0, 22.0),
			rng.randf_range(4.0, 9.0), rng.randf_range(0.0, TAU)])
	if _winter:
		_star_texture = _make_star_texture(rng)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw() # every frame: the menu animates at 60 fps


func _make_sky_texture() -> GradientTexture2D:
	# Same pow(t, 1.25) ramp the old 48-band loop drew, as gradient stops.
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in range(9):
		var t := float(i) / 8.0
		offsets.append(t)
		var top: Color = W_SKY_TOP if _winter else SKY_TOP
		var bottom: Color = W_SKY_BOTTOM if _winter else SKY_BOTTOM
		colors.append(top.lerp(bottom, pow(t, 1.25)))
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 512
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)
	return texture


func _make_vignette_texture() -> GradientTexture1D:
	# Same bell profile the old 200-strip loop drew: 0.26 * sin(t*PI)^1.6.
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in range(17):
		var t := float(i) / 16.0
		offsets.append(t)
		colors.append(Color(0.05, 0.14, 0.30, 0.26 * pow(sin(t * PI), 1.6)))
	gradient.offsets = offsets
	gradient.colors = colors
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	texture.width = 512
	return texture


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 50.0 or h < 50.0:
		return
	_draw_sky(w, h)
	if _winter:
		_draw_stars_and_aurora(w, h)
		_draw_moon(w, h)
	else:
		_draw_sun(w, h)
	_draw_far_islands(w, h)
	_draw_clouds(w, h, 5.0, 0.55, 0.75) # far layer, slow
	_draw_centre_vignette(w, h)
	_draw_islands(w, h)
	_draw_clouds(w, h, 13.0, 1.0, 1.0) # near layer, faster
	_draw_ledges(w, h)
	_draw_characters(w, h)
	_draw_sparkles(w, h)
	_draw_parachutist(w, h)


func _make_cloud_texture() -> ImageTexture:
	# The blocky cloud as one bitmap: 11 texture draws per frame instead
	# of 55 rects. Same stacked-block silhouette and shaded bottom band.
	var image := Image.create(228, 96, false, Image.FORMAT_RGBA8)
	var blocks := [
		Rect2i(0, 42, 228, 42), Rect2i(33, 18, 132, 33),
		Rect2i(81, 0, 75, 30), Rect2i(159, 21, 69, 30),
	]
	for block in blocks:
		image.fill_rect(block, Color.WHITE)
	image.fill_rect(Rect2i(0, 76, 228, 8), Color(0.72, 0.85, 0.96, 0.8))
	return ImageTexture.create_from_image(image)


func _draw_sky(w: float, h: float) -> void:
	draw_texture_rect(_sky_texture, Rect2(0, 0, w, h), false)


func _draw_sun(w: float, h: float) -> void:
	var center := Vector2(w * 0.045, h * 0.095)
	var pulse := 1.0 + 0.03 * sin(_time * 0.9)
	draw_circle(center, 78.0 * pulse, Color(1.0, 0.9, 0.55, 0.16))
	draw_circle(center, 44.0 * pulse, Color("ffd94d"))
	draw_arc(center, 44.0 * pulse, 0, TAU, 28, Color("e8a91c"), 5.0, true)
	# Slow rotating cube rays.
	for i in range(8):
		var angle := _time * 0.08 + TAU * float(i) / 8.0
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * 56.0, center + dir * 72.0,
			Color(1.0, 0.85, 0.4, 0.55), 7.0, true)


func _make_star_texture(rng: RandomNumberGenerator) -> ImageTexture:
	# 90 stars baked into one texture: one draw call, gentle global
	# twinkle via modulate instead of 90 rects a frame.
	var image := Image.create(1024, 384, false, Image.FORMAT_RGBA8)
	for i in range(90):
		var x: int = rng.randi_range(0, 1022)
		var y: int = rng.randi_range(0, 382)
		var size_px: int = 2 if rng.randf() < 0.75 else 3
		var alpha: float = rng.randf_range(0.35, 1.0)
		image.fill_rect(Rect2i(x, y, size_px, size_px),
			Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)


func _draw_stars_and_aurora(w: float, h: float) -> void:
	var twinkle: float = 0.82 + 0.18 * sin(_time * 1.8)
	draw_texture_rect(_star_texture, Rect2(0, 0, w, h * 0.55), false,
		Color(1, 1, 1, twinkle))
	# Aurora ribbons drifting over the top of the sky.
	var ribbons := [
		[Color(0.25, 1.0, 0.62, 0.16), 0.10, 0.0],
		[Color(0.30, 0.85, 1.0, 0.13), 0.16, 2.1],
	]
	for ribbon in ribbons:
		var points := PackedVector2Array()
		var lower := PackedVector2Array()
		for i in range(33):
			var t: float = float(i) / 32.0
			var y: float = h * ribbon[1] + sin(
				t * 9.0 + _time * 0.35 + ribbon[2]) * h * 0.035
			points.append(Vector2(w * t, y))
			lower.append(Vector2(w * t, y + h * 0.085
				+ sin(t * 7.0 + _time * 0.5 + ribbon[2]) * h * 0.02))
		lower.reverse()
		points.append_array(lower)
		draw_colored_polygon(points, ribbon[0])


func _draw_moon(w: float, h: float) -> void:
	var center := Vector2(w * 0.045, h * 0.095)
	var pulse := 1.0 + 0.02 * sin(_time * 0.9)
	draw_circle(center, 82.0 * pulse, Color(0.85, 0.92, 1.0, 0.14))
	draw_circle(center, 46.0 * pulse, Color("f2f6ff"))
	draw_circle(center + Vector2(20, -10), 40.0 * pulse,
		Color(W_SKY_TOP, 0.92))


func _draw_santa_hat(center: Vector2, width: float, tilt: float) -> void:
	# center = middle of the white trim; floppy red cone leaning right.
	draw_set_transform(center, tilt, Vector2.ONE)
	var u: float = width / 72.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 2) * u, Vector2(-6, -34) * u, Vector2(10, -38) * u,
		Vector2(26, -18) * u, Vector2(30, 2) * u]), Color("d82634"))
	draw_circle(Vector2(29, -14) * u, 10.0 * u, W_SNOW)
	draw_rect(Rect2(Vector2(-34, -4) * u, Vector2(68, 15) * u), W_SNOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_snowman(base: Vector2, height: float) -> void:
	var u: float = height / 92.0
	_draw_shadow(base, 30.0 * u, 0.0)
	draw_circle(base + Vector2(0, -20) * u, 27.0 * u, Color("eef6ff"))
	draw_circle(base + Vector2(0, -52) * u, 20.0 * u, W_SNOW)
	draw_circle(base + Vector2(0, -78) * u, 14.0 * u, Color.WHITE)
	# Scarf, carrot, coal.
	_draw_rounded(Rect2(base + Vector2(-15, -68) * u, Vector2(30, 10) * u),
		5.0 * u, Color("d82634"))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(0, -79) * u, base + Vector2(20, -75) * u,
		base + Vector2(0, -72) * u]), Color("f58220"))
	for eye in [Vector2(-5, -82), Vector2(5, -82)]:
		draw_circle(base + eye * u, 2.2 * u, INK)
	for button in [Vector2(0, -48), Vector2(0, -26)]:
		draw_circle(base + button * u, 2.6 * u, INK)
	draw_line(base + Vector2(-18, -52) * u, base + Vector2(-38, -68) * u,
		Color("6e4830"), 4.0 * u, true)
	draw_line(base + Vector2(18, -52) * u, base + Vector2(38, -70) * u,
		Color("6e4830"), 4.0 * u, true)


func _draw_gift(base: Vector2, size_px: float, box: Color) -> void:
	var rect := Rect2(base + Vector2(-size_px * 0.5, -size_px),
		Vector2(size_px, size_px))
	draw_rect(rect, box)
	draw_rect(Rect2(rect.position + Vector2(size_px * 0.4, 0),
		Vector2(size_px * 0.2, size_px)), Color("ffd440"))
	draw_rect(Rect2(rect.position + Vector2(-3, -7),
		Vector2(size_px + 6, 10)), box.lightened(0.18))
	draw_rect(Rect2(rect.position + Vector2(size_px * 0.4, -7),
		Vector2(size_px * 0.2, 10)), Color("ffd440"))

func _wrap_x(x: float, w: float, margin: float) -> float:
	return fposmod(x + margin, w + margin * 2.0) - margin


func _draw_far_islands(w: float, h: float) -> void:
	var drift := _time * 4.0
	for spot in FAR_SPOTS:
		var cx: float = _wrap_x(w * spot[0] - drift, w, 220.0)
		var cy: float = h * spot[1] + sin(_time * 0.35 + spot[0] * 20.0) * 5.0
		var iw: float = spot[2]
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - iw * 0.5, cy), Vector2(cx, cy - iw * 0.20),
			Vector2(cx + iw * 0.5, cy), Vector2(cx, cy + iw * 0.20)]), FAR_ISLAND)
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - iw * 0.5, cy), Vector2(cx + iw * 0.5, cy),
			Vector2(cx, cy + iw * 0.62)]), Color(FAR_ISLAND, 0.32))


func _draw_clouds(w: float, h: float, speed: float, alpha: float, scale: float) -> void:
	var drift := _time * speed
	var spots: Array = CLOUD_NEAR_SPOTS if speed > 10.0 else CLOUD_FAR_SPOTS
	for spot in spots:
		var cx: float = _wrap_x(w * spot[0] + drift, w, 260.0)
		var cy: float = h * spot[1] + sin(_time * 0.5 + spot[0] * 30.0) * 4.0
		_draw_blocky_cloud(Vector2(cx, cy), 54.0 * spot[2] * scale,
			Color(CLOUD, CLOUD.a * alpha))


func _draw_blocky_cloud(center: Vector2, unit: float, color: Color) -> void:
	# Chunky cube-cloud from the cached bitmap, tinted by layer alpha.
	var size := Vector2(3.8, 1.6) * unit
	draw_texture_rect(_cloud_texture,
		Rect2(center - Vector2(size.x * 0.5, size.y * 0.78), size), false, color)


func _draw_centre_vignette(w: float, h: float) -> void:
	# Soft bell-profile darkening behind the button column, no hard edges.
	var vw := minf(900.0, w)
	var x0 := (w - vw) * 0.5
	draw_texture_rect(_vignette_texture, Rect2(x0, 0, vw, h), false)


func _draw_islands(w: float, h: float) -> void:
	# x fraction, y fraction, width, bob phase, tree?, portal?
	for spot in ISLAND_SPOTS:
		var bob: float = sin(_time * 0.85 + spot[3]) * 11.0
		var sway: float = sin(_time * 0.4 + spot[3] * 1.7) * 7.0
		var center := Vector2(w * spot[0] + sway, h * spot[1] + bob)
		_draw_cube_island(center, spot[2], spot[4], spot[5])


func _draw_cube_island(center: Vector2, iw: float, tree: bool, portal: bool) -> void:
	var top_y := center.y
	var half := iw * 0.5
	var depth := iw * 0.24
	var left := Vector2(center.x - half, top_y)
	var right := Vector2(center.x + half, top_y)
	var back := Vector2(center.x, top_y - depth)
	var front := Vector2(center.x, top_y + depth)
	var tip := Vector2(center.x, top_y + iw * 0.56)
	# Tapered dirt underside (two faces), then grass/snow top.
	var dirt_l: Color = W_DIRT_LIGHT if _winter else DIRT_LIGHT
	var dirt_d: Color = W_DIRT_DARK if _winter else DIRT_DARK
	var top_l: Color = W_SNOW if _winter else GRASS
	var top_d: Color = W_SNOW_SHADE if _winter else GRASS_DARK
	draw_colored_polygon(PackedVector2Array([left, front, tip]), dirt_l)
	draw_colored_polygon(PackedVector2Array([front, right, tip]), dirt_d)
	if _winter and iw > 150.0:
		# Icicles hanging from the big islands' rims.
		for t in [0.3, 0.7]:
			var rim: Vector2 = left.lerp(front, t) if t < 0.5 \
				else front.lerp(right, t * 2.0 - 1.0)
			var len_px: float = iw * (0.10 + 0.05 * sin(t * 21.0))
			draw_colored_polygon(PackedVector2Array([
				rim + Vector2(-5, 0), rim + Vector2(5, 0),
				rim + Vector2(0, len_px)]), Color(0.82, 0.93, 1.0, 0.9))
	# One stepped notch line on the underside.
	draw_line(Vector2(lerpf(left.x + half * 0.25, center.x, 0.5),
			lerpf(top_y + depth * 0.4, tip.y, 0.5)),
		Vector2(center.x, lerpf(top_y + depth * 0.4, tip.y, 0.5) + depth * 0.35),
		Color(0, 0, 0, 0.16), 4.0)
	draw_colored_polygon(PackedVector2Array([left, back, front]), top_l)
	draw_colored_polygon(PackedVector2Array([back, right, front]), top_d)
	var outline := PackedVector2Array([left, back, right, front, left])
	draw_polyline(outline,
		Color(0.45, 0.68, 0.92, 0.65) if _winter
		else Color(0.16, 0.36, 0.16, 0.55), 4.0, true)
	# A few grass cubes / flowers on top (snow cubes + a gift in winter).
	for offset in [Vector2(-0.28, -0.05), Vector2(0.30, 0.02)]:
		var p: Vector2 = center + Vector2(offset.x * iw, offset.y * iw)
		if _winter:
			draw_rect(Rect2(p - Vector2(6, 10), Vector2(12, 11)), W_SNOW)
			draw_rect(Rect2(p - Vector2(6, 10), Vector2(12, 4)),
				Color.WHITE)
		else:
			draw_rect(Rect2(p - Vector2(5, 9), Vector2(10, 10)), GRASS_DARK)
			draw_rect(Rect2(p + Vector2(-4, -16), Vector2(8, 8)),
				Color("ffd94d"))
	if tree and _winter:
		_draw_christmas_tree(center + Vector2(-iw * 0.16, -depth * 0.30),
			iw * 0.78)
	elif tree:
		var trunk_base: Vector2 = center + Vector2(-iw * 0.16, -depth * 0.35)
		draw_rect(Rect2(trunk_base - Vector2(7, 44), Vector2(14, 46)), Color("7d5233"))
		for cube in [Vector2(-30, -84), Vector2(2, -102), Vector2(32, -82)]:
			var p: Vector2 = trunk_base + cube * (iw / 210.0)
			var cs := 40.0 * (iw / 210.0)
			draw_rect(Rect2(p - Vector2(cs, cs) * 0.5, Vector2(cs, cs)), GRASS_DARK)
			draw_rect(Rect2(p - Vector2(cs, cs) * 0.5, Vector2(cs, cs * 0.45)), GRASS)
	if portal:
		var pc: Vector2 = center + Vector2(-iw * 0.16, -depth * 0.25 - 36.0)
		var pulse := 0.75 + 0.25 * sin(_time * 2.1)
		for i in range(3):
			draw_arc(pc, 30.0 - float(i) * 8.0, _time * (0.7 + float(i) * 0.35),
				_time * (0.7 + float(i) * 0.35) + TAU * 0.82, 24,
				Color(0.45, 0.85, 1.0, (0.85 - float(i) * 0.22) * pulse)
				if _winter else
				Color(0.72, 0.5, 1.0, (0.85 - float(i) * 0.22) * pulse),
				6.0, true)
		draw_circle(pc, 7.0, Color(0.85, 0.95, 1.0, 0.8 * pulse)
			if _winter else Color(0.9, 0.8, 1.0, 0.8 * pulse))



func _draw_christmas_tree(base: Vector2, height: float) -> void:
	var u: float = height / 140.0
	draw_rect(Rect2(base + Vector2(-7, -20) * u, Vector2(14, 22) * u),
		Color("6e4830"))
	var tiers := [[-118.0, 26.0], [-88.0, 42.0], [-54.0, 56.0]]
	for tier in tiers:
		var top: Vector2 = base + Vector2(0, tier[0]) * u
		var half: float = tier[1] * u
		var bottom_y: float = base.y + (tier[0] + 46.0) * u
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x - half, bottom_y), top,
			Vector2(base.x, bottom_y)]), W_SPRUCE)
		draw_colored_polygon(PackedVector2Array([
			top, Vector2(base.x + half, bottom_y),
			Vector2(base.x, bottom_y)]), W_SPRUCE_DARK)
	# Ornaments + twinkling garland lights.
	var bulb_colors := [Color("ff5454"), Color("ffcd40"), Color("54beff"),
		Color("ff82c8"), Color("8cff96")]
	var k: int = 0
	for tier in tiers:
		for i in range(3):
			var t: float = 0.25 + 0.25 * float(i)
			var pos: Vector2 = base + Vector2(
				lerpf(-tier[1], tier[1], t),
				tier[0] + 18.0 + 20.0 * absf(t - 0.5) * 2.0) * u
			var twinkle: float = 0.55 + 0.45 * sin(_time * 3.4 + k * 1.6)
			var color: Color = bulb_colors[k % bulb_colors.size()]
			draw_circle(pos, 5.5 * u, Color(color, 0.7 + 0.3 * twinkle))
			k += 1
	# Gold star.
	var star_center: Vector2 = base + Vector2(0, -126) * u
	var star := PackedVector2Array()
	for i in range(10):
		var angle: float = -PI / 2.0 + float(i) * PI / 5.0
		var radius: float = (14.0 if i % 2 == 0 else 6.0) * u
		star.append(star_center + Vector2(cos(angle), sin(angle)) * radius)
	draw_circle(star_center, 20.0 * u, Color(1.0, 0.85, 0.3, 0.18))
	draw_colored_polygon(star, Color("ffd440"))
	_draw_gift(base + Vector2(38, 2) * u, 30.0 * u, Color("d82634"))
	_draw_gift(base + Vector2(-40, 2) * u, 24.0 * u, Color("2470c8"))

func _draw_ledges(w: float, h: float) -> void:
	# Blocky ground in the bottom corners; characters stand on the top
	# platform (its surface is at h - 96, matching _draw_characters).
	for side in [-1.0, 1.0]:
		var edge_x := 0.0 if side < 0.0 else w
		var steps := [[390.0, 46.0], [325.0, 96.0]]
		for step in steps:
			var sw: float = step[0]
			var top: float = h - step[1]
			var x := edge_x if side < 0.0 else edge_x - sw
			if _winter:
				draw_rect(Rect2(x, top, sw, h - top),
					W_DIRT_LIGHT if step[1] > 60.0 else W_DIRT_DARK)
				# Thick snow cap, wavy drift edge, icicles.
				draw_rect(Rect2(x, top, sw, 24.0), W_SNOW)
				var drift := PackedVector2Array()
				for i in range(9):
					drift.append(Vector2(x + sw * float(i) / 8.0,
						top + 24.0 + 9.0 * (0.5 + 0.5 * sin(
							float(i) * 2.3 + side))))
				drift.append(Vector2(x + sw, top + 20.0))
				drift.append(Vector2(x, top + 20.0))
				draw_colored_polygon(drift, W_SNOW)
				for i in range(3):
					var ix: float = x + sw * (float(i) + 0.5) / 3.0
					draw_colored_polygon(PackedVector2Array([
						Vector2(ix - 5, top + 30), Vector2(ix + 5, top + 30),
						Vector2(ix, top + 52 + 8.0 * sin(float(i) * 1.7))]),
						Color(0.82, 0.93, 1.0, 0.85))
			else:
				draw_rect(Rect2(x, top, sw, h - top),
					DIRT_LIGHT if step[1] > 60.0 else DIRT_DARK)
				draw_rect(Rect2(x, top, sw, 20.0), GRASS)
				draw_rect(Rect2(x, top + 20.0, sw, 7.0), GRASS_DARK)


func _draw_characters(w: float, h: float) -> void:
	var hero_h := clampf(h * 0.40, 230.0, 330.0)
	var hero_cx := clampf(w * 0.115, 125.0, 235.0)
	var hero_bob := sin(_time * 2.6) * 4.0 # breathing, ~2.4 s cycle
	var hero_base := h - 94.0 + hero_bob
	_draw_shadow(Vector2(hero_cx, h - 90.0), hero_h * 0.30, hero_bob)
	if _winter:
		_draw_snowman(Vector2(maxf(64.0, hero_cx - hero_h * 0.62), h - 92.0),
			hero_h * 0.52)
	draw_set_transform(Vector2(hero_cx, hero_base), sin(_time * 1.3) * 0.018, Vector2.ONE)
	draw_texture_rect(HERO_TEXTURE,
		Rect2(-hero_h * 0.5, -hero_h, hero_h, hero_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _winter:
		# Santa hat over the miner helmet + gifts at his feet.
		_draw_santa_hat(Vector2(hero_cx + hero_h * 0.05,
			hero_base - hero_h * 0.94), hero_h * 0.52, -0.10)
		_draw_gift(Vector2(hero_cx + hero_h * 0.42, h - 92.0), 44.0,
			Color("d82634"))
		_draw_gift(Vector2(hero_cx + hero_h * 0.58, h - 92.0), 32.0,
			Color("2470c8"))

	var zombie_h := clampf(h * 0.44, 250.0, 355.0)
	var zombie_w := zombie_h * 56.0 / 80.0
	var zombie_cx := w - clampf(w * 0.115, 125.0, 235.0)
	var zombie_bob := sin(_time * 2.2 + 1.4) * 5.0
	var zombie_base := h - 94.0 + zombie_bob
	_draw_shadow(Vector2(zombie_cx, h - 90.0), zombie_w * 0.42, zombie_bob)
	# Zombie sways/tilts like it is shambling in place.
	draw_set_transform(Vector2(zombie_cx, zombie_base),
		sin(_time * 2.2 + 1.4) * 0.052, Vector2.ONE)
	draw_texture_rect(ZOMBIE_TEXTURE,
		Rect2(-zombie_w * 0.5, -zombie_h, zombie_w, zombie_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _winter:
		_draw_santa_hat(Vector2(zombie_cx + zombie_w * 0.06,
			zombie_base - zombie_h * 0.97), zombie_w * 0.78,
			sin(_time * 2.2 + 1.4) * 0.052 - 0.08)
		_draw_gift(Vector2(zombie_cx - zombie_w * 0.55, h - 92.0), 38.0,
			Color("1d9e6c"))


func _draw_shadow(center: Vector2, radius: float, bob: float) -> void:
	var squash := 1.0 - bob * 0.012
	draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, radius * squash, Color(0.05, 0.16, 0.10, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sparkles(w: float, h: float) -> void:
	var count: int = 6 if _winter else _sparkles.size()
	for sparkle in _sparkles.slice(0, count):
		var rise: float = fposmod(sparkle[1] * h - _time * sparkle[2], h + 30.0) - 15.0
		var x: float = w * sparkle[0] + sin(_time * 1.4 + sparkle[4]) * 9.0
		var twinkle: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 3.0 + sparkle[4] * 3.0))
		var s: float = sparkle[3]
		var diamond := PackedVector2Array([
			Vector2(x, rise - s), Vector2(x + s * 0.62, rise),
			Vector2(x, rise + s), Vector2(x - s * 0.62, rise)])
		draw_colored_polygon(diamond,
			Color(0.85, 0.95, 1.0, 0.8 * twinkle) if _winter
			else Color(1.0, 0.94, 0.65, 0.75 * twinkle))


func _draw_parachutist(w: float, h: float) -> void:
	# One hero under a parachute crosses the sky every 26 s (first pass
	# starts almost immediately so the menu feels alive at once).
	var cycle := fposmod(_time + 25.2, 26.0)
	if cycle > 10.0:
		return
	var t := cycle / 10.0
	var x := lerpf(-90.0, w + 90.0, t)
	var y := h * 0.16 + sin(t * PI) * h * 0.05 + sin(_time * 2.0) * 6.0
	var sway: float = sin(_time * 1.8) * 0.10
	draw_set_transform(Vector2(x, y), sway, Vector2.ONE)
	# Canopy: striped half-dome.
	var canopy := PackedVector2Array()
	for i in range(17):
		var angle := PI + PI * float(i) / 16.0
		canopy.append(Vector2(cos(angle) * 62.0, sin(angle) * 40.0))
	draw_colored_polygon(canopy,
		Color("d82634") if _winter else Color("f875a3"))
	for i in range(1, 4):
		var angle := PI + PI * float(i) / 4.0
		draw_line(Vector2(cos(angle) * 62.0, sin(angle) * 40.0), Vector2(0, -6),
			Color(1, 1, 1, 0.65), 5.0, true)
	draw_polyline(canopy, INK, 4.0, true)
	for anchor in [Vector2(-58, 0), Vector2(-20, -4), Vector2(20, -4), Vector2(58, 0)]:
		draw_line(anchor, Vector2(0, 44), Color(0.1, 0.14, 0.24, 0.8), 3.0, true)
	draw_texture_rect(HERO_TEXTURE, Rect2(-27, 40, 54, 54), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rounded(rect: Rect2, radius: float, color: Color) -> void:
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	draw_rect(Rect2(rect.position + Vector2(r, 0), Vector2(rect.size.x - 2.0 * r, rect.size.y)), color)
	draw_rect(Rect2(rect.position + Vector2(0, r), Vector2(rect.size.x, rect.size.y - 2.0 * r)), color)
	for corner in [rect.position + Vector2(r, r),
			rect.position + Vector2(rect.size.x - r, r),
			rect.position + Vector2(r, rect.size.y - r),
			rect.position + Vector2(rect.size.x - r, rect.size.y - r)]:
		draw_circle(corner, r, color)
