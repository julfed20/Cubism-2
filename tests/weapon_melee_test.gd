extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: empty magazine -> the hero swings the GUN (owner request
# 2026-12-23), not fists. Weapon damage/cooldown per gun, windup ->
# strike arc on the weapon sprite, hit lands at the strike moment,
# alternating swing side, fists only with no gun equipped.

var failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	NetworkManager.set_mode(NetworkManager.Mode.SINGLE)
	var saved_control_mode: String = SettingsManager.control_mode
	SettingsManager.control_mode = "mobile"
	var arena := Node2D.new()
	root.add_child(arena)
	current_scene = arena

	# Pure swing curve: starts at aim, winds back, crosses aim during
	# the strike, overshoots, settles back to aim.
	_check(is_equal_approx(GamePlayer.weapon_swing_offset(0.0, 2.0, 1.0), 0.0),
		"swing does not start at aim")
	_check(GamePlayer.weapon_swing_offset(0.28, 2.0, 1.0) < -1.1,
		"windup does not pull the gun back over the shoulder")
	_check(GamePlayer.weapon_swing_offset(0.62, 2.0, 1.0) > 0.6,
		"strike does not sweep through past the aim line")
	_check(is_equal_approx(GamePlayer.weapon_swing_offset(1.0, 2.0, 1.0), 0.0),
		"swing does not settle back to aim")
	_check(GamePlayer.weapon_swing_offset(0.28, 2.0, -1.0) > 1.1,
		"backhand swing does not mirror the windup")
	_check(GamePlayer.weapon_swing_reach(0.28, 34.0) < 20.0,
		"gun is not tucked in on the windup")
	_check(GamePlayer.weapon_swing_reach(0.62, 34.0) > 30.0,
		"gun does not extend to full reach on the strike")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	player.global_position = Vector2(400, 400)
	player._mobile_aim_direction = Vector2.RIGHT
	await physics_frame

	# Starting pistol, magazine emptied: action becomes a weapon hit.
	_check(player.equipped_weapon_id() == "pistol", "starting weapon is not the pistol")
	player.magazine["pistol"] = 0
	var info: Dictionary = player.get_selected_action_info()
	_check(str(info.get("action", "")) == "melee", "empty pistol action is not melee")
	_check(str(info.get("label", "")) == tr("WEAPON HIT"),
		"empty pistol label does not say weapon hit")
	_check(player.melee_damage() == 16.0, "pistol-whip damage is not 16")
	_check(player.melee_damage() > GamePlayer.FIST_MELEE_STATS["damage"],
		"weapon hit must out-damage fists")

	# Zombie in front: no damage during the windup, pistol damage at
	# the strike moment.
	var zombie: GameZombie = load("res://scenes/objects/Zombie.tscn").instantiate() as GameZombie
	arena.add_child(zombie)
	zombie.global_position = player.global_position + Vector2(95, 0)
	zombie.set_physics_process(false)
	await physics_frame
	var zombie_hp: float = zombie.hp
	player.melee_attack()
	_check(player._swing_weapon_id == "pistol", "swing is not a pistol swing")
	_check(player._melee_timer > 0.3, "melee cooldown was not applied")
	_check(zombie.hp == zombie_hp, "hit landed during the windup, before the strike")
	# Mid-strike the gun sprite itself must be off the aim line and
	# extended -- that is the whole point of the request.
	player._update_weapon_swing(player._swing_duration * 0.45)
	_check(absf(player.weapon_pivot.rotation) > 0.35,
		"gun sprite does not sweep off the aim line mid-swing")
	_check(player.weapon_sprite.position.x > 24.0,
		"gun sprite does not extend during the strike")
	await create_timer(0.35).timeout
	_check(zombie.hp == zombie_hp - 16.0,
		"zombie did not take pistol-whip damage at the strike (hp %s)" % zombie.hp)
	_check(player.melee_sprite.visible or player._swing_timer <= 0.0,
		"slash arc never showed during the swing")

	# Second swing mirrors the first (forehand -> backhand).
	player._melee_timer = 0.0
	var first_side: float = player._swing_side
	player.melee_attack()
	_check(player._swing_side == -first_side, "consecutive swings do not alternate side")
	await create_timer(0.5).timeout

	# Heavier gun: slower, wider, harder.
	_check(player.inventory.add_item("shotgun"), "could not add shotgun")
	var shotgun_slot: int = -1
	for index: int in range(player.inventory.max_slots):
		if str(player.inventory.get_slot(index).get("id", "")) == "shotgun":
			shotgun_slot = index
	player.select_inventory_slot(shotgun_slot)
	player.magazine["shotgun"] = 0
	_check(player.melee_damage() == 22.0, "shotgun butt damage is not 22")
	_check(player.melee_cooldown() > 0.5, "shotgun swing is not slower than pistol")
	_check(float(player.melee_stats()["arc"]) > 2.2, "shotgun arc is not wider")

	# No gun equipped -> fists fallback, weaker than any gun.
	player.current_weapon = {}
	player.network_weapon_id = ""
	_check(player.equipped_weapon_id().is_empty(), "unequipped hero still reports a weapon")
	_check(player.melee_damage() == 15.0, "fist damage is not 15")

	SettingsManager.control_mode = saved_control_mode
	await process_frame
	print("Weapon melee failures: %d" % failures)
	quit(1 if failures > 0 else 0)
