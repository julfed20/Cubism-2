extends Node
## Autonomous QA bot playtest (owner request 2026-12-24: Muse tests
## the game itself instead of the owner finding bugs on his phone).
##
## Plays the REAL scenes end to end like a player path, with a
## softlock timeout on every step:
##   ring win -> ring death -> tutorial (move/explore/aim with an
##   empty magazine) -> medkit lesson with a FULL inventory ->
##   Classic waves 1..5 (chest, field shop, perk choice, zombie
##   bite, boss bat animation + damage, death/respawn) ->
##   solo BR plane/parachute/landing -> menu -> settings scroll.
##
## The bot drives the virtual joystick, aim direction and the same
## shoot()/reload()/choose_perk()/buy calls the HUD buttons call;
## bullets, zombies, chests and waves are the real game systems.
## Navigation shortcuts (teleport next to a chest/boss) are used
## only to reach the system under test, never to fake its result.
##
## Usage:
##   godot --headless --path . res://tools/qa_bot_playtest.tscn -- out_dir=/abs/dir
##   xvfb-run godot --resolution 2400x1080 --path . \
##     res://tools/qa_bot_playtest.tscn -- out_dir=/abs/dir
## Exit code 0 = every step passed, 1 = at least one FAIL.
## Optional: only=ring|tutorial|classic|br|menu

var _out_dir: String = "/tmp/qa_bot"
var _only: String = ""
var _passes: int = 0
var _fails: Array[String] = []
var _saved: Dictionary = {}
var _debug_ticks: int = 0
var _debug: bool = false


func _ready() -> void:
	# Perk cards pause the solo match; the bot must still be able
	# to tap a card.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		var parts := a.split("=", true, 1)
		if parts.size() == 2 and parts[0] == "out_dir":
			_out_dir = parts[1]
		elif parts.size() == 2 and parts[0] == "only":
			_only = parts[1]
		elif parts.size() == 2 and parts[0] == "debug":
			_debug = parts[1] == "1"
	DirAccess.make_dir_recursive_absolute(_out_dir)
	_run.call_deferred()


func _check(step: String, condition: bool, detail: String = "") -> bool:
	if condition:
		_passes += 1
		print("QA_STEP PASS ", step, " ", detail)
	else:
		_fails.append(step + " " + detail)
		print("QA_STEP FAIL ", step, " ", detail)
	return condition


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Poll a condition every frame; false = softlock timeout.
## process_frame (not physics_frame): the solo BR drop pauses the
## tree, and physics frames stop while the cutscene plays.
func _until(condition: Callable, timeout_seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(condition.call()):
			return true
		await get_tree().process_frame
	return bool(condition.call())


func _shot(file_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _out_dir.path_join(file_name)
	img.save_png(path)
	print("QA_SHOT ", path, " ", img.get_size())


func _save_state() -> void:
	_saved = {
		"stage": GameState.onboarding_stage,
		"launch_stage": GameState._launch_stage,
		"advanced": GameState._onboarding_advanced,
		"tutorial_done": GameState.tutorial_done,
		"mode": GameState.current_mode,
		"level": GameState.current_level,
		"tips": GameState.context_tips_done.duplicate(),
		"control_mode": SettingsManager.control_mode,
		"game_mode": NetworkManager.game_mode,
		"map_name": NetworkManager.map_name,
	}


func _restore_state() -> void:
	GameState.onboarding_stage = int(_saved.get("stage", GameState.STAGE_DONE))
	GameState._launch_stage = int(_saved.get("launch_stage", GameState.STAGE_DONE))
	GameState._onboarding_advanced = bool(_saved.get("advanced", false))
	GameState.tutorial_done = bool(_saved.get("tutorial_done", true))
	GameState.current_mode = str(_saved.get("mode", "classic"))
	GameState.current_level = int(_saved.get("level", 1))
	GameState.context_tips_done = (_saved.get("tips", {}) as Dictionary).duplicate()
	GameState._save_progress()
	SettingsManager.set_control_mode(str(_saved.get("control_mode", "auto")))
	NetworkManager.game_mode = str(_saved.get("game_mode", "battle_royale"))
	NetworkManager.map_name = str(_saved.get("map_name", "Island"))


func _new_game(mode: String, stage: int) -> Node:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	NetworkManager.game_mode = mode
	NetworkManager.map_name = "Island"
	GameState.current_mode = mode
	GameState.current_level = 1
	GameState.onboarding_stage = stage
	GameState._launch_stage = stage
	GameState._onboarding_advanced = false
	GameState._instant_action_pending = stage == GameState.STAGE_RING
	GameState._tutorial_pending = stage == GameState.STAGE_TUTORIAL
	GameState.tutorial_done = stage == GameState.STAGE_DONE
	var game: Node = load("res://scenes/Game.tscn").instantiate()
	# Must be a direct child of root: current_scene assignment is
	# refused otherwise, and player.shoot() spawns bullets through
	# get_tree().current_scene -- shots would silently vanish.
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	return game


func _free_game(game: Node) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(game):
		game.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


func _player(game: Node) -> GamePlayer:
	var player: GamePlayer = game.call("_find_player", 1) as GamePlayer
	if player != null:
		# In a real launch change_scene_to_file sets current_scene
		# before the Game scene spawns the hero, so player._ready
		# finds UI/DeathPanel and connects respawn_requested. The
		# harness embeds the scene, so wire it the same way here.
		var panel: Node = game.get_node_or_null("UI/DeathPanel")
		if panel != null and panel.has_signal("respawn_requested") \
				and not panel.is_connected("respawn_requested",
				Callable(player, "_respawn")):
			panel.connect("respawn_requested", Callable(player, "_respawn"))
	return player


func _joystick(game: Node) -> Control:
	return game.get_node("HUD/HUDRoot/VirtualJoystick") as Control


func _set_joystick(game: Node, value: Vector2) -> void:
	_joystick(game).set("value", value)


func _enemies() -> Array:
	var out: Array = []
	for node: Node in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(node) and node.get("dead") != true:
			out.append(node)
	return out


func _nearest_enemy(player: GamePlayer) -> Node2D:
	var best: Node2D = null
	var best_dist: float = INF
	for node: Variant in _enemies():
		var enemy := node as Node2D
		var dist: float = enemy.global_position.distance_to(player.global_position)
		if dist < best_dist:
			best_dist = dist
			best = enemy
	return best


## One bot combat tick: aim at the nearest enemy, shoot, reload an
## empty magazine, kite away when crowded, close in when far.
var _focus: Node2D = null
var _last_bot_pos: Vector2 = Vector2.INF
var _stuck_ticks: int = 0
var _unstuck_until_msec: int = 0
var _unstuck_dir: Vector2 = Vector2.RIGHT
var _unstuck_side: float = 1.0


func _combat_tick(game: Node, player: GamePlayer) -> void:
	if not is_instance_valid(player) or player.hp <= 0.0:
		return
	# A hurt player uses a medkit instead of dying with it in pocket.
	if player.hp < 45.0 and player.item_count("medkit") > 0:
		for i: int in range(player.inventory.max_slots):
			if str(player.inventory.get_slot(i).get("id", "")) == "medkit":
				player.use_item(i)
				break
	# Focus fire: switching to whichever zombie is nearest spreads
	# damage over the whole ring and runs the magazines dry.
	var enemy: Node2D = null
	var nearest: Node2D = _nearest_enemy(player)
	if nearest != null and nearest.global_position.distance_to(
			player.global_position) < 115.0:
		# Something is about to bite: shoot that, not the focus.
		enemy = nearest
		_focus = enemy
	elif is_instance_valid(_focus) and _focus.get("dead") != true \
			and _focus.global_position.distance_to(player.global_position) < 560.0:
		enemy = _focus
	else:
		enemy = nearest
		_focus = enemy
	if enemy == null:
		_set_joystick(game, Vector2.ZERO)
		return
	var to_enemy: Vector2 = enemy.global_position - player.global_position
	player.set("_mobile_aim_direction", to_enemy.normalized())
	var weapon_id: String = str(player.current_weapon.get("id", ""))
	if not weapon_id.is_empty() and int(player.magazine.get(weapon_id, 0)) <= 0:
		player.reload()
		if int(player.magazine.get(weapon_id, 0)) <= 0:
			# Dry gun: swap to another loaded weapon like a player.
			for i: int in range(player.inventory.max_slots):
				var slot_id: String = str(
						player.inventory.get_slot(i).get("id", ""))
				if slot_id in ["pistol", "smg", "shotgun", "rifle"] \
						and slot_id != weapon_id \
						and int(player.magazine.get(slot_id, 0)) > 0:
					player.select_inventory_slot(i)
					break
	# Dry gun and coins in pocket: buy field-shop ammo like a player.
	if not weapon_id.is_empty() \
			and int(player.magazine.get(weapon_id, 0)) <= 0 \
			and player.reserve_ammo_for(weapon_id) <= 0 \
			and player.coins >= 45:
		game.call("buy_supply_authoritative", 1, "ammo", weapon_id)
	# Only fire at a range where bullets reliably connect; running
	# dry at a distant ring is how a careless player dies.
	if to_enemy.length() <= 350.0:
		player.shoot()
	# Flee the centroid of everything close, not just the target:
	# in a ring, backing away from one zombie walks into another.
	var threat: Vector2 = Vector2.ZERO
	var nearest_dist: float = INF
	for node: Variant in _enemies():
		var other := node as Node2D
		var away: Vector2 = player.global_position - other.global_position
		var dist: float = away.length()
		nearest_dist = minf(nearest_dist, dist)
		if dist < 300.0 and dist > 0.01:
			threat += away.normalized() * (300.0 - dist) / 300.0
	if nearest_dist < 170.0 and threat.length() > 0.01:
		_set_joystick(game, threat.normalized())
		if nearest_dist < 120.0 and player.dash_ready():
			player.try_dash(threat.normalized())
	elif to_enemy.length() > 340.0:
		_set_joystick(game, to_enemy.normalized())
	else:
		# Strafe sideways: keeps distance and dodges lunges/spit.
		_set_joystick(game, to_enemy.normalized().orthogonal() * 0.7)
	# Unstuck: pushing the stick but not moving = wall. Slide
	# along it for a moment like a player would.
	var stick: Vector2 = _joystick(game).get("value")
	if _last_bot_pos.is_finite() \
			and player.global_position.distance_to(_last_bot_pos) < 0.6 \
			and stick.length() > 0.3:
		_stuck_ticks += 1
	else:
		_stuck_ticks = 0
	_last_bot_pos = player.global_position
	if _stuck_ticks > 45:
		_stuck_ticks = 0
		_unstuck_side = -_unstuck_side
		_unstuck_dir = stick.normalized().orthogonal() * _unstuck_side
		_unstuck_until_msec = Time.get_ticks_msec() + 1200
		if player.dash_ready():
			player.try_dash(_unstuck_dir)
	if Time.get_ticks_msec() < _unstuck_until_msec:
		_set_joystick(game, _unstuck_dir)


## Fight until `done` or the softlock timeout; returns done reached.
func _fight_until(game: Node, player: GamePlayer, done: Callable,
		timeout_seconds: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if bool(done.call()):
			_set_joystick(game, Vector2.ZERO)
			return true
		if not is_instance_valid(player):
			break
		if player.hp <= 0.0 or bool(player.get("_dead")):
			await get_tree().physics_frame
			continue
		_combat_tick(game, player)
		_debug_ticks += 1
		if _debug and _debug_ticks % 120 == 0:
			var enemy: Node2D = _nearest_enemy(player)
			print("QA_DEBUG fight hp=%.0f mag=%s enemy_dist=%s enemy_hp=%s aim=%s pos=%s" % [
					player.hp, str(player.magazine),
					str(int(enemy.global_position.distance_to(
					player.global_position))) if enemy != null else "none",
					str(enemy.get("hp")) if enemy != null else "-",
					str(player.get("_mobile_aim_direction")),
					str(player.global_position)])
			print("QA_DEBUG inv=", player.inventory.make_snapshot(),
					" reserve_smg=", player.reserve_ammo_for("smg"))
		await get_tree().physics_frame
	_set_joystick(game, Vector2.ZERO)
	return bool(done.call())


func _hud_bounds_ok(game: Node, label: String) -> void:
	var viewport_rect := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var bad: Array[String] = []
	var root: Node = game.get_node_or_null("HUD/HUDRoot")
	if root == null:
		_check(label + ":hud_bounds", false, "no HUDRoot")
		return
	for child: Node in root.get_children():
		var control := child as Control
		if control == null or not control.visible:
			continue
		var rect: Rect2 = control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		if not viewport_rect.grow(6.0).encloses(rect):
			bad.append("%s %s" % [control.name, str(rect)])
	_check(label + ":hud_bounds", bad.is_empty(),
			"viewport=%s out=%s" % [str(viewport_rect.size), str(bad)])


func _run() -> void:
	_save_state()
	SettingsManager.set_control_mode("mobile")
	seed(20261224)
	var wanted: Array = _only.split(",", false)
	if _only.is_empty() or "ring" in wanted:
		await _scenario_ring_win()
	if _only.is_empty() or "tutorial" in wanted:
		await _scenario_ring_death_tutorial_medkit()
	if _only.is_empty() or "classic" in wanted:
		await _scenario_classic()
	if _only.is_empty() or "br" in wanted:
		await _scenario_br()
	if _only.is_empty() or "menu" in wanted:
		await _scenario_menu_settings()
	_restore_state()
	print("QA_BOT_RESULT passes=%d fails=%d" % [_passes, _fails.size()])
	for failure: String in _fails:
		print("QA_BOT_FAIL ", failure)
	get_tree().quit(0 if _fails.is_empty() else 1)


# ---------------------------------------------------------------- ring win
func _scenario_ring_win() -> void:
	var game: Node = _new_game("classic", GameState.STAGE_RING)
	await _wait(0.5)
	var player: GamePlayer = _player(game)
	if not _check("ring:staged", bool(game.get("opening_action_active"))
			and player != null, "opening_action=%s" % str(game.get("opening_action_active"))):
		await _free_game(game)
		return
	_check("ring:zombies", _enemies().size() >= 10,
			"alive=%d" % _enemies().size())
	await _wait(2.2)
	await _shot("01-ring.png")
	_hud_bounds_ok(game, "ring")
	Engine.time_scale = 2.5
	var hp_before: float = player.hp
	if _debug:
		print("QA_DEBUG ring inventory=", player.inventory.make_snapshot(),
				" magazine=", player.magazine, " pos=", player.global_position)
	var won: bool = await _fight_until(game, player,
			func() -> bool: return (bool(game.get("match_finished"))
				or bool(game.get("tutorial_active"))), 90.0)
	won = won and bool(game.get("match_finished"))
	Engine.time_scale = 1.0
	_check("ring:win_by_shooting", won and player.hp > 0.0,
			"defeated=%s hp=%.0f->%.0f weapon=%s magazine=%s" % [
			str(game.get("zombies_defeated")), hp_before, player.hp,
			str(player.current_weapon.get("id", "")), str(player.magazine)])
	_check("ring:win_earns_menu",
			GameState.onboarding_stage == GameState.STAGE_DONE,
			"stage=%d" % GameState.onboarding_stage)
	await _shot("02-ring-won.png")
	await _free_game(game)


# ------------------------------------------- ring death -> tutorial -> medkit
func _scenario_ring_death_tutorial_medkit() -> void:
	var game: Node = _new_game("classic", GameState.STAGE_RING)
	await _wait(0.5)
	var player: GamePlayer = _player(game)
	var hud: Node = game.get_node("HUD")
	# Stand still: ring zombies must really bite HP down to death.
	Engine.time_scale = 2.5
	var hp_start: float = player.hp
	var hp_dropped: bool = await _until(
			func() -> bool: return player.hp < hp_start - 5.0, 30.0)
	_check("ring_death:zombie_bites_damage", hp_dropped,
			"hp=%.0f->%.0f" % [hp_start, player.hp])
	var tutorial_started: bool = await _until(
			func() -> bool: return bool(game.get("tutorial_active")), 60.0)
	Engine.time_scale = 1.0
	_check("ring_death:tutorial_same_scene", tutorial_started,
			"tutorial_active=%s" % str(game.get("tutorial_active")))
	if not tutorial_started:
		await _free_game(game)
		return
	await _wait(0.4)
	await _shot("03-tutorial-move.png")
	_check("tutorial:step_move", str(hud.call("tutorial_step_name")) == "move",
			"step=%s" % str(hud.call("tutorial_step_name")))
	# Move: real joystick drag must move the hero and advance the step.
	var pos_before: Vector2 = player.global_position
	_set_joystick(game, Vector2.RIGHT)
	var moved: bool = await _until(func() -> bool:
			return str(hud.call("tutorial_step_name")) != "move", 10.0)
	# The step completes on the drag itself; keep holding the stick
	# and verify the hero really walks.
	await _wait(0.8)
	_check("tutorial:move_step", moved
			and player.global_position.distance_to(pos_before) > 20.0,
			"step=%s moved=%.0f" % [str(hud.call("tutorial_step_name")),
			player.global_position.distance_to(pos_before)])
	# Explore: walk for real (change heading if a wall stops us).
	var explore_deadline: int = Time.get_ticks_msec() + 40000
	var headings: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN,
			Vector2.LEFT, Vector2.UP, Vector2(1, 1).normalized(),
			Vector2(-1, 1).normalized()]
	var heading_index: int = 0
	var last_pos: Vector2 = player.global_position
	var stuck_since: int = Time.get_ticks_msec()
	while str(hud.call("tutorial_step_name")) == "explore" \
			and Time.get_ticks_msec() < explore_deadline:
		_set_joystick(game, headings[heading_index % headings.size()])
		await _wait(0.4)
		if player.global_position.distance_to(last_pos) < 8.0:
			if Time.get_ticks_msec() - stuck_since > 1600:
				heading_index += 1
				stuck_since = Time.get_ticks_msec()
		else:
			last_pos = player.global_position
			stuck_since = Time.get_ticks_msec()
	_set_joystick(game, Vector2.ZERO)
	_check("tutorial:explore_step",
			str(hud.call("tutorial_step_name")) == "aim",
			"step=%s" % str(hud.call("tutorial_step_name")))
	await _shot("04-tutorial-aim.png")
	# Aim step with an EMPTY magazine and empty reserve: the game must
	# reload for the player (owner rule), then real shots kill the enemy.
	var weapon_id: String = str(player.current_weapon.get("id", ""))
	if weapon_id.is_empty():
		for i: int in range(player.inventory.max_slots):
			var slot_id: String = str(player.inventory.get_slot(i).get("id", ""))
			if slot_id in ["pistol", "smg", "shotgun", "rifle"]:
				player.select_inventory_slot(i)
				weapon_id = slot_id
				break
	player.magazine[weapon_id] = 0
	for i: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(i).get("id", "")) == "ammo_" + weapon_id:
			player.inventory.remove_from_slot(i, 9999)
	var auto_reloaded: bool = await _until(func() -> bool:
			return int(player.magazine.get(weapon_id, 0)) > 0, 8.0)
	_check("tutorial:empty_magazine_auto_reload", auto_reloaded,
			"weapon=%s loaded=%s auto_count=%s" % [weapon_id,
			str(player.magazine.get(weapon_id, 0)),
			str(hud.call("tutorial_auto_reload_count"))])
	var graduated: bool = await _fight_until(game, player,
			func() -> bool: return not bool(hud.call("is_tutorial_active")), 40.0)
	_check("tutorial:shoot_enemy_graduates", graduated
			and not bool(game.get("tutorial_active"))
			and int(game.get("wave_number")) == 1,
			"wave=%s tutorial_active=%s" % [str(game.get("wave_number")),
			str(game.get("tutorial_active"))])
	await _wait(0.6)
	await _shot("05-classic-after-tutorial.png")
	_hud_bounds_ok(game, "tutorial_graduation")
	# Owner playtest bug: after the tutorial zombies dealt no
	# damage at all. A wave-1 zombie must really bite HP down.
	var wave_zombie: Node2D = await _until_enemy(game, player, 40.0)
	if _check("post_tutorial:wave1_zombie_spawns", wave_zombie != null, ""):
		var hp_before_bite: float = player.hp
		player.global_position = wave_zombie.global_position + Vector2(46, 0)
		var bite_deadline: int = Time.get_ticks_msec() + 20000
		while Time.get_ticks_msec() < bite_deadline \
				and player.hp >= hp_before_bite:
			if is_instance_valid(wave_zombie) \
					and wave_zombie.global_position.distance_to(
					player.global_position) > 70.0:
				player.global_position = wave_zombie.global_position \
						+ Vector2(46, 0)
			await get_tree().physics_frame
		_check("post_tutorial:zombie_bite_damages",
				player.hp < hp_before_bite,
				"hp=%.0f->%.0f (known owner bug if FAIL)" % [
				hp_before_bite, player.hp])
	await _medkit_lesson_full_inventory(game, player, hud)
	await _free_game(game)


func _medkit_lesson_full_inventory(game: Node, player: GamePlayer,
		hud: Node) -> void:
	# Owner playtest bug: lesson sends a hurt hero to a chest for a
	# medkit while the inventory is full -- pickup must not softlock.
	GameState.context_tips_done.erase("medkit_lesson")
	player.set("_shield_timer", 0.0)
	# Wound through the health component like real damage: the
	# medkit-swap gate reads health.current_health, not player.hp.
	player.hp = 35.0
	if is_instance_valid(player.health):
		player.health.set("current_health", 35.0)
	# Fill every slot; keep the gun, add junk incl. ammo for guns the
	# hero does not own. No medkit anywhere: drop any the hero
	# already carries from earlier loot first.
	for i: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(i).get("id", "")) == "medkit":
			player.inventory.remove_from_slot(i, 9999)
	var junk: Array[String] = ["ammo_rifle", "ammo_shotgun", "tar_bomb",
			"pulse_beacon", "noise_lure", "sentry_tower", "miner_helmet",
			"bulletproof_vest", "ammo_pistol"]
	for item_id: String in junk:
		player.inventory.add_item(item_id, 1)
	var free_slots: int = 0
	for i: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(i).get("id", "")).is_empty():
			free_slots += 1
	_check("medkit:inventory_full_setup", free_slots == 0
			and player.item_count("medkit") == 0,
			"free=%d medkits=%d" % [free_slots, player.item_count("medkit")])
	var lesson_started: bool = bool(hud.call("show_medkit_lesson"))
	_check("medkit:lesson_starts", lesson_started, "")
	if not lesson_started:
		return
	await _wait(0.4)
	await _shot("06-medkit-lesson.png")
	var chest: Node2D = hud.get("_medkit_target") as Node2D
	if not _check("medkit:chest_target", chest != null, ""):
		return
	# Walk onto the chest (teleport next to it, then real contact).
	player.global_position = chest.global_position + Vector2(30, 0)
	var opened: bool = await _until(
			func() -> bool: return (not is_instance_valid(chest)
			or bool(chest.get("opened"))), 10.0)
	_check("medkit:chest_opens", opened, "")
	await _wait(0.8)
	# Find the dropped medkit on the ground and walk over it.
	var ground_medkit: Node2D = null
	for node: Node in get_tree().get_nodes_in_group("ground_item"):
		if str(node.get("item_id")) == "medkit":
			ground_medkit = node as Node2D
	if ground_medkit == null:
		for node: Node in game.get_node("MapContainer/Entities").get_children():
			if str(node.get("item_id")) == "medkit":
				ground_medkit = node as Node2D
	# The hero stands next to the chest, so the medkit may already
	# be picked up (full-inventory swap) before this check runs.
	_check("medkit:dropped_on_ground",
			ground_medkit != null or player.item_count("medkit") > 0, "")
	if ground_medkit != null:
		player.global_position = ground_medkit.global_position
		await _wait(1.2)
		# Nudge around it like a player circling the drop.
		for offset: Vector2 in [Vector2(24, 0), Vector2(-24, 0),
				Vector2(0, 24), Vector2(0, -24), Vector2.ZERO]:
			if player.item_count("medkit") > 0:
				break
			player.global_position = ground_medkit.global_position + offset
			await _wait(0.5)
	var picked: bool = player.item_count("medkit") > 0
	_check("medkit:pickup_with_full_inventory", picked,
			"medkits=%d hp=%.0f (known owner bug if FAIL)" % [
			player.item_count("medkit"), player.hp])
	await _shot("07-medkit-pickup.png")
	if picked:
		var hp_before: float = player.hp
		for i: int in range(player.inventory.max_slots):
			if str(player.inventory.get_slot(i).get("id", "")) == "medkit":
				player.use_item(i)
				break
		await _wait(0.4)
		_check("medkit:heal_works", player.hp > hp_before,
				"hp=%.0f->%.0f" % [hp_before, player.hp])


# ------------------------------------------------------------- classic run
func _scenario_classic() -> void:
	var game: Node = _new_game("classic", GameState.STAGE_DONE)
	await _wait(0.8)
	var player: GamePlayer = _player(game)
	if not _check("classic:starts", player != null
			and int(game.get("wave_number")) == 1,
			"wave=%s" % str(game.get("wave_number"))):
		await _free_game(game)
		return
	await _shot("08-classic-wave1.png")
	_hud_bounds_ok(game, "classic")
	await _classic_chest_and_shop(game, player)
	await _classic_zombie_bite(game, player)
	# Fight waves 1..4; choose the wave-3 perk when offered.
	Engine.time_scale = 2.0
	var perk_chosen: String = ""
	var boss_seen: bool = false
	var deadline: int = Time.get_ticks_msec() + 480000
	while Time.get_ticks_msec() < deadline:
		if player.hp <= 0.0 or bool(player.get("_dead")):
			# Death with a spare life is part of the run: wait for
			# the respawn and keep fighting.
			await get_tree().physics_frame
			continue
		var offers: Dictionary = game.get("_perk_offers")
		if perk_chosen.is_empty() and offers.has(1) \
				and not (offers[1] as Array).is_empty():
			perk_chosen = str((offers[1] as Array)[0])
			Engine.time_scale = 1.0
			await _shot("09-perk-choice.png")
			_hud_bounds_ok(game, "perk_choice")
			game.call("choose_perk", perk_chosen)
			await _wait(0.5)
			Engine.time_scale = 2.0
		if int(game.get("wave_number")) >= 5 and bool(game.call("_boss_alive")):
			boss_seen = true
			break
		_combat_tick(game, player)
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	_set_joystick(game, Vector2.ZERO)
	_check("classic:perk_choice_applies", not perk_chosen.is_empty()
			and (player.has_perk(perk_chosen)
			or perk_chosen.begins_with("filler")),
			"perk=%s owned=%s" % [perk_chosen, str(player.perk_ids())])
	_check("classic:reaches_boss_wave5", boss_seen,
			"wave=%s defeated=%s hp=%.0f" % [str(game.get("wave_number")),
			str(game.get("zombies_defeated")), player.hp])
	if boss_seen:
		await _classic_boss_fight(game, player)
		await _classic_death_respawn(game, player)
	await _free_game(game)


func _classic_chest_and_shop(game: Node, player: GamePlayer) -> void:
	var chest: Node2D = null
	var best_dist: float = INF
	for node: Node in game.get_node("MapContainer/Entities").get_children():
		if node is GameChest and not bool(node.get("opened")):
			var dist: float = (node as Node2D).global_position.distance_to(
					player.global_position)
			if dist < best_dist:
				best_dist = dist
				chest = node as Node2D
	if _check("classic:chest_exists", chest != null, ""):
		var items_before: int = 0
		for i: int in range(player.inventory.max_slots):
			items_before += int(player.inventory.get_slot(i).get("amount", 0))
		var chest_pos: Vector2 = chest.global_position
		player.global_position = chest_pos + Vector2(26, 0)
		var opened: bool = await _until(
				func() -> bool: return (not is_instance_valid(chest)
				or bool(chest.get("opened"))), 10.0)
		_check("classic:chest_opens_on_contact", opened, "")
		await _wait(1.0)
		# Circle the loot pile to pick things up.
		for offset: Vector2 in [Vector2.ZERO, Vector2(40, 0), Vector2(-40, 0),
				Vector2(0, 40), Vector2(0, -40), Vector2(28, 28),
				Vector2(-28, -28)]:
			player.global_position = chest_pos + offset
			await _wait(0.35)
		var items_after: int = 0
		for i: int in range(player.inventory.max_slots):
			items_after += int(player.inventory.get_slot(i).get("amount", 0))
		_check("classic:chest_loot_pickup", items_after > items_before,
				"items %d->%d coins=%d" % [items_before, items_after,
				player.coins])
		await _shot("08b-chest-loot.png")
	# Field shop: bot wallet top-up, then a real purchase.
	player.coins += 300
	var coins_before: int = player.coins
	var medkits_before: int = player.item_count("medkit")
	var bought: bool = bool(game.call("buy_supply_authoritative", 1, "medkit"))
	_check("classic:field_shop_buy_medkit", bought
			and player.coins < coins_before
			and player.item_count("medkit") > medkits_before,
			"coins %d->%d medkits %d->%d" % [coins_before, player.coins,
			medkits_before, player.item_count("medkit")])


func _classic_zombie_bite(game: Node, player: GamePlayer) -> void:
	var zombie: Node2D = await _until_enemy(game, player, 20.0)
	if not _check("classic:zombie_spawns", zombie != null, ""):
		return
	player.set("_shield_timer", 0.0)
	player.hp = player.max_hp
	player.global_position = zombie.global_position + Vector2(46, 0)
	var hp_before: float = player.hp
	var animations: Dictionary = {}
	var deadline: int = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline and player.hp >= hp_before:
		if is_instance_valid(zombie):
			var sprite: AnimatedSprite2D = zombie.get("animated_sprite")
			if sprite != null:
				animations[str(sprite.animation)] = true
			# Stay in bite range like a careless player.
			if zombie.global_position.distance_to(player.global_position) > 70.0:
				player.global_position = zombie.global_position + Vector2(46, 0)
		await get_tree().physics_frame
	_check("classic:zombie_bite_damages", player.hp < hp_before,
			"hp=%.0f->%.0f animations=%s" % [hp_before, player.hp,
			str(animations.keys())])
	await _shot("08c-zombie-bite.png")


func _until_enemy(game: Node, player: GamePlayer,
		timeout_seconds: float) -> Node2D:
	var deadline: int = Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		var enemy: Node2D = _nearest_enemy(player)
		if enemy != null:
			return enemy
		await get_tree().physics_frame
	return null


func _classic_boss_fight(game: Node, player: GamePlayer) -> void:
	var boss: Node2D = null
	for node: Variant in _enemies():
		if bool((node as Node).get("is_boss")):
			boss = node as Node2D
	if not _check("boss:present_wave5", boss != null, ""):
		return
	# Clear the escort so the observation is about the boss alone.
	for node: Variant in _enemies():
		if node != boss:
			(node as Node).call("take_damage", 99999.0,
					(node as Node2D).global_position, 0.0)
	player.set("_shield_timer", 0.0)
	player.hp = player.max_hp
	player.global_position = boss.global_position + Vector2(150, 0)
	var hp_before: float = player.hp
	var actions: Dictionary = {}
	var animations: Dictionary = {}
	var deadline: int = Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline:
		if not is_instance_valid(boss) or bool(boss.get("dead")):
			break
		actions[int(boss.get("boss_action_code"))] = true
		var sprite: AnimatedSprite2D = boss.get("animated_sprite")
		if sprite != null:
			animations[str(sprite.animation)] = true
		if boss.global_position.distance_to(player.global_position) > 190.0:
			player.global_position = boss.global_position + Vector2(150, 0)
		if actions.has(1) and actions.has(3) and player.hp < hp_before:
			break
		await get_tree().physics_frame
	await _shot("10-boss-fight.png")
	_check("boss:bat_windup_and_swing", actions.has(1) and actions.has(3),
			"action_codes=%s animations=%s (known owner bug if FAIL)" % [
			str(actions.keys()), str(animations.keys())])
	_check("boss:bat_damages_hero", player.hp < hp_before,
			"hp=%.0f->%.0f" % [hp_before, player.hp])
	# Now really shoot the boss dead.
	Engine.time_scale = 3.0
	player.hp = player.max_hp
	var boss_hp_before: float = float(boss.get("hp"))
	var killed: bool = await _fight_until(game, player,
			func() -> bool: return (not is_instance_valid(boss)
			or bool(boss.get("dead"))), 120.0)
	Engine.time_scale = 1.0
	_check("boss:killable_by_shooting", killed,
			"boss_hp=%.0f->%s" % [boss_hp_before,
			str(boss.get("hp")) if is_instance_valid(boss) else "freed"])


func _classic_death_respawn(game: Node, player: GamePlayer) -> void:
	# If the boss fight already killed the hero, let that respawn
	# finish first so this measures a fresh death.
	if bool(player.get("_dead")):
		await _until(func() -> bool: return not bool(player.get("_dead")), 30.0)
	var lives_before: int = int(game.call("lives_left", 1))
	player.set("_shield_timer", 0.0)
	player.health.set("current_health", 5.0)
	player.hp = 5.0
	var zombie: Node2D = _nearest_enemy(player)
	if zombie == null:
		# Wait for the next wave to provide an executioner.
		Engine.time_scale = 3.0
		zombie = await _until_enemy(game, player, 60.0)
		Engine.time_scale = 1.0
	if not _check("classic:death_setup_enemy", zombie != null,
			"lives=%d" % lives_before):
		return
	player.global_position = zombie.global_position + Vector2(46, 0)
	var died: bool = await _until(
			func() -> bool: return (player.hp <= 0.0
			or bool(player.get("_dead"))), 30.0)
	_check("classic:hero_can_die", died, "hp=%.0f" % player.hp)
	await _shot("11-death.png")
	var respawned: bool = await _until(
			func() -> bool: return (player.hp > 0.0
			and not bool(player.get("_dead"))), 30.0)
	_check("classic:respawn_with_spare_life", respawned
			and int(game.call("lives_left", 1)) < lives_before,
			"hp=%.0f lives %d->%d" % [player.hp, lives_before,
			int(game.call("lives_left", 1))])
	await _shot("12-respawn.png")


# ------------------------------------------------------------------ BR drop
func _scenario_br() -> void:
	var game: Node = _new_game("battle_royale", GameState.STAGE_DONE)
	await _wait(0.8)
	var player: GamePlayer = _player(game)
	if not _check("br:starts", player != null, ""):
		await _free_game(game)
		return
	var drop: Node = null
	for node: Node in game.get_children():
		for child: Node in node.get_children():
			if child is BrDrop:
				drop = child
	if _debug:
		print("QA_DEBUG br mode=", NetworkManager.game_mode,
			" is_br=", game.call("is_battle_royale_mode"),
			" children=", game.get_children().map(
				func(n: Node) -> String: return n.name))
	_check("br:plane_cutscene", drop != null and player.is_airborne,
			"airborne=%s phase=%s" % [str(player.is_airborne),
			str(drop.get("phase")) if drop != null else "no drop"])
	await _shot("13-br-plane.png")
	if drop == null:
		await _free_game(game)
		return
	# Wait for the flight phase, then press JUMP like a player.
	var flying: bool = await _until(
			func() -> bool: return int(drop.get("phase")) == 1, 20.0)
	_check("br:flight_phase", flying, "phase=%s" % str(drop.get("phase")))
	await _shot("14-br-flight.png")
	drop.call("jump")
	var parachuting: bool = await _until(
			func() -> bool: return int(drop.get("phase")) == 2, 5.0)
	_check("br:jump_opens_parachute", parachuting,
			"phase=%s" % str(drop.get("phase")))
	await _wait(1.0)
	await _shot("15-br-parachute.png")
	var landed: bool = await _until(
			func() -> bool: return not player.is_airborne, 40.0)
	_check("br:lands_and_plays", landed and player.hp > 0.0,
			"airborne=%s hp=%.0f pos=%s" % [str(player.is_airborne),
			player.hp, str(player.global_position)])
	await _wait(0.8)
	await _shot("16-br-landed.png")
	_hud_bounds_ok(game, "br_landed")
	await _free_game(game)


# ------------------------------------------------------------ menu/settings
func _scenario_menu_settings() -> void:
	var menu: Node = load("res://scenes/MainMenu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene = menu
	await _wait(1.2)
	await _shot("17-menu.png")
	var buttons: int = 0
	var small_text: Array[String] = []
	var stack: Array[Node] = [menu]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		stack.append_array(node.get_children())
		if node is Button and (node as Button).visible:
			buttons += 1
		if node is Label and (node as Label).visible \
				and not (node as Label).text.strip_edges().is_empty():
			var size: int = (node as Label).get_theme_font_size("font_size")
			if size > 0 and size < 24:
				small_text.append("%s=%d '%s'" % [node.name, size,
						(node as Label).text.left(24)])
	_check("menu:buttons_present", buttons >= 3, "buttons=%d" % buttons)
	_check("menu:no_small_text", small_text.is_empty(), str(small_text))
	menu.queue_free()
	await get_tree().process_frame

	var settings: Node = load("res://scenes/Settings.tscn").instantiate()
	get_tree().root.add_child(settings)
	get_tree().current_scene = settings
	await _wait(0.8)
	await _shot("18-settings.png")
	var scroll: ScrollContainer = settings.get_node_or_null("Scroll") as ScrollContainer
	# At a big window the whole form fits and there is nothing to
	# scroll; the owner rule is about phone-sized screens, so check
	# at the base viewport where the form is taller than the screen.
	var window_size_before: Vector2i = get_window().size
	get_window().size = Vector2i(1366, 768)
	await _wait(0.5)
	if _check("settings:scroll_exists", scroll != null, ""):
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		var max_scroll: float = bar.max_value - bar.page
		scroll.scroll_vertical = int(max_scroll)
		await _wait(0.5)
		await _shot("19-settings-scrolled.png")
		_check("settings:scrolls_to_bottom", max_scroll > 0.0
				and scroll.scroll_vertical >= int(max_scroll) - 2,
				"max=%.0f at=%d" % [max_scroll, scroll.scroll_vertical])
	get_window().size = window_size_before
	settings.queue_free()
	await get_tree().process_frame
