extends Control
## Living main-menu scene (ROOTRING) — layered generated art in the
## composition the owner approved (rootring-menu-mockup): painted
## winter clearing with a decorated fir, gifts and string lights (warm
## forest with a mushroom ring after the event), the ROOTRING root-ring
## logo big at the top, the hero with his shotgun on the left, and the
## BIG boss koryaga — an adult tree, not a chibi — on the right,
## wearing a Santa hat in winter.
##
## Owner: "make the menu animated, alive, not a static photo".  So
## every layer moves: slow parallax drift of the clearing, the boss
## tree breathing and swaying with pulsing amber eyes, the hero idling
## with his shotgun, falling snow (pollen in summer), twinkling
## garland lights, and the logo glow breathing on a gentle 120 BPM
## pulse so the menu feels synced to its music.  Buttons/text are
## engine UI on top (menu.gd); the painted centre stays calm behind a
## soft vignette so they read first.  Redraws every frame: a handful
## of textured quads + dots, full 60 fps.

const REDRAW_INTERVAL := 0.0 # redraw every frame: 60 fps menu animation
const BEAT_HZ := 2.0 # 120 BPM pulse for glow/garland/eyes

const BG_WINTER := preload("res://sprites/ui/menu_bg_winter.jpg")
const BG_WARM := preload("res://sprites/ui/menu_bg_warm.jpg")
const LOGO_WINTER := preload("res://sprites/ui/menu_logo.png")
const LOGO_WARM := preload("res://sprites/ui/rootring_logo.png")
const HERO_WINTER := preload("res://sprites/ui/menu_hero_winter.png")
const HERO_WARM := preload("res://sprites/ui/menu_hero.png")
const BOSS_WINTER := preload("res://sprites/ui/menu_boss_winter.png")
const BOSS_WARM := preload("res://sprites/ui/menu_boss.png")

# Garland bulbs on the winter fir + string lights (x, y fractions).
const GARLAND_SPOTS := [
	[0.225, 0.20], [0.245, 0.27], [0.215, 0.34], [0.255, 0.41],
	[0.205, 0.48], [0.245, 0.55], [0.20, 0.62], [0.03, 0.13],
	[0.07, 0.17], [0.11, 0.20], [0.15, 0.18], [0.86, 0.13],
	[0.90, 0.17], [0.94, 0.20], [0.97, 0.17],
]
# Boss amber eyes inside the boss texture (x, y fractions).
const BOSS_EYES_WINTER := [Vector2(0.615, 0.40), Vector2(0.675, 0.40)]
const BOSS_EYES_WARM := [Vector2(0.625, 0.415), Vector2(0.685, 0.415)]

var _time: float = 0.0
var _winter: bool = false
var _sky_texture: Texture2D # painted clearing (cached, one quad)
var _vignette_texture: GradientTexture2D
var _hero_texture: Texture2D
var _boss_texture: Texture2D
var _logo_texture: Texture2D
# Falling snow / pollen: x, y fractions, speed, size, phase.
var _flakes: Array[Array] = []


func _ready() -> void:
	_winter = WinterTheme.is_active()
	_sky_texture = BG_WINTER if _winter else BG_WARM
	_hero_texture = HERO_WINTER if _winter else HERO_WARM
	_boss_texture = BOSS_WINTER if _winter else BOSS_WARM
	_logo_texture = LOGO_WINTER if _winter else LOGO_WARM
	_vignette_texture = _make_vignette_texture()
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	for i in range(70 if _winter else 36):
		_flakes.append([rng.randf(), rng.randf(),
			rng.randf_range(0.025, 0.07), rng.randf_range(2.0, 5.5),
			rng.randf_range(0.0, TAU)])


func _process(delta: float) -> void:
	_time += delta
	queue_redraw() # every frame: the menu animates at 60 fps


func _beat() -> float:
	# Sharp attack, soft decay — a light pulse on the beat.
	return exp(-fmod(_time * BEAT_HZ, 1.0) * 5.0)


func _draw() -> void:
	var vp := size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var beat := _beat()
	# --- painted clearing, slow parallax drift (overscanned) ---
	var bg_size := Vector2(_sky_texture.get_width(),
		_sky_texture.get_height())
	var cover := maxf(vp.x / bg_size.x, vp.y / bg_size.y) * 1.05
	var rect := Rect2(
		(vp - bg_size * cover) * 0.5
			+ Vector2(sin(_time * 0.11) * vp.x * 0.008,
				cos(_time * 0.09) * vp.y * 0.006),
		bg_size * cover)
	draw_texture_rect(_sky_texture, rect, false)
	# --- soft centre vignette so buttons read first ---
	draw_texture_rect(_vignette_texture,
		Rect2(vp * Vector2(0.22, 0.30), vp * Vector2(0.56, 0.68)),
		false, Color(1, 1, 1, 0.55))
	_draw_boss(vp, beat)
	_draw_hero(vp)
	_draw_logo(vp, beat)
	_draw_garland(vp, beat)
	_draw_flakes(vp)


func _draw_boss(vp: Vector2, beat: float) -> void:
	# Big adult tree on the right: breathing + slow sway around its
	# root base, amber eyes pulsing on the beat.
	var h := vp.y * 0.90
	var w := h * float(_boss_texture.get_width()) \
		/ float(_boss_texture.get_height())
	var base := Vector2(vp.x * 0.865, vp.y * 0.985)
	var breathe := 1.0 + sin(_time * 1.15) * 0.008
	var sway := sin(_time * 0.55) * 0.011
	draw_set_transform(base, sway, Vector2.ONE)
	var r := Rect2(Vector2(-w * 0.5, -h * breathe), Vector2(w, h * breathe))
	draw_texture_rect(_boss_texture, r, false)
	var eyes: Array = BOSS_EYES_WINTER if _winter else BOSS_EYES_WARM
	var glow := 0.35 + 0.45 * beat + 0.15 * sin(_time * 2.3)
	for eye: Vector2 in eyes:
		var p := r.position + eye * r.size
		draw_circle(p, h * 0.030, Color(1.0, 0.62, 0.16, glow * 0.35))
		draw_circle(p, h * 0.016, Color(1.0, 0.78, 0.30, glow * 0.8))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_hero(vp: Vector2) -> void:
	# Hero idle on the left: breathing bob, shotgun steady.
	var h := vp.y * 0.50
	var w := h * float(_hero_texture.get_width()) \
		/ float(_hero_texture.get_height())
	var bob := sin(_time * 1.7) * vp.y * 0.004
	var breathe := 1.0 + sin(_time * 1.7 + 0.6) * 0.006
	var base := Vector2(vp.x * 0.135, vp.y * 0.97 + bob)
	draw_set_transform(base, sin(_time * 0.8) * 0.006, Vector2.ONE)
	draw_texture_rect(_hero_texture,
		Rect2(Vector2(-w * 0.5, -h * breathe), Vector2(w, h * breathe)),
		false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_logo(vp: Vector2, beat: float) -> void:
	# ROOTRING root-ring logo, big at the top, gentle bob + glow pulse.
	# Sized/placed so the ring's bottom edge (~0.31 * vp.y with bob
	# and pulse) stays clear of the subtitle pill below it: at
	# h = 0.34 / centre 0.182 the bottom reached ~0.36 * vp.y and
	# slid under the pill (worse in the web layout, where the
	# online note pushes the column up).
	var h := vp.y * 0.29
	var w := h * float(_logo_texture.get_width()) / float(_logo_texture.get_height())
	var centre := Vector2(vp.x * 0.5,
		vp.y * 0.158 + sin(_time * 0.9) * vp.y * 0.006)
	var pulse := 1.0 + beat * 0.012
	var r := Rect2(centre - Vector2(w, h) * 0.5 * pulse,
		Vector2(w, h) * pulse)
	# Warm halo behind the ring, breathing with the beat.
	draw_circle(centre, h * 0.52,
		Color(1.0, 0.72, 0.25, 0.05 + 0.06 * beat))
	draw_texture_rect(_logo_texture, r, false)


func _draw_garland(vp: Vector2, beat: float) -> void:
	if not _winter:
		return
	for i in range(GARLAND_SPOTS.size()):
		var spot: Array = GARLAND_SPOTS[i]
		var twinkle := 0.45 + 0.55 * pow(
			0.5 + 0.5 * sin(_time * 2.6 + float(i) * 1.7), 2.0)
		var a := clampf(twinkle * (0.75 + 0.45 * beat), 0.0, 1.0)
		var p := Vector2(float(spot[0]) * vp.x, float(spot[1]) * vp.y)
		draw_circle(p, vp.y * 0.016, Color(1.0, 0.75, 0.30, a * 0.30))
		draw_circle(p, vp.y * 0.007, Color(1.0, 0.88, 0.55, a))


func _draw_flakes(vp: Vector2) -> void:
	# Snow in winter, drifting pollen/fireflies in summer.
	for flake: Array in _flakes:
		var y := fmod(float(flake[1]) + _time * float(flake[2]), 1.05)
		var x := float(flake[0]) \
			+ sin(_time * 0.7 + float(flake[4])) * 0.012
		var p := Vector2(x * vp.x, y * vp.y)
		if _winter:
			draw_circle(p, float(flake[3]),
				Color(1, 1, 1, 0.55 + 0.35 * sin(_time + float(flake[4]))))
		else:
			var a := 0.25 + 0.45 * pow(
				0.5 + 0.5 * sin(_time * 1.8 + float(flake[4])), 2.0)
			draw_circle(p, float(flake[3]) * 0.8,
				Color(1.0, 0.85, 0.40, a))


func _make_vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.05, 0.10, 0.06, 0.40))
	gradient.set_color(1, Color(0.05, 0.10, 0.06, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex
