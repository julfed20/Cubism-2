extends SceneTree
# Regression: zombie boss (owner request 2026-12-23) -- a huge
# zombie with a backpack of stones and a bat. Every 5th classic
# wave and the BR final wave; bat up close with a readable windup,
# lobbed stones with a marked landing ring at mid range, enrage
# (faster + triple throw) below 35% HP, and the wave cannot clear
# while the boss lives.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript

	# Cadence and stats (pure math).
	_check(not game_script.wave_has_boss(4, false), "boss: wave 4 must be boss-free")
	_check(game_script.wave_has_boss(5, false), "boss: classic wave 5 must have a boss")
	_check(not game_script.wave_has_boss(6, false), "boss: wave 6 must be boss-free")
	_check(game_script.wave_has_boss(10, false), "boss: classic wave 10 must have a boss")
	_check(not game_script.wave_has_boss(2, true), "boss: BR wave 2 must be boss-free")
	_check(game_script.wave_has_boss(3, true), "boss: BR final wave must have a boss")
	_check(game_script.boss_hp(5, false) >= 500.0, "boss: wave 5 HP must be a wall")
	_check(game_script.boss_hp(10, false) > game_script.boss_hp(5, false),
			"boss: HP must grow with the wave")
	_check(game_script.boss_bat_damage(5) > game_script.wave_zombie_damage(5),
			"boss: bat must hit harder than a bite")
	_check(game_script.boss_stone_damage(5) < game_script.boss_bat_damage(5),
			"boss: dodgeable stone must hit softer than the bat")
	_check(game_script.boss_speed() < game_script.wave_zombie_speed(5),
			"boss: huge boss must be slower than a normal zombie")

	var previous_locale: String = TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	_check(game_script.translate_match_status(
			"BOSS! Wave 5 — dodge the stones!")
			== "БОСС! Волна 5 — уворачивайся от камней!",
			"boss: announcement must translate")
	TranslationServer.set_locale(previous_locale)

	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena
	var player: GamePlayer = load("res://scenes/objects/Player.tscn") \
			.instantiate() as GamePlayer
	player.global_position = Vector2(20000, 20000)
	arena.add_child(player)
	await physics_frame

	var boss: GameZombie = load("res://scenes/objects/Zombie.tscn") \
			.instantiate() as GameZombie
	boss.is_boss = true
	boss.hunts_always = true
	boss.speed = game_script.boss_speed()
	boss.attack_damage = game_script.boss_bat_damage(5)
	boss.boss_stone_damage = game_script.boss_stone_damage(5)
	boss.get_node("Health").set("max_health", game_script.boss_hp(5, false))
	boss.global_position = player.global_position + Vector2(430, 0)
	arena.add_child(boss)
	await process_frame
	await physics_frame

	# Look: huge, geared, named, fat HP.
	_check(boss.animated_sprite.scale.x >= 1.1, "boss: sprite must be huge")
	_check(boss.get_node_or_null("BossShadow") != null, "boss: ground shadow missing")
	_check(boss.get_node_or_null("BossGear") == null,
			"boss: vector gear must be gone, sprite sheets only")
	for anim: String in ["idle", "walk", "attack", "throw", "death"]:
		_check(boss.animated_sprite.sprite_frames.has_animation(anim),
				"boss: sprite sheet animation missing: " + anim)
	var idle_frame: Texture2D = boss.animated_sprite.sprite_frames \
			.get_frame_texture("idle", 0)
	_check(idle_frame.get_width() == 192 and idle_frame.get_height() == 192,
			"boss: sprite frames must be 192px")
	# Walk cycle must really step (owner playtest 2026-12-23: the
	# generated sheet's four walk poses were near-identical, so the
	# boss glided with frozen legs). 8 frames, and the leg zone of
	# opposite contact/passing frames must differ a lot -- in both
	# the summer and the winter (Santa hat) sheets.
	_check(boss.animated_sprite.sprite_frames.get_frame_count("walk") == 8,
			"boss: walk cycle must have 8 stepping frames")
	for sheet_path: String in ["res://sprites/zombie/boss_walk.png",
			"res://sprites/winter/characters/boss_walk.png"]:
		var sheet_img: Image = (load(sheet_path) as Texture2D).get_image()
		_check(sheet_img.get_width() == 8 * 192
				and sheet_img.get_height() == 192,
				"boss: walk sheet must be 8x192px: " + sheet_path)
		for pair: Array in [[0, 4], [0, 2], [2, 6]]:
			var leg_diff: int = 0
			for y: int in range(96, 126):
				for x: int in range(192):
					if sheet_img.get_pixel(int(pair[0]) * 192 + x, y) \
							!= sheet_img.get_pixel(
									int(pair[1]) * 192 + x, y):
						leg_diff += 1
			_check(leg_diff > 600,
					"boss: walk frames %d/%d legs barely differ (%d px) in %s"
					% [pair[0], pair[1], leg_diff, sheet_path])
	_check(boss.get_node_or_null("BossPlate") != null, "boss: name plate missing")
	_check(boss.max_hp >= 500.0, "boss: max HP not applied, got %f" % boss.max_hp)
	_check(boss.collision_shape.scale.x >= 2.0, "boss: collision must be fat")
	# Freeze the feet for the attack checks: each phase sets the
	# exact range it wants instead of chasing a walking boss.
	boss.speed = 0.0

	# Mid range: pulls a stone from the backpack and lobs it; the
	# hero standing in the ring takes the stone damage.
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	var hp_before: float = player.hp
	boss.set("_throw_cooldown", 0.0)
	boss.set("_can_attack", true)
	var guard: int = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_THROW_WINDUP \
			and guard < 180:
		await physics_frame
		guard += 1
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_THROW_WINDUP,
			"boss: never started the stone-throw windup at mid range")
	_check(boss.animated_sprite.animation == "throw",
			"boss: throw sheet must play during the throw windup")
	_check(player.hp == hp_before, "boss: stone dealt instant damage")
	await _wait(2.2)
	_check(player.hp < hp_before,
			"boss: lobbed stone never landed on a standing hero")
	_check(player.hp >= hp_before - boss.boss_stone_damage - 1.0,
			"boss: one stone dealt more than its damage")

	# Dodging out of the ring makes the stone whiff.
	await _wait(1.6)
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	player.velocity = Vector2.ZERO
	player.set("knockback_velocity", Vector2.ZERO)
	hp_before = player.hp
	player.global_position = boss.global_position + Vector2(430, 0)
	boss.set("_throw_cooldown", 0.0)
	boss.set("_can_attack", true)
	guard = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_THROW_WINDUP \
			and guard < 180:
		await physics_frame
		guard += 1
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_THROW_WINDUP,
			"boss: second throw never started")
	player.global_position += Vector2(0, 420)
	await _wait(2.2)
	_check(player.hp == hp_before, "boss: stone hit a hero who left the ring")

	# Up close: bat swing with windup, heavy hit.
	await _wait(1.2)
	while boss.is_attacking:
		await physics_frame
	boss.set("_throw_cooldown", 99.0)
	player.velocity = Vector2.ZERO
	player.set("knockback_velocity", Vector2.ZERO)
	player.set("_invuln_timer", 0.0)
	player.set("_shield_timer", 0.0)
	hp_before = player.hp
	player.global_position = boss.global_position + Vector2(120, 0)
	boss.set("_can_attack", true)
	guard = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
			and guard < 180:
		await physics_frame
		guard += 1
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_BAT_WINDUP,
			"boss: never raised the bat up close")
	_check(boss.animated_sprite.animation == "attack",
			"boss: bat sheet must play during the bat windup")
	_check(player.hp == hp_before, "boss: bat dealt instant damage")
	await _wait(1.0)
	_check(player.hp <= hp_before - boss.attack_damage + 1.0,
			"boss: bat swing did not land for full damage")

	# Knockback resistance + enrage below 35% HP.
	var boss_pos: Vector2 = boss.global_position
	boss.take_damage(20.0, boss_pos + Vector2.LEFT, 340.0)
	_check(boss.knockback_velocity.length() < 80.0,
			"boss: bullets must barely move the boss")
	_check(not boss.boss_enraged, "boss: enraged too early")
	boss.take_damage(boss.max_hp * 0.7, boss_pos + Vector2.LEFT, 0.0)
	_check(boss.boss_enraged, "boss: must enrage below 35% HP")
	_check(boss.speed > game_script.boss_speed(),
			"boss: enraged boss must move faster")

	arena.queue_free()
	print("zombie_boss_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
