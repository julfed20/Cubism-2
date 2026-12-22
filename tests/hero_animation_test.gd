extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: the hero must not slide as a static sprite — procedural
# bob/squash/lean/flip while moving, muzzle flash + recoil when shooting,
# and floating damage numbers when a zombie is hit.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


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

	# Walk right in small steps: bob and squash must move the sprite.
	var min_y := INF
	var max_y := -INF
	var saw_squash := false
	for i in 40:
		player.global_position += Vector2(3.2, 0)
		await process_frame
		min_y = minf(min_y, body.position.y)
		max_y = maxf(max_y, body.position.y)
		if absf(body.scale.y - 1.0) > 0.01:
			saw_squash = true
	_check(max_y - min_y > 1.5, "hero does not bob while walking (range %.2f)" % (max_y - min_y))
	_check(saw_squash, "hero does not squash/stretch while walking")

	# Body flips toward the aim side (remote-aim path).
	player.is_local = false
	player.network_aim_angle = PI
	await process_frame
	await process_frame
	_check(body.flip_h, "hero body does not flip when aiming left")
	player.network_aim_angle = 0.0
	await process_frame
	await process_frame
	_check(not body.flip_h, "hero body does not flip back when aiming right")
	player.is_local = true

	# Shooting: muzzle flash shows, weapon recoils, then both settle.
	var flash := player.get_node_or_null("WeaponPivot/MuzzleFlash") as Polygon2D
	_check(flash != null, "muzzle flash node missing")
	player.shoot()
	player._update_recoil(0.016)
	_check(flash != null and flash.visible, "muzzle flash not visible after shooting")
	_check(player.weapon_sprite.position.x < 20.0,
			"weapon did not recoil (x=%.1f)" % player.weapon_sprite.position.x)
	await create_timer(0.25).timeout
	_check(flash != null and not flash.visible, "muzzle flash stuck visible")
	_check(is_equal_approx(player.weapon_sprite.position.x, 20.0),
			"weapon did not return after recoil (x=%.1f)" % player.weapon_sprite.position.x)

	# Zombie hit spawns a floating damage number with the damage value.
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
