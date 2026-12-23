extends Control
## Living main-menu background (design v2): a small animated scene of the
## game world instead of a static splash. Day sky, slow parallax drift,
## blocky clouds, bobbing floating cube islands, rising cube sparkles,
## the hero and a zombie breathing on ledges at the sides, and a
## parachutist crossing the sky every ~26 s. The centre column stays
## calm behind a soft dark vignette so the buttons read first.
## Everything is procedural _draw() with the existing hero/zombie sprites:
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
# Seeded sparkles: x fraction, y fraction, speed, size, phase.
var _sparkles: Array[Array] = []


func _ready() -> void:
	_sky_texture = _make_sky_texture()
	_vignette_texture = _make_vignette_texture()
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261223
	for i in range(20):
		# Keep sparkles mostly at the sides/top so the centre stays clean.
		var side := rng.randf()
		var x := rng.randf_range(0.02, 0.24) if side < 0.42 else \
			(rng.randf_range(0.76, 0.98) if side < 0.84 else rng.randf_range(0.3, 0.7))
		_sparkles.append([x, rng.randf(), rng.randf_range(10.0, 22.0),
			rng.randf_range(4.0, 9.0), rng.randf_range(0.0, TAU)])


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
		colors.append(SKY_TOP.lerp(SKY_BOTTOM, pow(t, 1.25)))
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


func _draw_sky(w: float, h: float) -> void:
	draw_texture_rect(_sky_texture, Rect2(0, 0, w, h), false)


func _draw_sun(w: float, h: float) -> void:
	var center := Vector2(w * 0.045, h * 0.095)
	var pulse := 1.0 + 0.03 * sin(_time * 0.9)
	for i in range(3):
		draw_circle(center, (86.0 - float(i) * 22.0) * pulse,
			Color(1.0, 0.9, 0.55, 0.10 + 0.07 * float(i)))
	draw_circle(center, 44.0 * pulse, Color("ffd94d"))
	draw_arc(center, 44.0 * pulse, 0, TAU, 28, Color("e8a91c"), 5.0, true)
	# Slow rotating cube rays.
	for i in range(8):
		var angle := _time * 0.08 + TAU * float(i) / 8.0
		var dir := Vector2(cos(angle), sin(angle))
		draw_line(center + dir * 56.0, center + dir * 72.0,
			Color(1.0, 0.85, 0.4, 0.55), 7.0, true)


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
	# Chunky cube-cloud: stacked blocks, flat bottom, like the game world.
	var blocks := [
		Rect2(-1.9, -0.35, 3.8, 0.7), Rect2(-1.35, -0.85, 2.2, 0.55),
		Rect2(-0.55, -1.25, 1.25, 0.5), Rect2(0.75, -0.8, 1.15, 0.5),
	]
	for block in blocks:
		draw_rect(Rect2(center + block.position * unit, block.size * unit), color)
	draw_rect(Rect2(center + Vector2(-1.9, 0.22) * unit, Vector2(3.8, 0.14) * unit),
		Color(0.72, 0.85, 0.96, color.a * 0.8))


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
	# Tapered dirt underside (two faces), then grass top.
	draw_colored_polygon(PackedVector2Array([left, front, tip]), DIRT_LIGHT)
	draw_colored_polygon(PackedVector2Array([front, right, tip]), DIRT_DARK)
	# Stepped cube notches on the underside.
	for i in range(1, 4):
		var t := float(i) / 4.0
		var ly: float = lerpf(top_y + depth * 0.4, tip.y, t)
		var lx: float = lerpf(left.x + half * 0.25, center.x, t)
		var rx: float = lerpf(right.x - half * 0.25, center.x, t)
		draw_line(Vector2(lx, ly), Vector2(center.x, ly + depth * 0.35),
			Color(0, 0, 0, 0.16), 4.0)
		draw_line(Vector2(center.x, ly + depth * 0.35), Vector2(rx, ly),
			Color(0, 0, 0, 0.22), 4.0)
	draw_colored_polygon(PackedVector2Array([left, back, front]), GRASS)
	draw_colored_polygon(PackedVector2Array([back, right, front]), GRASS_DARK)
	var outline := PackedVector2Array([left, back, right, front, left])
	draw_polyline(outline, Color(0.16, 0.36, 0.16, 0.55), 4.0, true)
	# A few grass cubes / flowers on top.
	for offset in [Vector2(-0.28, -0.05), Vector2(0.05, -0.13), Vector2(0.30, 0.02)]:
		var p: Vector2 = center + Vector2(offset.x * iw, offset.y * iw)
		draw_rect(Rect2(p - Vector2(5, 9), Vector2(10, 10)), GRASS_DARK)
		draw_circle(p + Vector2(0, -12), 4.5, Color("ffd94d"))
	if tree:
		var trunk_base: Vector2 = center + Vector2(-iw * 0.16, -depth * 0.35)
		draw_rect(Rect2(trunk_base - Vector2(7, 44), Vector2(14, 46)), Color("7d5233"))
		for cube in [Vector2(-34, -86), Vector2(0, -104), Vector2(32, -84),
				Vector2(-16, -66), Vector2(18, -64)]:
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
				Color(0.72, 0.5, 1.0, (0.85 - float(i) * 0.22) * pulse), 6.0, true)
		draw_circle(pc, 7.0, Color(0.9, 0.8, 1.0, 0.8 * pulse))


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
			draw_rect(Rect2(x, top, sw, h - top),
				DIRT_LIGHT if step[1] > 60.0 else DIRT_DARK)
			draw_rect(Rect2(x, top, sw, 20.0), GRASS)
			draw_rect(Rect2(x, top + 20.0, sw, 7.0), GRASS_DARK)
			var seam_x := x + 54.0
			while seam_x < x + sw - 8.0:
				draw_line(Vector2(seam_x, top + 32.0), Vector2(seam_x, h),
					Color(0, 0, 0, 0.14), 4.0)
				seam_x += 54.0


func _draw_characters(w: float, h: float) -> void:
	var hero_h := clampf(h * 0.40, 230.0, 330.0)
	var hero_cx := clampf(w * 0.115, 125.0, 235.0)
	var hero_bob := sin(_time * 2.6) * 4.0 # breathing, ~2.4 s cycle
	var hero_base := h - 94.0 + hero_bob
	_draw_shadow(Vector2(hero_cx, h - 90.0), hero_h * 0.30, hero_bob)
	draw_set_transform(Vector2(hero_cx, hero_base), sin(_time * 1.3) * 0.018, Vector2.ONE)
	draw_texture_rect(HERO_TEXTURE,
		Rect2(-hero_h * 0.5, -hero_h, hero_h, hero_h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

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


func _draw_shadow(center: Vector2, radius: float, bob: float) -> void:
	var squash := 1.0 - bob * 0.012
	draw_set_transform(center, 0.0, Vector2(1.0, 0.26))
	draw_circle(Vector2.ZERO, radius * squash, Color(0.05, 0.16, 0.10, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_sparkles(w: float, h: float) -> void:
	for sparkle in _sparkles:
		var rise: float = fposmod(sparkle[1] * h - _time * sparkle[2], h + 30.0) - 15.0
		var x: float = w * sparkle[0] + sin(_time * 1.4 + sparkle[4]) * 9.0
		var twinkle: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(_time * 3.0 + sparkle[4] * 3.0))
		var s: float = sparkle[3]
		var diamond := PackedVector2Array([
			Vector2(x, rise - s), Vector2(x + s * 0.62, rise),
			Vector2(x, rise + s), Vector2(x - s * 0.62, rise)])
		draw_colored_polygon(diamond, Color(1.0, 0.94, 0.65, 0.75 * twinkle))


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
	draw_colored_polygon(canopy, Color("f875a3"))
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
