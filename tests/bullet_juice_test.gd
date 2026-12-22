extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: bullets leave a tapered tracer trail and spawn a coloured
# one-shot hit burst (zombie splat / wall sparks) that frees itself.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _bursts(arena: Node) -> Array:
	var found: Array = []
	for child in arena.get_children():
		if child is CPUParticles2D and child.name == "HitBurst":
			found.append(child)
	return found


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	arena.global_position = Vector2(20000, 20000)
	current_scene = arena

	# Tracer: flying bullet builds a multi-point fading trail behind it.
	var bullet: GameBullet = load("res://scenes/objects/Bullet.tscn").instantiate() as GameBullet
	bullet.global_position = Vector2(20100, 20100)
	bullet.network_position = bullet.global_position
	bullet.local_direction = Vector2.RIGHT
	bullet.local_speed = 700.0
	arena.add_child(bullet)
	await process_frame
	var trail := bullet.get_node_or_null("Tracer") as Line2D
	_check(trail != null, "bullet has no tracer trail")
	_check(trail != null and trail.top_level, "tracer is not top_level (would bend with bullet)")
	_check(trail != null and trail.gradient != null, "tracer has no fade gradient")
	for i in 14:
		await process_frame
	_check(trail != null and trail.points.size() >= 3,
			"tracer did not grow while flying (%d points)" % (trail.points.size() if trail else 0))
	if trail != null and trail.points.size() >= 2:
		_check(trail.points[-1].x > trail.points[0].x + 20.0,
				"tracer does not stretch behind the bullet")
		_check(trail.points.size() <= GameBullet.TRAIL_MAX_POINTS,
				"tracer exceeds its point cap")

	# Zombie hit: green splat burst at the impact point, damage applied.
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	arena.add_child(zombie)
	zombie.global_position = Vector2(20600, 20100)
	await process_frame
	var hp_before: float = float(zombie.health.get("current_health"))
	bullet._resolve_hit(zombie, Vector2(20590, 20100))
	var bursts := _bursts(arena)
	_check(bursts.size() == 1, "zombie hit spawned %d bursts, expected 1" % bursts.size())
	if bursts.size() == 1:
		var burst := bursts[0] as CPUParticles2D
		_check(burst.one_shot and burst.emitting, "hit burst is not one-shot emitting")
		_check(burst.global_position.distance_to(Vector2(20590, 20100)) < 1.0,
				"hit burst not at impact point")
		_check(burst.color.g > burst.color.r, "zombie burst is not green splat")
		_check(burst.amount >= 10, "hit burst too sparse for Android juice")
	if hp_before > 0.0:
		_check(float(zombie.health.get("current_health")) < hp_before, "bullet hit dealt no damage")

	# Burst frees itself, and the spent bullet is gone with it.
	await create_timer(0.8).timeout
	_check(_bursts(arena).is_empty(), "hit burst did not free itself")
	_check(not is_instance_valid(bullet), "spent bullet was not freed")

	# Wall hit: orange sparks, no damage target needed.
	var bullet2: GameBullet = load("res://scenes/objects/Bullet.tscn").instantiate() as GameBullet
	bullet2.global_position = Vector2(20100, 20300)
	bullet2.network_position = bullet2.global_position
	bullet2.local_direction = Vector2.RIGHT
	arena.add_child(bullet2)
	await process_frame
	var wall := StaticBody2D.new()
	arena.add_child(wall)
	bullet2._resolve_hit(wall, Vector2(20200, 20300))
	bursts = _bursts(arena)
	_check(bursts.size() == 1, "wall hit spawned %d bursts, expected 1" % bursts.size())
	if bursts.size() == 1:
		var spark := bursts[0] as CPUParticles2D
		_check(spark.color.r > spark.color.g and spark.color.g > spark.color.b,
				"wall burst is not orange sparks")

	print("Bullet juice regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
