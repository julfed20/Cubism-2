extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression (playtest 2026-12-23): idle / walk / attack / death were
# three different zombies -- different clothes, colours and proportions
# -- so the character changed identity whenever the animation switched.
# The idle/attack/death sheets are now derived from the walk sheet by
# tools/generate_zombie_sheets.py. This guards the identity (shared
# palette, attack frame 0 == idle frame 0, no frame bleed), the attack
# timing (swipe frame starts when the strike lands) and facing.

var failures: int = 0
# Cartoon palette 2026-12-23: same teal shirt, softer (was 37,136,129).
const TEAL_SHIRT := Color8(42, 131, 117)
const OLD_ATTACK_BEIGE := Color8(134, 125, 102)


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _frame_image(frames: SpriteFrames, anim: StringName, index: int) -> Image:
	var tex: Texture2D = frames.get_frame_texture(anim, index)
	if tex is AtlasTexture:
		var atlas := tex as AtlasTexture
		return atlas.atlas.get_image().get_region(Rect2i(atlas.region))
	return tex.get_image()


func _has_color(img: Image, wanted: Color) -> bool:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.9 and c.is_equal_approx(wanted):
				return true
	return false


func _run() -> void:
	var frames: SpriteFrames = load("res://sprites/zombie/ZombieFrames.tres")
	_check(frames != null, "ZombieFrames.tres missing")
	for anim in [&"idle", &"walk", &"attack", &"death"]:
		_check(frames.has_animation(anim), "zombie animation %s missing" % anim)
	_check(frames.get_frame_count(&"idle") == 4, "idle must have 4 frames")
	_check(frames.get_frame_count(&"walk") == 6, "walk must have 6 frames")
	_check(frames.get_frame_count(&"attack") == 5, "attack must have 5 frames")

	# Same character in every state: the walk zombie's teal shirt is in
	# idle, attack and the first death frame; the old attack zombie's
	# beige shirt is gone.
	for anim in [&"idle", &"attack", &"death"]:
		var img := _frame_image(frames, anim, 0)
		_check(_has_color(img, TEAL_SHIRT),
				"%s frame 0 is not the walk zombie (no teal shirt)" % anim)
		_check(not _has_color(img, OLD_ATTACK_BEIGE),
				"%s still shows the old beige-shirt zombie" % anim)

	# Entering the attack must not pop: attack frame 0 == idle frame 0.
	var idle0 := _frame_image(frames, &"idle", 0)
	var attack0 := _frame_image(frames, &"attack", 0)
	_check(idle0.get_data() == attack0.get_data(),
			"attack frame 0 differs from idle frame 0 (visible pop)")

	# No frame bleed / clipped claws: nothing touches the left/right
	# frame edges, feet stay on the walk baseline.
	for anim in [&"idle", &"attack"]:
		for i in frames.get_frame_count(anim):
			var img := _frame_image(frames, anim, i)
			var used := img.get_used_rect()
			_check(used.position.x > 0 and used.end.x < 64,
					"%s frame %d bleeds to the frame edge %s" % [anim, i, used])
			_check(used.end.y >= 60 and used.end.y <= 63,
					"%s frame %d feet off baseline %s" % [anim, i, used])

	# Attack timing matches the combat clock: frames 0-1 fill the
	# windup, the swipe (frame 2) starts as the strike lands, and the
	# whole animation covers windup + cooldown.
	var speed := frames.get_animation_speed(&"attack")
	var windup_frames := (frames.get_frame_duration(&"attack", 0)
			+ frames.get_frame_duration(&"attack", 1)) / speed
	_check(is_equal_approx(windup_frames, GameZombie.ATTACK_WINDUP),
			"swipe starts at %.3fs, strike lands at %.3fs"
			% [windup_frames, GameZombie.ATTACK_WINDUP])
	var total := 0.0
	for i in frames.get_frame_count(&"attack"):
		total += frames.get_frame_duration(&"attack", i) / speed
	_check(is_equal_approx(total, GameZombie.ATTACK_WINDUP + 1.0),
			"attack animation %.3fs != windup+cooldown %.3fs"
			% [total, GameZombie.ATTACK_WINDUP + 1.0])

	# Live zombie: states pick the right animation, the runner's fast
	# cycle does not speed up the attack clock, and the zombie faces
	# the hero it strikes.
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate()
	arena.add_child(player)
	# Far from other tests' leftovers and out of aggro range, so
	# the AI does not attack before the state checks.
	player.global_position = Vector2(4700, 5000)
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate()
	zombie.is_runner = true
	arena.add_child(zombie)
	zombie.global_position = Vector2(5000, 5000)
	await process_frame
	zombie.set_physics_process(false)
	player.set_physics_process(false)
	var sprite := zombie.get_node("AnimatedSprite2D") as AnimatedSprite2D

	zombie._update_animation(false)
	_check(sprite.animation == &"idle", "standing zombie not idle: %s" % sprite.animation)
	zombie._update_animation(true)
	_check(sprite.animation == &"walk", "moving zombie not walking: %s" % sprite.animation)
	_check(is_equal_approx(sprite.speed_scale, 1.45),
			"runner walk cycle should be 1.45x, got %s" % sprite.speed_scale)

	player.global_position = Vector2(4940, 5000)
	var hp_before: float = player.hp
	zombie.facing_left = false  # stale facing: hero is on the left
	zombie._attack(player)
	_check(zombie.facing_left, "zombie does not face the hero it attacks")
	zombie._update_animation(false)
	_check(sprite.animation == &"attack",
			"attacking zombie not in attack animation: %s" % sprite.animation)
	_check(is_equal_approx(sprite.speed_scale, 1.0),
			"runner attack must play at 1x to match the strike, got %s"
			% sprite.speed_scale)
	_check(sprite.flip_h, "attack sprite not flipped toward the hero")
	await create_timer(0.2).timeout
	_check(is_equal_approx(player.hp, hp_before),
			"damage landed during the windup, before the swipe frame")
	await create_timer(1.3).timeout
	_check(player.hp < hp_before, "strike never damaged the hero in range")
	_check(not zombie.is_attacking, "zombie stuck in attacking state")
	zombie._update_animation(false)
	_check(sprite.animation == &"idle",
			"zombie did not settle back to idle: %s" % sprite.animation)

	print("Zombie animation regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
