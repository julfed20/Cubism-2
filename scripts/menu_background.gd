extends Control
## Living main-menu background (ROOTRING): a small animated forest scene
## instead of a static splash. Warm teal-to-cream sky, slow parallax
## canopy silhouettes, soft clouds, bobbing floating root islands with
## moss, mushrooms and hanging roots, a big ring of roots behind the
## ROOTRING title, amber spore fireflies, the hero and a koryaga (the
## bark forest-dead; sprite at the legacy zombie.png path, 56:80) on
## forest-floor ledges at the sides, and a parachutist crossing the sky
## every ~26 s. The centre column stays calm behind a soft dark
## vignette so the buttons read first.
## Winter event (December-January, WinterTheme, date-driven): the SAME
## forest at twilight -- aurora and stars, a moon, snow on the root
## ring/islands/ledges, a decorated Christmas tree, a snowman, gifts,
## and New Year hats painted into the winter hero/koryaga menu textures
## (the koryaga wears a Ded Moroz hat in winter, none in the warm menu).
## Snowfall + garland come from the WinterEvent overlay. After the event
## WinterTheme.is_active() turns false and the warm forest returns with
## the root ring and koryaga intact -- winter is a layer, never baked in.
## Everything is procedural _draw() with the existing sprites:
## no shaders. The sky and centre vignette are cached gradient textures
## (one draw each, not 48 + 200 alpha rects), so the background can
## redraw every frame and the menu animation runs at a full 60 fps.
## Spot tables are constants: no per-frame array allocations in _draw.

const HERO_TEXTURE := preload("res://sprites/player.png")
# Legacy path kept: the koryaga sprite replaces this texture in place.
const KORYAGA_TEXTURE := preload("res://sprites/entities/zombie/zombie.png")
# Winter twins have the Santa hats painted into the character art.
var _hero_texture: Texture2D = HERO_TEXTURE
var _koryaga_texture: Texture2D = KORYAGA_TEXTURE

const SKY_TOP := Color("3f8a7d")
const SKY_BOTTOM := Color("d9eeb4")
const FAR_CANOPY := Color(0.216, 0.463, 0.353, 0.30)
const GRASS := Color("7ab25b") # moss
const GRASS_DARK := Color("4e7d3a")
const DIRT_LIGHT := Color("96683c") # bark
const DIRT_DARK := Color("6e4a26")
const BARK := Color("7a4a21")
const BARK_DARK := Color("54331a")
const AMBER := Color("f2a93b")
const CLOUD := Color(0.949, 0.984, 0.992, 0.92)
const INK := Color(0.098, 0.165, 0.235)
# Winter palette.
const W_SKY_TOP := Color("2f4e6d")
const W_SKY_BOTTOM := Color("a2d4e5")
const W_SNOW := Color("edf5f8")
const W_SNOW_SHADE := Color("c8e1eb")
const W_DIRT_LIGHT := Color("88695a")
const W_DIRT_DARK := Color("5c4b4f")
const W_SPRUCE := Color("427446")
const W_SPRUCE_DARK := Color("315a35")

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
var _title_label: Label
var _star_texture: ImageTexture


func _ready() -> void:
	_winter = WinterTheme.is_active()
	_title_label = get_parent().get_node_or_null(
		"Center/Buttons/Title") as Label
	if _winter:
		_hero_texture = load(WinterTheme.WINTER_MENU_HERO) as Texture2D
		_koryaga_texture = load(WinterTheme.WINTER_MENU_ZOMBIE) as Texture2D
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
		colors.append(Color(0.067, 0.176, 0.282, 0.26 * pow(sin(t * PI), 1.6)))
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
	_draw_root_ring(w, h)
	_draw_islands(w, h)
	_draw_clouds(w, h, 13.0, 1.0, 1.0) # near layer, faster
	_draw_ledges(w, h)
	_draw_characters(w, h)
	_draw_sparkles(w, h)
	_draw_parachutist(w, h)


func _make_cloud_texture() -> ImageTexture:
	# The soft cloud as one bitmap: 11 texture draws per frame instead
	# of dozens of circles. Rounded puffs with a shaded bottom band.
	var image := Image.create(228, 96, false, Image.FORMAT_RGBA8)
	for puff in [[114, 58, 52], [66, 64, 36], [162, 64, 38], [96, 44, 34],
			[136, 48, 30]]:
		var ry: float = float(puff[2]) * 0.62
		for y in range(maxi(0, int(puff[1] - ry)), mini(96, int(puff[1] + ry))):
			var t: float = (float(y) - puff[1]) / ry
			var half_w: int = int(float(puff[2]) * sqrt(maxf(0.0, 1.0 - t * t)))
			image.fill_rect(Rect2i(puff[0] - half_w, y, half_w * 2, 1),
				Color.WHITE)
	image.fill_rect(Rect2i(24, 78, 180, 7), Color(0.741, 0.878, 0.941, 0.55))
	return ImageTexture.create_from_image(image)


func _draw_sky(w: float, h: float) -> void:
	draw_texture_rect(_sky_texture, Rect2(0, 0, w, h), false)


func _draw_sun(w: float, h: float) -> void:
	var center := Vector2(w * 0.045, h * 0.095)
	var pulse := 1.0 + 0.03 * sin(_time * 0.9)
	draw_circle(center, 78.0 * pulse, Color(0.929, 0.859, 0.62, 0.16))
	draw_circle(center, 44.0 * pulse, Color("e1b868"))
	draw_arc(center, 44.0 * pulse, 0, TAU, 28, Color("d59445"), 5.0, true)
	# Slow rotating sun rays.
	for i in range(8):
		var angle := _time * 0.08 + TAU * float(i) / 8.0
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * 56.0, center + dir * 72.0,
			Color(0.906, 0.796, 0.494, 0.55), 7.0, true)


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
		[Color(0.384, 0.882, 0.369, 0.16), 0.10, 0.0],
		[Color(0.408, 0.863, 0.89, 0.13), 0.16, 2.1],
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
	draw_circle(center, 82.0 * pulse, Color(0.875, 0.937, 0.976, 0.14))
	draw_circle(center, 46.0 * pulse, Color("f4f8fd"))
	draw_circle(center + Vector2(20, -10), 40.0 * pulse,
		Color(W_SKY_TOP, 0.92))


func _draw_snowman(base: Vector2, height: float) -> void:
	var u: float = height / 92.0
	_draw_shadow(base, 30.0 * u, 0.0)
	draw_circle(base + Vector2(0, -20) * u, 27.0 * u, Color("f1f8fc"))
	draw_circle(base + Vector2(0, -52) * u, 20.0 * u, W_SNOW)
	draw_circle(base + Vector2(0, -78) * u, 14.0 * u, Color.WHITE)
	# Scarf, carrot, coal.
	_draw_rounded(Rect2(base + Vector2(-15, -68) * u, Vector2(30, 10) * u),
		5.0 * u, Color("c15a4f"))
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(0, -79) * u, base + Vector2(20, -75) * u,
		base + Vector2(0, -72) * u]), Color("d7794e"))
	for eye in [Vector2(-5, -82), Vector2(5, -82)]:
		draw_circle(base + eye * u, 2.2 * u, INK)
	for button in [Vector2(0, -48), Vector2(0, -26)]:
		draw_circle(base + button * u, 2.6 * u, INK)
	draw_line(base + Vector2(-18, -52) * u, base + Vector2(-38, -68) * u,
		Color("6c4732"), 4.0 * u, true)
	draw_line(base + Vector2(18, -52) * u, base + Vector2(38, -70) * u,
		Color("6c4732"), 4.0 * u, true)


func _draw_gift(base: Vector2, size_px: float, box: Color) -> void:
	var rect := Rect2(base + Vector2(-size_px * 0.5, -size_px),
		Vector2(size_px, size_px))
	draw_rect(rect, box)
	draw_rect(Rect2(rect.position + Vector2(size_px * 0.4, 0),
		Vector2(size_px * 0.2, size_px)), Color("e2b773"))
	draw_rect(Rect2(rect.position + Vector2(-3, -7),
		Vector2(size_px + 6, 10)), box.lightened(0.18))
	draw_rect(Rect2(rect.position + Vector2(size_px * 0.4, -7),
		Vector2(size_px * 0.2, 10)), Color("e2b773"))

func _wrap_x(x: float, w: float, margin: float) -> float:
	return fposmod(x + margin, w + margin * 2.0) - margin


func _draw_far_islands(w: float, h: float) -> void:
	# Distant tree-canopy silhouettes drifting in parallax (the old
	# floating-island diamonds, now forest): trunk + round canopy blobs.
	var drift := _time * 4.0
	for spot in FAR_SPOTS:
		var cx: float = _wrap_x(w * spot[0] - drift, w, 220.0)
		var cy: float = h * spot[1] + sin(_time * 0.35 + spot[0] * 20.0) * 5.0
		var iw: float = spot[2]
		var canopy: Color = Color(0.55, 0.72, 0.82, 0.26) if _winter \
			else FAR_CANOPY
		draw_rect(Rect2(cx - iw * 0.045, cy, iw * 0.09, iw * 0.55),
			Color(canopy, canopy.a * 0.8))
		for blob in [[0.0, -0.18, 0.34], [-0.30, -0.02, 0.25],
				[0.30, -0.02, 0.25], [0.0, 0.02, 0.30]]:
			draw_circle(Vector2(cx + blob[0] * iw, cy + blob[1] * iw),
				blob[2] * iw, canopy)
		if _winter:
			draw_circle(Vector2(cx, cy - iw * 0.30), iw * 0.20,
				Color(0.93, 0.96, 0.98, 0.30))


func _draw_clouds(w: float, h: float, speed: float, alpha: float, scale: float) -> void:
	var drift := _time * speed
	var spots: Array = CLOUD_NEAR_SPOTS if speed > 10.0 else CLOUD_FAR_SPOTS
	for spot in spots:
		var cx: float = _wrap_x(w * spot[0] + drift, w, 260.0)
		var cy: float = h * spot[1] + sin(_time * 0.5 + spot[0] * 30.0) * 4.0
		_draw_blocky_cloud(Vector2(cx, cy), 54.0 * spot[2] * scale,
			Color(CLOUD, CLOUD.a * alpha))


func _draw_blocky_cloud(center: Vector2, unit: float, color: Color) -> void:
	# Soft cloud from the cached bitmap, tinted by layer alpha.
	var size := Vector2(3.8, 1.6) * unit
	draw_texture_rect(_cloud_texture,
		Rect2(center - Vector2(size.x * 0.5, size.y * 0.78), size), false, color)


func _draw_centre_vignette(w: float, h: float) -> void:
	# Soft bell-profile darkening behind the button column, no hard edges.
	var vw := minf(900.0, w)
	var x0 := (w - vw) * 0.5
	draw_texture_rect(_vignette_texture, Rect2(x0, 0, vw, h), false)


func _draw_root_ring(w: float, h: float) -> void:
	# The ROOTRING sign: a ring of twisted roots behind the title, moss
	# and mushrooms on it, amber spores glowing in the bark. In winter
	# the same ring wears snow on its top arc (garland/snowfall overlay
	# comes from WinterEvent) -- the logo survives the season change.
	# Centre on the real title rect (the button column is not always at
	# w/2 on very wide viewports), falling back to screen centre.
	var center := Vector2(w * 0.5, h * 0.20)
	if _title_label != null and _title_label.size.x > 0.0:
		var title_rect := _title_label.get_global_rect()
		center = Vector2(title_rect.get_center().x,
			title_rect.get_center().y + h * 0.035)
	var radius := clampf(h * 0.205, 118.0, 172.0)
	var breathe := 1.0 + 0.012 * sin(_time * 1.1)
	draw_set_transform(center, sin(_time * 0.22) * 0.02,
		Vector2(breathe, breathe * 0.86))
	# Soft amber heart-glow inside the ring.
	draw_circle(Vector2.ZERO, radius * 0.92,
		Color(0.949, 0.663, 0.231, 0.10 if not _winter else 0.07))
	# Three twisted root strands.
	for strand in [[1.0, 17.0, BARK], [0.94, 10.0, BARK_DARK],
			[1.05, 8.0, DIRT_LIGHT]]:
		var points := PackedVector2Array()
		for i in range(49):
			var angle := TAU * float(i) / 48.0
			var wobble := 1.0 + 0.035 * sin(angle * 5.0 + strand[0] * 9.0)
			points.append(Vector2(cos(angle), sin(angle))
				* radius * strand[0] * wobble)
		draw_polyline(points, Color(strand[2], 0.92), strand[1], true)
	# Moss tufts + snow (winter) + glowing spore eyes on the ring.
	for i in range(14):
		var angle := TAU * float(i) / 14.0 + 0.22
		var pos := Vector2(cos(angle), sin(angle)) * radius
		if _winter and sin(angle) < -0.25:
			draw_circle(pos + Vector2(0, -6), 11.0, Color(W_SNOW, 0.95))
		elif i % 2 == 0:
			draw_circle(pos, 9.0, Color(GRASS_DARK, 0.9))
			draw_circle(pos + Vector2(7, -4), 6.0, Color(GRASS, 0.9))
		if i % 3 == 0:
			var glow := 0.55 + 0.45 * sin(_time * 2.2 + float(i) * 1.7)
			draw_circle(pos, 4.5, Color(AMBER, 0.85 * glow))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Mushrooms sprouting at the ring's lower sides.
	_draw_mushroom(center + Vector2(-radius * 1.02, radius * 0.72), 30.0)
	_draw_mushroom(center + Vector2(radius * 1.04, radius * 0.66), 24.0)
	_draw_mushroom(center + Vector2(radius * 0.86, -radius * 0.62), 20.0)


func _draw_mushroom(base: Vector2, size_px: float) -> void:
	var u: float = size_px / 30.0
	_draw_shadow(base, 13.0 * u, 0.0)
	draw_rect(Rect2(base + Vector2(-4.5, -16) * u, Vector2(9, 16) * u),
		Color("e8dcc3"))
	var cap := PackedVector2Array()
	for i in range(13):
		var angle := PI + PI * float(i) / 12.0
		cap.append(base + Vector2(cos(angle) * 17.0,
			-15.0 + sin(angle) * 13.0) * u)
	draw_colored_polygon(cap, Color("c6504a"))
	draw_circle(base + Vector2(-7, -22) * u, 3.2 * u, Color.WHITE)
	draw_circle(base + Vector2(5, -25) * u, 2.6 * u, Color.WHITE)
	if _winter:
		draw_circle(base + Vector2(0, -27) * u, 8.0 * u,
			Color(W_SNOW, 0.95))


func _draw_round_tree(base: Vector2, height: float) -> void:
	var u: float = height / 120.0
	# Tapered bark trunk with two branch arms.
	draw_colored_polygon(PackedVector2Array([
		base + Vector2(-9, 0) * u, base + Vector2(-4, -52) * u,
		base + Vector2(4, -52) * u, base + Vector2(9, 0) * u]), BARK)
	draw_line(base + Vector2(-3, -40) * u, base + Vector2(-30, -66) * u,
		BARK, 7.0 * u, true)
	draw_line(base + Vector2(3, -44) * u, base + Vector2(30, -70) * u,
		BARK, 7.0 * u, true)
	for blob in [[0, -88, 38, GRASS_DARK], [-32, -70, 27, GRASS],
			[32, -72, 28, GRASS_DARK], [0, -64, 30, GRASS]]:
		draw_circle(base + Vector2(blob[0], blob[1]) * u, blob[2] * u,
			blob[3])
	for fruit in [Vector2(-18, -82), Vector2(14, -96), Vector2(26, -64)]:
		draw_circle(base + fruit * u, 4.5 * u, AMBER)

func _draw_islands(w: float, h: float) -> void:
	# x fraction, y fraction, width, bob phase, tree?, portal?
	for spot in ISLAND_SPOTS:
		var bob: float = sin(_time * 0.85 + spot[3]) * 11.0
		var sway: float = sin(_time * 0.4 + spot[3] * 1.7) * 7.0
		var center := Vector2(w * spot[0] + sway, h * spot[1] + bob)
		_draw_root_island(center, spot[2], spot[4], spot[5])


func _draw_root_island(center: Vector2, iw: float, tree: bool, portal: bool) -> void:
	var top_y := center.y
	var half := iw * 0.5
	var depth := iw * 0.24
	var left := Vector2(center.x - half, top_y)
	var right := Vector2(center.x + half, top_y)
	var back := Vector2(center.x, top_y - depth)
	var front := Vector2(center.x, top_y + depth)
	var tip := Vector2(center.x, top_y + iw * 0.56)
	# Tapered bark underside (two faces), then moss/snow top.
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
				rim + Vector2(0, len_px)]), Color(0.847, 0.941, 0.973, 0.9))
	# One stepped notch line on the underside.
	draw_line(Vector2(lerpf(left.x + half * 0.25, center.x, 0.5),
			lerpf(top_y + depth * 0.4, tip.y, 0.5)),
		Vector2(center.x, lerpf(top_y + depth * 0.4, tip.y, 0.5) + depth * 0.35),
		Color(0, 0, 0, 0.16), 4.0)
	# Hanging root tendrils under the island (frosted tips in winter).
	for root_t in [0.22, 0.42, 0.58, 0.78]:
		var rim: Vector2 = left.lerp(front, root_t) if root_t < 0.5 \
			else front.lerp(right, root_t * 2.0 - 1.0)
		var sway_x: float = sin(_time * 1.3 + root_t * 17.0) * 4.0
		var root_len: float = iw * (0.16 + 0.10 * sin(root_t * 23.0) ** 2)
		draw_line(rim, rim + Vector2(sway_x, root_len),
			Color(BARK_DARK, 0.85), 4.0, true)
		draw_circle(rim + Vector2(sway_x, root_len), 3.0,
			Color(0.847, 0.941, 0.973, 0.9) if _winter
			else Color(GRASS, 0.9))
	draw_colored_polygon(PackedVector2Array([left, back, front]), top_l)
	draw_colored_polygon(PackedVector2Array([back, right, front]), top_d)
	var outline := PackedVector2Array([left, back, right, front, left])
	draw_polyline(outline,
		Color(0.486, 0.729, 0.886, 0.65) if _winter
		else Color(0.204, 0.353, 0.169, 0.55), 4.0, true)
	# Mushrooms on the moss top (snow mounds in winter).
	for offset in [Vector2(-0.28, -0.02), Vector2(0.30, 0.05)]:
		var p: Vector2 = center + Vector2(offset.x * iw, offset.y * iw)
		if _winter:
			draw_circle(p + Vector2(0, -3), 9.0, W_SNOW)
			draw_circle(p + Vector2(7, -1), 6.0, Color.WHITE)
		else:
			_draw_mushroom(p + Vector2(0, 4), iw * 0.16)
	if tree and _winter:
		_draw_christmas_tree(center + Vector2(-iw * 0.16, -depth * 0.30),
			iw * 0.78)
	elif tree:
		_draw_round_tree(center + Vector2(-iw * 0.16, -depth * 0.30),
			iw * 0.72)
	if portal:
		# Fairy ring: a small ring of roots with amber spore glow (icy
		# blue in winter) -- the portal to the modes.
		var pc: Vector2 = center + Vector2(-iw * 0.16, -depth * 0.25 - 36.0)
		var pulse := 0.75 + 0.25 * sin(_time * 2.1)
		var ring_color: Color = Color(0.537, 0.875, 0.914) if _winter \
			else AMBER
		draw_circle(pc, 30.0, Color(ring_color, 0.14 * pulse))
		for strand in [[30.0, 7.0, BARK], [24.0, 4.0, BARK_DARK]]:
			var points := PackedVector2Array()
			for i in range(33):
				var angle := TAU * float(i) / 32.0
				var wobble := 1.0 + 0.05 * sin(angle * 4.0
					+ _time * 0.8 + strand[0])
				points.append(pc + Vector2(cos(angle), sin(angle))
					* strand[0] * wobble)
			draw_polyline(points, Color(strand[2], 0.95), strand[1], true)
		for i in range(6):
			var angle := TAU * float(i) / 6.0 + _time * 0.35
			draw_circle(pc + Vector2(cos(angle), sin(angle)) * 30.0, 3.5,
				Color(ring_color, 0.9 * pulse))
		draw_circle(pc, 6.0, Color(ring_color, 0.85 * pulse))


func _draw_christmas_tree(base: Vector2, height: float) -> void:
	var u: float = height / 140.0
	draw_rect(Rect2(base + Vector2(-7, -20) * u, Vector2(14, 22) * u),
		Color("6c4732"))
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
	var bulb_colors := [Color("da7162"), Color("e2b773"), Color("83c1d5"),
		Color("e59e87"), Color("95cb7d")]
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
	draw_circle(star_center, 20.0 * u, Color(0.89, 0.784, 0.408, 0.18))
	draw_colored_polygon(star, Color("e2b773"))
	_draw_gift(base + Vector2(38, 2) * u, 30.0 * u, Color("c15a4f"))
	_draw_gift(base + Vector2(-40, 2) * u, 24.0 * u, Color("4883a8"))

func _draw_ledges(w: float, h: float) -> void:
	# Forest floor in the bottom corners; characters stand on the top
	# platform (its surface is at h - 96, matching _draw_characters).
	# Bark/soil with a moss cap, roots and mushrooms; thick snow cap,
	# drifts and icicles replace the moss in winter.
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
						Color(0.847, 0.941, 0.973, 0.85))
			else:
				draw_rect(Rect2(x, top, sw, h - top),
					DIRT_LIGHT if step[1] > 60.0 else DIRT_DARK)
				# Bark grooves on the soil face.
				for groove in range(4):
					var gx: float = x + sw * (float(groove) + 0.5) / 4.0
					draw_line(Vector2(gx, top + 30.0),
						Vector2(gx + 8.0 * side, h - 6.0),
						Color(BARK_DARK, 0.45), 4.0, true)
				draw_rect(Rect2(x, top, sw, 20.0), GRASS)
				draw_rect(Rect2(x, top + 20.0, sw, 7.0), GRASS_DARK)
				# Moss bumps along the cap edge.
				for bump in range(6):
					draw_circle(Vector2(x + sw * (float(bump) + 0.5) / 6.0,
						top + 4.0), 10.0, GRASS)
		# Mushrooms + a stump sprout on each ledge (snowy caps winter).
		var inner_x: float = w * 0.30 if side < 0.0 else w * 0.70
		_draw_mushroom(Vector2(inner_x, h - 44.0), 34.0)
		_draw_mushroom(Vector2(inner_x + 34.0 * side, h - 44.0), 22.0)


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
	draw_texture_rect(_hero_texture,
		Rect2(-hero_h * 0.5, -hero_h, hero_h, hero_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _winter:
		# Hat is in the winter hero texture; gifts at his feet.
		_draw_gift(Vector2(hero_cx + hero_h * 0.42, h - 92.0), 44.0,
			Color("c15a4f"))
		_draw_gift(Vector2(hero_cx + hero_h * 0.58, h - 92.0), 32.0,
			Color("4883a8"))

	# Koryaga sprite is 56:80; the rect keeps that exact proportion and
	# the whole frame (no crop), so the Ded Moroz hat painted into the
	# winter menu texture is never clipped: top edge sits at
	# h - 94 - koryaga_h >= h - 449, far from the screen top, and the
	# creak sway rotates around the feet. Warm texture has no hat.
	var koryaga_h := clampf(h * 0.44, 250.0, 355.0)
	var koryaga_w := koryaga_h * 56.0 / 80.0
	var koryaga_cx := w - clampf(w * 0.115, 125.0, 235.0)
	var koryaga_bob := sin(_time * 1.6 + 1.4) * 4.0
	var koryaga_base := h - 94.0 + koryaga_bob
	_draw_shadow(Vector2(koryaga_cx, h - 90.0), koryaga_w * 0.42, koryaga_bob)
	# Koryaga creaks/sways slowly like a tree in the wind.
	draw_set_transform(Vector2(koryaga_cx, koryaga_base),
		sin(_time * 1.6 + 1.4) * 0.045, Vector2.ONE)
	draw_texture_rect(_koryaga_texture,
		Rect2(-koryaga_w * 0.5, -koryaga_h, koryaga_w, koryaga_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if _winter:
		_draw_gift(Vector2(koryaga_cx - koryaga_w * 0.55, h - 92.0), 38.0,
			Color("5ea450"))


func _draw_shadow(center: Vector2, radius: float, bob: float) -> void:
	var squash := 1.0 - bob * 0.012
	draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, radius * squash, Color(0.063, 0.157, 0.055, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sparkles(w: float, h: float) -> void:
	var count: int = 6 if _winter else _sparkles.size()
	for sparkle in _sparkles.slice(0, count):
		var rise: float = fposmod(sparkle[1] * h - _time * sparkle[2], h + 30.0) - 15.0
		var x: float = w * sparkle[0] + sin(_time * 1.4 + sparkle[4]) * 9.0
		var twinkle: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 3.0 + sparkle[4] * 3.0))
		var s: float = sparkle[3]
		if _winter:
			var diamond := PackedVector2Array([
				Vector2(x, rise - s), Vector2(x + s * 0.62, rise),
				Vector2(x, rise + s), Vector2(x - s * 0.62, rise)])
			draw_colored_polygon(diamond,
				Color(0.875, 0.957, 0.976, 0.8 * twinkle))
		else:
			# Amber spore firefly: soft halo + bright core.
			draw_circle(Vector2(x, rise), s * 1.15,
				Color(AMBER, 0.18 * twinkle))
			draw_circle(Vector2(x, rise), s * 0.42,
				Color(1.0, 0.85, 0.45, 0.9 * twinkle))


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
		Color("c15a4f") if _winter else Color("e59e87"))
	for i in range(1, 4):
		var angle := PI + PI * float(i) / 4.0
		draw_line(Vector2(cos(angle) * 62.0, sin(angle) * 40.0), Vector2(0, -6),
			Color(1, 1, 1, 0.65), 5.0, true)
	draw_polyline(canopy, INK, 4.0, true)
	for anchor in [Vector2(-58, 0), Vector2(-20, -4), Vector2(20, -4), Vector2(58, 0)]:
		draw_line(anchor, Vector2(0, 44), Color(0.106, 0.165, 0.235, 0.8), 3.0, true)
	draw_texture_rect(_hero_texture, Rect2(-27, 40, 54, 54), false)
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
