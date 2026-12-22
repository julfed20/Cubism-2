extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: the hero has a real frame-by-frame animation (hero_sheet.png:
# idle 4 / walk 8 / dash 2), not the old jerky procedural bob/squash of one
# static sprite. Walk phase follows travelled distance (feet plant), idle
# is a calm breathing loop, stopping settles onto a contact pose, dash
# uses lunge poses, remote heroes animate from replicated movement, and
# shooting juice (muzzle flash + recoil + damage numbers) still works.

var failures: int = 0
const STEP: float = 1.0 / 60.0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _drive(player: GamePlayer, steps: int, move_per_step: Vector2) -> Array[int]:
	var frames: Array[int] = []
	var body := player.get_node("Sprite2D") as Sprite2D
	for i in steps:
		player.global_position += move_per_step
		player._update_body_animation(STEP)
		frames.append(body.frame)
	return frames


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(500, 500)
	await process_frame
	var body := player.get_node("Sprite2D") as Sprite2D
	_check(body != null, "hero body sprite missing")
	_check(body.hframes == 8 and body.vframes == 3,
			"hero sheet must be 8x3 frames, got %dx%d" % [body.hframes, body.vframes])
	# Drive animation deterministically instead of relying on frame rate.
	player.set_process(false)
	player._last_anim_position = player.global_position

	# Idle: calm breathing row only, no bob/squash transform jitter.
	var base_pos: Vector2 = body.position
	var base_scale: Vector2 = body.scale
	var idle_frames := _drive(player, 30, Vector2.ZERO)
	for f in idle_frames:
		_check(f >= GamePlayer.HERO_IDLE_FRAME_BASE
				and f < GamePlayer.HERO_IDLE_FRAME_BASE + GamePlayer.HERO_IDLE_FRAMES,
				"idle shows non-idle frame %d" % f)
	_check(body.position == base_pos and body.scale == base_scale,
			"idle transform jitters (pos %s scale %s)" % [body.position, body.scale])

	# Walk one full stride cycle (80 px at full speed): nearly all 8 walk
	# frames appear and the cycle lands back on a contact pose.
	var walk_frames := _drive(player, 24, Vector2(player.speed * STEP, 0))
	var distinct := {}
	for f in walk_frames:
		_check(f >= GamePlayer.HERO_WALK_FRAME_BASE
				and f < GamePlayer.HERO_WALK_FRAME_BASE + GamePlayer.HERO_WALK_FRAMES,
				"walking shows non-walk frame %d" % f)
		distinct[f] = true
	_check(distinct.size() >= 7,
			"walk cycle shows only %d distinct frames" % distinct.size())
	# (float phase may land a hair under 1.0 cycle: last frame is fine)
	_check(body.frame in [GamePlayer.HERO_WALK_FRAME_BASE + GamePlayer.HERO_WALK_FRAMES - 1,
			GamePlayer.HERO_WALK_FRAME_BASE, GamePlayer.HERO_WALK_FRAME_BASE + 1],
			"80 px should complete one stride cycle, ended on frame %d" % body.frame)
	_check(body.position == base_pos and body.scale == base_scale,
			"walk transform jitters (old bob/squash is back)")

	# Half speed = half the frame rate (phase follows distance).
	var slow_frames := _drive(player, 24, Vector2(player.speed * 0.5 * STEP, 0))
	var slow_distinct := {}
	for f in slow_frames:
		slow_distinct[f] = true
	_check(slow_distinct.size() <= 6,
			"slow walk cycles too fast: %d frames in 40 px" % slow_distinct.size())

	# Stopping settles through a contact pose into idle, never freezes
	# mid-step.
	_drive(player, 90, Vector2.ZERO)
	_check(body.frame < GamePlayer.HERO_IDLE_FRAMES,
			"hero did not settle into idle after stopping, frame %d" % body.frame)

	# Dash: lunge poses from the dash row, then back to walk/idle.
	player._start_dash(Vector2.RIGHT)
	_drive(player, 3, Vector2(player.speed * 3.1 * STEP, 0))
	_check(body.frame >= GamePlayer.HERO_DASH_FRAME_BASE
			and body.frame < GamePlayer.HERO_DASH_FRAME_BASE + 2,
			"dash does not show a lunge pose, frame %d" % body.frame)
	player._dash_timer = 0.0
	_drive(player, 90, Vector2.ZERO)
	_check(body.frame < GamePlayer.HERO_IDLE_FRAMES,
			"hero stuck after dash, frame %d" % body.frame)

	# Remote hero: animates from replicated movement and flips toward the
	# replicated aim, with a dead zone when aiming straight up.
	player.is_local = false
	player.network_aim_angle = PI
	var remote_frames := _drive(player, 24, Vector2(-player.speed * STEP, 0))
	var remote_distinct := {}
	for f in remote_frames:
		remote_distinct[f] = true
	_check(remote_distinct.size() >= 7,
			"remote hero does not walk-cycle (%d frames)" % remote_distinct.size())
	_check(body.flip_h, "hero body does not flip when aiming left")
	player.network_aim_angle = -PI / 2.0
	_drive(player, 3, Vector2.ZERO)
	_check(body.flip_h, "aiming straight up flickers the body flip")
	player.network_aim_angle = 0.0
	_drive(player, 3, Vector2.ZERO)
	_check(not body.flip_h, "hero body does not flip back when aiming right")
	player.is_local = true
	_drive(player, 90, Vector2.ZERO)

	# Shooting on the spot: muzzle flash shows, weapon recoils, both settle,
	# and the legs keep their idle/walk state (no body snap).
	var flash := player.get_node_or_null("WeaponPivot/MuzzleFlash") as Polygon2D
	_check(flash != null, "muzzle flash node missing")
	player.shoot()
	player._update_recoil(STEP)
	_check(flash != null and flash.visible, "muzzle flash not visible after shooting")
	_check(player.weapon_sprite.position.x < 20.0,
			"weapon did not recoil (x=%.1f)" % player.weapon_sprite.position.x)
	for i in 20:
		player._update_recoil(STEP)
	_check(flash != null and not flash.visible, "muzzle flash stuck visible")
	_check(is_equal_approx(player.weapon_sprite.position.x, 20.0),
			"weapon did not return after recoil (x=%.1f)" % player.weapon_sprite.position.x)

	# Zombie hit spawns a floating damage number with the damage value.
	player.set_process(true)
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	arena.add_child(zombie)
	zombie.global_position = Vector2(700, 500)
	await process_frame
	zombie.take_damage(17.0, player.global_position, 0.0)
	var found := false
	for child in arena.get_children():
		if child is Label and (child as Label).text == "17":
			found = true
	_check(found, "no floating damage number after zombie hit")

	print("Hero animation regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
