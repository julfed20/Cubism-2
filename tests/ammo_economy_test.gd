extends SceneTree
# godot --headless --path . res://tests/run_all.tscn (autoloads required)
# Regression: ammo economy + wave-1 pacing (audit 2026-12-23). Chest
# weapons used to spawn with empty magazines, ammo pickups granted
# 1-3 loose rounds, duplicate weapons were un-pickable dead loot, and
# wave 2 waited for a map-wide hunt of every scattered map zombie.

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

	# Chest ammo drops are real bundles, other loot unchanged.
	_check(GameChest.loot_amount("ammo_pistol", 1) == 12, "pistol ammo bundle is not 12")
	_check(GameChest.loot_amount("ammo_smg", 2) == 30, "SMG ammo bundle is not 30")
	_check(GameChest.loot_amount("ammo_shotgun", 3) == 6, "shotgun bundle is not 6")
	_check(GameChest.loot_amount("ammo_rifle", 1) == 10, "rifle ammo bundle is not 10")
	_check(GameChest.loot_amount("shotgun", 3) == 1, "weapon loot amount changed")
	_check(GameChest.loot_amount("medkit", 2) == 2, "medkit stack roll changed")
	_check(GameChest.loot_amount("medkit", 99) == 3, "medkit stack roll is not capped")

	# Wave quota math: wave 1 needs 6 of the map zombies, later waves
	# need their full size; leftovers never block the next wave.
	var game_script: GDScript = load("res://scripts/game.gd") as GDScript
	_check(game_script.wave_kill_quota(1, 9) == 6, "wave 1 quota is not 6 of 9 map zombies")
	_check(game_script.wave_kill_quota(1, 0) == 6, "wave 1 quota without map zombies is not 6")
	_check(game_script.wave_kill_quota(2, 0) == game_script.wave_size(2),
		"wave 2 quota is not its size")
	_check(game_script.wave_is_cleared(0, 3, 6, 6),
		"quota met with stragglers left did not clear the wave")
	_check(not game_script.wave_is_cleared(0, 3, 5, 6),
		"wave cleared before its quota")
	_check(not game_script.wave_is_cleared(2, 0, 6, 6),
		"wave cleared while spawns were still pending")
	_check(game_script.wave_is_cleared(0, 0, 0, 6),
		"empty field did not clear the wave")

	var player: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(player)
	await physics_frame

	# Starting pistol: loaded magazine + one reserve magazine, once.
	_check(int(player.magazine.get("pistol", 0)) == 12, "starting pistol magazine is not full")
	_check(player.ammo_reserve.get("pistol", 0) == 12, "starting pistol reserve is not 12")

	# A chest weapon arrives ready to fire.
	_check(player.collect_item("shotgun", 1), "shotgun pickup failed")
	_check(int(player.magazine.get("shotgun", 0)) == 6, "chest shotgun magazine is not loaded")
	_check(player.ammo_reserve.get("shotgun", 0) == 6, "chest shotgun reserve is not 6")

	# Duplicate weapon converts into an ammo bundle, not dead loot.
	_check(player.collect_item("shotgun", 1), "duplicate shotgun was not converted")
	_check(player.ammo_reserve.get("shotgun", 0) == 12,
		"duplicate shotgun did not grant a 6-shell bundle")

	# Re-picking a dropped weapon grants no free ammo.
	player.magazine["shotgun"] = 2
	player.inventory.remove_item("shotgun", 1)
	var reserve_before: int = int(player.ammo_reserve.get("shotgun", 0))
	_check(player.collect_item("shotgun", 1), "dropped shotgun re-pickup failed")
	_check(int(player.magazine.get("shotgun", 0)) == 2,
		"re-picked shotgun magazine was refilled for free")
	_check(int(player.ammo_reserve.get("shotgun", 0)) == reserve_before,
		"re-picked shotgun granted free reserve")

	# Client path: a weapon appearing in the host snapshot gets a
	# loaded magazine locally, reserve comes from the snapshot only.
	var client: GamePlayer = load("res://scenes/objects/Player.tscn").instantiate() as GamePlayer
	arena.add_child(client)
	await physics_frame
	var snapshot: Array = client.inventory.make_snapshot()
	snapshot[3] = {"id": "rifle", "amount": 1}
	snapshot[4] = {"id": "ammo_rifle", "amount": 20}
	client.inventory.apply_snapshot(snapshot, client.current_weapon_slot)
	_check(int(client.magazine.get("rifle", 0)) == 20,
		"snapshot rifle magazine is not loaded on the client")
	_check(client.ammo_reserve.get("rifle", 0) == 20,
		"snapshot rifle reserve was doubled or lost")

	print("Ammo economy regression failures: %d" % failures)
	quit(1 if failures > 0 else 0)
