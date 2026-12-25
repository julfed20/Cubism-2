extends Control
## Candy face drawn behind a Button (show_behind_parent): saturated vertical
## gradient, glossy top band, thick ink outline, dark 3D bottom face, soft
## colored glow and a chunky white icon. The Button itself keeps only the
## text (its styleboxes are transparent), so text always stays on top.
## Also used in gloss_only mode as a shine overlay for HUD plates.

const INK := Color(0.45, 0.32, 0.19) # warm bark edge, never black (owner 2026-12-25)

var top_color: Color = Color("c79a5b")
var bottom_color: Color = Color("8a5f36")
var face_color: Color = Color("5f3f22")
var glow_color: Color = Color(0.408, 0.671, 0.89)
var icon_kind: String = ""
var gloss_only: bool = false
var corner_radius: float = 18.0

var hovered: bool = false
var pressed_down: bool = false
var glow_strength: float = 0.0 # 0..1, animated for the breathing Play button


## Breathing animation calls this every tween step; quantize so the face
## only redraws when the glow visibly changes, in fine 0.02 steps.
func set_glow_strength(value: float) -> void:
	var quantized := snappedf(clampf(value, 0.0, 1.0), 0.02)
	if quantized != glow_strength:
		glow_strength = quantized
		queue_redraw()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _is_disabled() -> bool:
	var parent_button := get_parent() as Button
	return parent_button != null and parent_button.disabled


func _draw() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	if gloss_only:
		_draw_gloss(Rect2(Vector2.ZERO, size), corner_radius)
		return

	var disabled := _is_disabled()
	var top := top_color
	var bottom := bottom_color
	var face := face_color
	if disabled:
		top = Color(0.424, 0.486, 0.545)
		bottom = Color(0.275, 0.325, 0.376)
		face = Color(0.165, 0.2, 0.235)
	elif hovered or glow_strength > 0.01:
		var lift := 0.10 + 0.10 * glow_strength
		top = top.lightened(lift)
		bottom = bottom.lightened(lift * 0.7)

	var radius := minf(corner_radius, size.y * 0.5)
	# Soft colored glow under the button (strongest for Play).
	var glow_alpha := 0.18 + 0.38 * glow_strength + (0.16 if hovered else 0.0)
	if disabled:
		glow_alpha = 0.05
	var glow_scale := clampf(size.y / 110.0, 0.45, 1.0)
	var grow := 8.0 * glow_scale
	var glow_rect := Rect2(Vector2(-grow, 6.0 - grow * 0.4),
		size + Vector2(grow * 2.0, grow * 1.2))
	_draw_rounded(glow_rect, radius + grow, Color(glow_color, glow_alpha * 0.55))

	# Dark 3D bottom face, then the gradient face sitting on it. Pressing
	# pushes the face down so the bottom face almost disappears.
	var face_depth := clampf(size.y * 0.09, 5.0, 9.0)
	var press_offset := 5.0 if pressed_down else (-2.0 if hovered else 0.0)
	_draw_rounded(Rect2(Vector2(0, press_offset + face_depth - 4.0),
		Vector2(size.x, size.y - face_depth + 4.0)), radius, face)
	var main_rect := Rect2(Vector2(0, press_offset), Vector2(size.x, size.y - face_depth))
	_draw_gradient_rounded(main_rect, radius, top, bottom)
	_draw_wood_grain(main_rect, radius, bottom)
	_draw_gloss(main_rect, radius)
	# No outline (owner 2026-12-25): volume from face, gloss, rim.
	# Bright inner rim along the top edge.
	draw_line(main_rect.position + Vector2(radius * 0.7, 3.5),
		main_rect.position + Vector2(main_rect.size.x - radius * 0.7, 3.5),
		Color(1, 1, 1, 0.38), 3.0, true)

	if not icon_kind.is_empty():
		var icon_size := clampf(size.y - 38.0, 40.0, 64.0)
		var center := Vector2(16.0 + icon_size * 0.5,
			press_offset + main_rect.size.y * 0.5)
		_draw_icon(icon_kind, center, icon_size, disabled)


## ROOTRING wood: wavy grain lines + moss tufts + a tiny mushroom on
## the top-right rim, so every button reads as a bark plank, not candy.
func _draw_wood_grain(rect: Rect2, radius: float, base: Color) -> void:
	var grain := Color(base.darkened(0.28), 0.35)
	var light := Color(base.lightened(0.22), 0.30)
	for i in range(4):
		var y := rect.position.y + rect.size.y * (0.22 + 0.19 * float(i))
		var pts := PackedVector2Array()
		for j in range(17):
			var t := float(j) / 16.0
			pts.append(Vector2(rect.position.x + radius * 0.6
					+ t * (rect.size.x - radius * 1.2),
					y + sin(t * 9.0 + float(i) * 1.7) * 2.2))
		draw_polyline(pts, grain if i % 2 == 0 else light, 2.4, true)
	# Moss tufts along the bottom edge.
	var moss := Color(0.36, 0.55, 0.27, 0.85)
	for i in range(5):
		var mx := rect.position.x + rect.size.x * (0.08 + 0.21 * float(i))
		draw_circle(Vector2(mx, rect.position.y + rect.size.y - 4.0),
				5.0 + float(i % 3) * 1.6, moss)
	# Tiny mushroom sprouting from the top-right corner.
	var stem_base := Vector2(rect.position.x + rect.size.x - radius * 0.9,
			rect.position.y + 3.0)
	draw_rect(Rect2(stem_base + Vector2(-2.5, -9.0), Vector2(5.0, 9.0)),
			Color(0.96, 0.90, 0.78))
	var cap := PackedVector2Array()
	for i in range(9):
		var a := PI + PI * float(i) / 8.0
		cap.append(stem_base + Vector2(cos(a) * 10.0, -9.0 + sin(a) * 7.0))
	draw_colored_polygon(cap, Color(0.78, 0.32, 0.24))
	draw_circle(stem_base + Vector2(-3.5, -13.0), 1.8, Color.WHITE)
	draw_circle(stem_base + Vector2(3.0, -11.5), 1.4, Color.WHITE)


func _rounded_points(rect: Rect2, radius: float) -> PackedVector2Array:
	# Convex rounded-rect perimeter; one polygon draw instead of the
	# rects+circles / per-band rect loops this used to emit per button.
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var corners := [
		[rect.position + Vector2(rect.size.x - r, r), -90.0],
		[rect.position + Vector2(rect.size.x - r, rect.size.y - r), 0.0],
		[rect.position + Vector2(r, rect.size.y - r), 90.0],
		[rect.position + Vector2(r, r), 180.0],
	]
	var points := PackedVector2Array()
	for corner_data in corners:
		var center: Vector2 = corner_data[0]
		var start_deg: float = corner_data[1]
		for i in range(7):
			var angle := deg_to_rad(start_deg + float(i) * 15.0)
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
	return points


func _draw_rounded(rect: Rect2, radius: float, color: Color) -> void:
	draw_colored_polygon(_rounded_points(rect, radius), color)


func _draw_gradient_rounded(rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	# Vertex-color gradient: smooth like the old 1.5px bands, one draw.
	var points := _rounded_points(rect, radius)
	var colors := PackedColorArray()
	for point in points:
		var t := clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)
		colors.append(top.lerp(bottom, t))
	draw_polygon(points, colors)


func _draw_gloss(rect: Rect2, radius: float) -> void:
	# White shine over the top third, fading out (kept subtle, ~16% max).
	var gloss_rect := Rect2(rect.position + Vector2(5, 3),
		Vector2(rect.size.x - 10.0, rect.size.y * 0.34))
	var points := _rounded_points(gloss_rect, radius)
	var colors := PackedColorArray()
	for point in points:
		var t := clampf((point.y - gloss_rect.position.y) / gloss_rect.size.y, 0.0, 1.0)
		colors.append(Color(1, 1, 1, lerpf(0.17, 0.02, t)))
	draw_polygon(points, colors)


func _draw_rounded_outline(rect: Rect2, radius: float, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(rect.size.x - radius, radius), -90.0],
		[rect.position + Vector2(rect.size.x - radius, rect.size.y - radius), 0.0],
		[rect.position + Vector2(radius, rect.size.y - radius), 90.0],
		[rect.position + Vector2(radius, radius), 180.0],
	]
	for corner_data in corners:
		var center: Vector2 = corner_data[0]
		var start_deg: float = corner_data[1]
		for i in range(7):
			var angle := deg_to_rad(start_deg + float(i) * 15.0)
			points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	points.append(points[0])
	draw_polyline(points, color, width, true)


func _icon_outline(points: PackedVector2Array) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, Color(1, 0.95, 0.85, 0.65), 3.0, true)


func _draw_icon(kind: String, c: Vector2, s: float, disabled: bool) -> void:
	var white := Color(0.753, 0.788, 0.816) if disabled else Color.WHITE
	var gold := Color(0.894, 0.773, 0.435)
	var half := s * 0.5
	match kind:
		"play":
			var tri := PackedVector2Array([
				c + Vector2(-half * 0.62, -half * 0.85),
				c + Vector2(half * 0.95, 0),
				c + Vector2(-half * 0.62, half * 0.85)])
			draw_colored_polygon(tri, white)
			_icon_outline(tri)
		"target":
			draw_circle(c, half * 0.92, INK)
			draw_circle(c, half * 0.80, white)
			draw_circle(c, half * 0.52, bottom_color)
			draw_circle(c, half * 0.30, white)
			draw_circle(c, half * 0.14, Color(0.859, 0.388, 0.341))
			for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + dir * half * 0.98, c + dir * half * 0.62, INK, 6.0, true)
		"cube_plus":
			var cube := PackedVector2Array([
				c + Vector2(0, -half * 0.9), c + Vector2(half * 0.82, -half * 0.45),
				c + Vector2(half * 0.82, half * 0.45), c + Vector2(0, half * 0.9),
				c + Vector2(-half * 0.82, half * 0.45), c + Vector2(-half * 0.82, -half * 0.45)])
			draw_colored_polygon(cube, white)
			_icon_outline(cube)
			draw_line(c + Vector2(-half * 0.82, -half * 0.45), c, INK, 4.0, true)
			draw_line(c + Vector2(half * 0.82, -half * 0.45), c, INK, 4.0, true)
			draw_line(c, c + Vector2(0, half * 0.9), INK, 4.0, true)
			var badge := c + Vector2(half * 0.78, half * 0.78)
			draw_circle(badge, half * 0.42, INK)
			draw_circle(badge, half * 0.34, gold)
			draw_line(badge + Vector2(-half * 0.18, 0), badge + Vector2(half * 0.18, 0), INK, 5.0, true)
			draw_line(badge + Vector2(0, -half * 0.18), badge + Vector2(0, half * 0.18), INK, 5.0, true)
		"scroll":
			var body := Rect2(c - Vector2(half * 0.78, half * 0.88), Vector2(s * 0.78, s * 0.88))
			_draw_rounded(body, 8.0, white)
			_draw_rounded_outline(body, 8.0, INK, 5.0)
			draw_circle(c + Vector2(-half * 0.78, -half * 0.88), half * 0.20, white)
			draw_arc(c + Vector2(-half * 0.78, -half * 0.88), half * 0.20, 0, TAU, 20, INK, 4.0, true)
			draw_circle(c + Vector2(half * 0.78, half * 0.88), half * 0.20, white)
			draw_arc(c + Vector2(half * 0.78, half * 0.88), half * 0.20, 0, TAU, 20, INK, 4.0, true)
			for i in range(2):
				var ly := c.y - half * 0.42 + float(i) * half * 0.38
				draw_line(Vector2(c.x - half * 0.5, ly), Vector2(c.x + half * 0.5, ly),
					Color(0.463, 0.58, 0.686), 5.0, true)
			var check := PackedVector2Array([
				c + Vector2(-half * 0.42, half * 0.42),
				c + Vector2(-half * 0.12, half * 0.68),
				c + Vector2(half * 0.5, half * 0.18)])
			draw_polyline(check, Color(0.302, 0.702, 0.22), 7.0, true)
		"chest":
			var body2 := Rect2(c - Vector2(half * 0.92, half * 0.18), Vector2(s * 0.92, s * 0.58))
			_draw_rounded(body2, 7.0, white)
			_draw_rounded_outline(body2, 7.0, INK, 5.0)
			var lid := PackedVector2Array()
			for i in range(13):
				var angle := PI + PI * float(i) / 12.0
				lid.append(c + Vector2(cos(angle) * half * 0.92, -half * 0.10 + sin(angle) * half * 0.85))
			draw_colored_polygon(lid, white)
			draw_polyline(lid, INK, 5.0, true)
			draw_line(c + Vector2(-half * 0.92, -half * 0.10), c + Vector2(half * 0.92, -half * 0.10), INK, 5.0, true)
			_draw_rounded(Rect2(c - Vector2(half * 0.2, half * 0.34), Vector2(half * 0.4, half * 0.52)), 5.0, gold)
			_draw_rounded_outline(Rect2(c - Vector2(half * 0.2, half * 0.34), Vector2(half * 0.4, half * 0.52)), 5.0, INK, 4.0)
			draw_circle(c + Vector2(0, -half * 0.08), half * 0.09, INK)
		"gear":
			for i in range(8):
				draw_set_transform(c, TAU * float(i) / 8.0, Vector2.ONE)
				draw_rect(Rect2(-half * 0.17, -half * 0.98, half * 0.34, half * 0.42), white)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(c, half * 0.72, INK)
			draw_circle(c, half * 0.64, white)
			draw_circle(c, half * 0.30, bottom_color)
			draw_arc(c, half * 0.30, 0, TAU, 24, INK, 4.0, true)
