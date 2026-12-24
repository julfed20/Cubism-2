extends SceneTree
# Regression (owner playtest 2026-12-24): after the safe tutorial
# flowed into Classic in the same scene, no zombie could hurt the
# hero -- HP stayed 100 next to the boss, inside an exploder ring
# and in spitter acid -- and the boss swung his bat with no visible
# windup. Two causes: graduation granted the 3 s grace shield with
# maxf semantics, so the tutorial's 9999 s shield kept running; and
# a repeat attack never restarted the finished attack sheet, so the
# boss froze on the last bat-down frame while the telegraph ring
# cycled. This drives the real tutorial -> Classic chain and then
# real bites and bat swings in that same scene.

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
	var previous_stage: int = GameState.onboarding_stage
	var previous_launch_stage: int = GameState._launch_stage
	var previous_advanced: bool = GameState._onboarding_advanced
	var previous_tutorial_done: bool = GameState.tutorial_done
	var previous_mode: String = GameState.current_mode
	var previous_level: int = GameState.current_level
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	GameState.current_mode = "classic"
	GameState.current_level = 1
	GameState.tutorial_done = false
	GameState.onboarding_stage = GameState.STAGE_TUTORIAL
	GameState._launch_stage = GameState.STAGE_TUTORIAL
	GameState._onboarding_advanced = false
	GameState._tutorial_pending = true

	var game: Node = load("res://scenes/Game.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	await process_frame
	_check(bool(game.get("tutorial_active")),
			"tut-damage: safe tutorial staged")
	var player: GamePlayer = game.call("_find_player", 1)
	_check(player != null, "tut-damage: hero present")
	if player == null:
		quit(1)
		return

	# While the lesson runs the hero really is protected.
	_check(player.shield_seconds_left() > 100.0,
			"tut-damage: safe-place shield up in the tutorial, left %f"
			% player.shield_seconds_left())
	var hp_before: float = player.hp
	player.take_contact_damage(50.0,
			player.global_position + Vector2.LEFT * 40.0, 0.0)
	_check(player.hp == hp_before,
			"tut-damage: hero hurt during the safe tutorial")

	# Graduation: same scene becomes Classic, shield drops to the
	# short grace -- not the tutorial's 9999 s.
	var hud: Node = game.get_node("HUD")
	hud.call("finish_tutorial", false)
	await process_frame
	await process_frame
	_check(not bool(game.get("tutorial_active"))
			and int(game.get("wave_number")) == 1,
			"tut-damage: tutorial handed over to Classic wave 1")
	_check(player.shield_seconds_left() <= 3.0
			and player.shield_seconds_left() > 0.0,
			"tut-damage: grace shield replaces the tutorial shield, left %f"
			% player.shield_seconds_left())
	# Hold the wave spawner so only the staged zombies can bite.
	game.set("_wave_pending_spawns", 0)
	game.set("_wave_intermission_timer", 9999.0)
	await _wait(3.4)
	_check(not player.is_shielded()
			and player.shield_seconds_left() <= 0.0,
			"tut-damage: grace shield expired, left %f"
			% player.shield_seconds_left())

	var entities: Node = game.get_node("MapContainer/Entities")

	# A normal zombie in reach bites for real damage, twice, and the
	# second bite raises the arms again instead of freezing.
	var biter: GameZombie = game.call("_make_wave_zombie",
			"tut_damage_biter", player.global_position + Vector2(55, 0),
			500.0, 0.0, false, 10.0)
	entities.add_child(biter, true)
	hp_before = player.hp
	var guard: int = 0
	while player.hp >= hp_before and guard < 300:
		await physics_frame
		guard += 1
	_check(player.hp < hp_before,
			"tut-damage: zombie bite dealt no damage after the tutorial")
	guard = 0
	var second_windup_seen: bool = false
	while guard < 300:
		# Keep the hero in reach despite bite knockback.
		player.velocity = Vector2.ZERO
		player.set("knockback_velocity", Vector2.ZERO)
		player.global_position = biter.global_position + Vector2(55, 0)
		if biter.is_winding_up:
			second_windup_seen = true
			break
		await physics_frame
		guard += 1
	_check(second_windup_seen, "tut-damage: zombie never bit a second time")
	_check(biter.animated_sprite.animation == "attack"
			and biter.animated_sprite.is_playing()
			and biter.animated_sprite.frame <= 2,
			"tut-damage: second bite sheet frozen (anim %s frame %d playing %s)"
			% [biter.animated_sprite.animation,
					biter.animated_sprite.frame,
					str(biter.animated_sprite.is_playing())])
	biter.queue_free()
	await physics_frame

	# The boss up close: visible bat windup, heavy hit with
	# knockback, the NEXT swing raises the bat again, and stepping
	# out during the windup makes it whiff.
	player.velocity = Vector2.ZERO
	player.set("knockback_velocity", Vector2.ZERO)
	player.set("_invuln_timer", 0.0)
	var boss: GameZombie = game.call("_make_wave_zombie",
			"tut_damage_boss", player.global_position + Vector2(120, 0),
			620.0, 0.0, false, 25.0, true)
	entities.add_child(boss, true)
	await physics_frame
	hp_before = player.hp
	guard = 0
	while boss.boss_action_code != GameZombie.BOSS_ACTION_BAT_WINDUP \
			and guard < 300:
		await physics_frame
		guard += 1
	_check(boss.boss_action_code == GameZombie.BOSS_ACTION_BAT_WINDUP,
			"tut-damage: boss never started the bat windup up close")
	_check(boss.animated_sprite.animation == "attack"
			and boss.animated_sprite.is_playing()
			and boss.animated_sprite.frame <= 2,
			"tut-damage: bat sheet not raising (anim %s frame %d playing %s)"
			% [boss.animated_sprite.animation,
					boss.animated_sprite.frame,
					str(boss.animated_sprite.is_playing())])
	_check(player.hp == hp_before,
			"tut-damage: bat dealt instant damage during the windup")
	var hero_at: Vector2 = player.global_position
	await _wait(1.0)
	_check(player.hp < hp_before,
			"tut-damage: bat swing dealt no damage after the tutorial")
	_check(player.global_position.distance_to(hero_at) > 20.0
			or player.knockback_velocity.length() > 20.0,
			"tut-damage: bat swing did not knock the hero back")

	# Second swing while the hero stays in range: the sheet must
	# restart from the raised-bat frames, not sit bat-down.
	guard = 0
	var second_swing_seen: bool = false
	while guard < 400:
		player.velocity = Vector2.ZERO
		player.set("knockback_velocity", Vector2.ZERO)
		player.global_position = boss.global_position + Vector2(120, 0)
		if boss.boss_action_code == GameZombie.BOSS_ACTION_BAT_WINDUP:
			second_swing_seen = true
			break
		await physics_frame
		guard += 1
	_check(second_swing_seen, "tut-damage: boss never swung a second time")
	_check(boss.animated_sprite.animation == "attack"
			and boss.animated_sprite.is_playing()
			and boss.animated_sprite.frame <= 2,
			"tut-damage: second bat swing frozen bat-down (frame %d playing %s)"
			% [boss.animated_sprite.frame,
					str(boss.animated_sprite.is_playing())])
	# Step out of the strike ring during the windup: whiff.
	hp_before = player.hp
	player.global_position = boss.global_position + Vector2(620, 0)
	await _wait(1.2)
	_check(player.hp == hp_before,
			"tut-damage: bat hit a hero who left the strike ring")

	game.queue_free()
	await process_frame
	GameState.onboarding_stage = previous_stage
	GameState._launch_stage = previous_launch_stage
	GameState._onboarding_advanced = previous_advanced
	GameState.tutorial_done = previous_tutorial_done
	GameState.current_mode = previous_mode
	GameState.current_level = previous_level
	GameState._save_progress()
	print("tutorial_damage_test failures: %d" % failures)
	quit(0 if failures == 0 else 1)
