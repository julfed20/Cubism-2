extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: elite exploder (roadmap layer 2, first elite behaviour).
# Fuse ring is honest, detonation hurts hero and pack, leaving the
# ring / killing it / shoving it all defuse.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _reset_player(player: GamePlayer, at: Vector2) -> void:
	player.global_position = at
	player.velocity = Vector2.ZERO
	player.hp = 100.0
	player.get_node("Health").set("current_health", 100.0)
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	player.set("_last_stand_used", false)


func _make_exploder(arena: Node2D, at: Vector2) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.is_exploder = true
	zombie.hunts_always = true
	zombie.attack_damage = 15.0
	zombie.speed = 90.0
	zombie.global_position = at
	arena.add_child(zombie)
	return zombie


func _wait_fuse(zombie: GameZombie) -> bool:
	var guard: int = 0
	while zombie.special_action_code != GameZombie.SPECIAL_FUSE \
			and guard < 180:
		await physics_frame
		guard += 1
	return zombie.special_action_code == GameZombie.SPECIAL_FUSE


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence: classic wave 6+, slot %8==4, capped; BR final 1.
	_check(not game_script.wave_zombie_is_exploder(5, 4, 0, false),
			"exploder must not appear before wave 6")
	_check(game_script.wave_zombie_is_exploder(6, 4, 0, false),
			"wave 6 slot 4 should be an exploder")
	_check(not game_script.wave_zombie_is_exploder(6, 5, 0, false),
			"non-slot spawn became an exploder")
	_check(not game_script.wave_zombie_is_exploder(6, 12, 2, false),
			"wave 6 must cap exploders at two")
	_check(game_script.wave_zombie_is_exploder(18, 4, 2, false),
			"wave 18 should allow a third exploder")
	_check(not game_script.wave_zombie_is_exploder(18, 12, 3, false),
			"exploders must cap at three")
	_check(game_script.wave_zombie_is_exploder(3, 4, 0, true),
			"BR final wave should field one exploder")
	_check(not game_script.wave_zombie_is_exploder(2, 4, 0, true),
			"BR exploder only in the final wave")
	_check(is_equal_approx(game_script.exploder_hp(100.0), 115.0),
			"exploder hp x1.15")
	# Blast falloff: full centre, 40% edge, zero outside.
	_check(is_equal_approx(GameZombie.blast_damage(100.0, 0.0), 100.0),
			"blast centre must deal full damage")
	_check(is_equal_approx(GameZombie.blast_damage(100.0,
			GameZombie.BLAST_RADIUS), 40.0),
			"blast edge must deal 40%")
	_check(GameZombie.blast_damage(100.0, GameZombie.BLAST_RADIUS + 1.0) == 0.0,
			"blast must not reach past the ring")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Взрывная коряга"),
			"Russian exploder announcement missing")
	_check(Analytics.EVENTS.has("elite_event"),
			"elite_event missing from analytics whitelist")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame

	# Detonation: hero inside the ring takes falloff damage and the
	# pack zombie beside the exploder dies to its own elite.
	_reset_player(player, Vector2(20000, 20000))
	var exploder: GameZombie = _make_exploder(arena,
			player.global_position + Vector2(-100, 0))
	var pack: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	pack.hunts_always = true
	pack.global_position = exploder.global_position + Vector2(-110, 0)
	arena.add_child(pack)
	await process_frame
	_check(exploder.modulate.is_equal_approx(GameZombie.EXPLODER_TINT),
			"exploder is not tinted red")
	_check(exploder.get_node_or_null("ExploderMark") != null,
			"exploder ember mark missing")
	_check(await _wait_fuse(exploder), "exploder never lit its fuse")
	_check(is_equal_approx(exploder.telegraph_length,
			GameZombie.BLAST_RADIUS),
			"fuse ring must show the exact blast radius")
	await _wait(GameZombie.FUSE_SECONDS + 0.3)
	_check(player.hp < 100.0 and player.hp > 70.0,
			"detonation should wound but not one-shot (hp=%s)" % player.hp)
	_check(pack.dead or pack.hp <= 0.0,
			"blast must hurt the exploder's own pack")
	_check(exploder.dead, "exploder must spend itself detonating")

	# Leaving the ring during the fuse is safe.
	_reset_player(player, Vector2(24000, 20000))
	var exploder2: GameZombie = _make_exploder(arena,
			player.global_position + Vector2(-100, 0))
	_check(await _wait_fuse(exploder2), "second exploder never lit fuse")
	player.global_position += Vector2(500, 0)
	await _wait(GameZombie.FUSE_SECONDS + 0.3)
	_check(player.hp == 100.0,
			"hero outside the ring took blast damage (hp=%s)" % player.hp)
	_check(exploder2.dead, "second exploder should still detonate")

	# Killing it with the fuse lit defuses: no explosion.
	_reset_player(player, Vector2(28000, 20000))
	var exploder3: GameZombie = _make_exploder(arena,
			player.global_position + Vector2(-100, 0))
	_check(await _wait_fuse(exploder3), "third exploder never lit fuse")
	exploder3.take_damage(9999.0, player.global_position, 0.0)
	await _wait(GameZombie.FUSE_SECONDS + 0.3)
	_check(player.hp == 100.0,
			"defused exploder still exploded (hp=%s)" % player.hp)

	# A solid shove interrupts the fuse; it survives, defused.
	_reset_player(player, Vector2(32000, 20000))
	var exploder4: GameZombie = _make_exploder(arena,
			player.global_position + Vector2(-100, 0))
	_check(await _wait_fuse(exploder4), "fourth exploder never lit fuse")
	exploder4.take_damage(1.0, player.global_position, 320.0)
	await _wait(GameZombie.FUSE_SECONDS + 0.3)
	_check(player.hp == 100.0,
			"shoved exploder still exploded (hp=%s)" % player.hp)
	_check(not exploder4.dead, "shove should defuse, not kill")
	exploder4.queue_free()

	arena.queue_free()
	print("elite_exploder_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
