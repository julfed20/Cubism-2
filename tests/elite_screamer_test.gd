extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: elite screamer (roadmap layer 2, second elite behaviour).
# It only screams with a pack in the ring, the ring is the honest
# frenzy radius, and killing/shoving it mid-inhale cuts the scream.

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


func _make_zombie(arena: Node2D, at: Vector2, screamer: bool) -> GameZombie:
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	zombie.is_screamer = screamer
	zombie.hunts_always = true
	zombie.attack_damage = 10.0
	zombie.speed = 0.0
	zombie.global_position = at
	arena.add_child(zombie)
	return zombie


func _wait_scream(zombie: GameZombie) -> bool:
	var guard: int = 0
	while zombie.special_action_code != GameZombie.SPECIAL_SCREAM \
			and guard < 300:
		await physics_frame
		guard += 1
	return zombie.special_action_code == GameZombie.SPECIAL_SCREAM


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Spawn cadence: classic wave 8+, slot %9==6, capped; BR wave 2 one.
	_check(not game_script.wave_zombie_is_screamer(7, 6, 0, false),
			"screamer must not appear before wave 8")
	_check(game_script.wave_zombie_is_screamer(8, 6, 0, false),
			"wave 8 slot 6 should be a screamer")
	_check(not game_script.wave_zombie_is_screamer(8, 7, 0, false),
			"non-slot spawn became a screamer")
	_check(not game_script.wave_zombie_is_screamer(8, 15, 1, false),
			"wave 8 must cap screamers at one")
	_check(game_script.wave_zombie_is_screamer(20, 6, 1, false),
			"wave 20 should allow a second screamer")
	_check(not game_script.wave_zombie_is_screamer(20, 15, 2, false),
			"screamers must cap at two")
	_check(game_script.wave_zombie_is_screamer(2, 6, 0, true),
			"BR wave 2 should field one screamer")
	_check(not game_script.wave_zombie_is_screamer(3, 6, 0, true),
			"BR screamer only in wave 2")
	_check(is_equal_approx(game_script.screamer_hp(100.0), 130.0),
			"screamer hp x1.3")
	var language_source: String = FileAccess.get_file_as_string(
			"res://autoloads/LanguageManager.gd")
	_check(language_source.contains("Зомби-крикун"),
			"Russian screamer announcement missing")
	_check(ResourceLoader.exists("res://sounds/screamer_scream.wav"),
			"scream sound missing")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame

	# Scream lands: pack inside the ring goes frenzied, zombie
	# outside it does not, the screamer itself is not buffed.
	_reset_player(player, Vector2(20000, 20000))
	var screamer: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-320, 0), true)
	var pack_a: GameZombie = _make_zombie(arena,
			screamer.global_position + Vector2(-120, 40), false)
	var pack_b: GameZombie = _make_zombie(arena,
			screamer.global_position + Vector2(-60, -110), false)
	var outsider: GameZombie = _make_zombie(arena,
			screamer.global_position + Vector2(-GameZombie.SCREAM_RADIUS - 160, 0),
			false)
	await process_frame
	_check(screamer.modulate.is_equal_approx(GameZombie.SCREAMER_TINT),
			"screamer is not tinted violet")
	_check(screamer.get_node_or_null("ScreamerMark") != null,
			"screamer sound-arc mark missing")
	_check(await _wait_scream(screamer), "screamer never inhaled")
	_check(is_equal_approx(screamer.telegraph_length,
			GameZombie.SCREAM_RADIUS),
			"scream ring must show the exact frenzy radius")
	await _wait(GameZombie.SCREAM_WINDUP + 0.3)
	_check(pack_a.is_frenzied and pack_b.is_frenzied,
			"pack inside the ring must go frenzied")
	_check(is_equal_approx(pack_a.frenzy_speed_multiplier(),
			GameZombie.FRENZY_SPEED_MULT), "frenzy speed multiplier wrong")
	_check(not outsider.is_frenzied,
			"zombie outside the ring went frenzied")
	_check(not screamer.is_frenzied, "screamer buffed itself")
	_check(player.hp == 100.0, "scream itself must not damage the hero")
	# Frenzy wears off.
	await _wait(GameZombie.FRENZY_SECONDS + 0.3)
	_check(not pack_a.is_frenzied, "frenzy never wore off")
	screamer.queue_free()
	pack_a.queue_free()
	pack_b.queue_free()
	outsider.queue_free()
	await physics_frame

	# Alone it does not scream: no pack worth waking.
	_reset_player(player, Vector2(24000, 20000))
	var lonely: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-320, 0), true)
	await _wait(3.0)
	_check(lonely.special_action_code != GameZombie.SPECIAL_SCREAM,
			"lonely screamer screamed at nobody")
	lonely.queue_free()
	await physics_frame

	# Killing it mid-inhale cuts the scream: pack stays calm.
	_reset_player(player, Vector2(28000, 20000))
	var screamer2: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-320, 0), true)
	var pack_c: GameZombie = _make_zombie(arena,
			screamer2.global_position + Vector2(-120, 0), false)
	var pack_d: GameZombie = _make_zombie(arena,
			screamer2.global_position + Vector2(0, -120), false)
	_check(await _wait_scream(screamer2), "second screamer never inhaled")
	screamer2.take_damage(9999.0, player.global_position, 0.0)
	await _wait(GameZombie.SCREAM_WINDUP + 0.3)
	_check(not pack_c.is_frenzied and not pack_d.is_frenzied,
			"killed screamer still woke the pack")
	pack_c.queue_free()
	pack_d.queue_free()
	await physics_frame

	# A solid shove interrupts the inhale; it survives, silent.
	_reset_player(player, Vector2(32000, 20000))
	var screamer3: GameZombie = _make_zombie(arena,
			player.global_position + Vector2(-320, 0), true)
	var pack_e: GameZombie = _make_zombie(arena,
			screamer3.global_position + Vector2(-120, 0), false)
	var pack_f: GameZombie = _make_zombie(arena,
			screamer3.global_position + Vector2(0, 120), false)
	_check(await _wait_scream(screamer3), "third screamer never inhaled")
	screamer3.take_damage(1.0, player.global_position, 320.0)
	await _wait(GameZombie.SCREAM_WINDUP + 0.3)
	_check(not pack_e.is_frenzied and not pack_f.is_frenzied,
			"shoved screamer still woke the pack")
	_check(not screamer3.dead, "shove should interrupt, not kill")
	screamer3.queue_free()
	pack_e.queue_free()
	pack_f.queue_free()

	arena.queue_free()
	print("elite_screamer_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
